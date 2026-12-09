import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { z } from "zod";
import os from "node:os";
import fs from "node:fs/promises";
import { readFileSync } from "node:fs";
import path from "node:path";

function loadEnvFile(filePath) {
  const vars = {};
  try {
    const text = readFileSync(filePath, "utf8");
    for (const rawLine of text.split(/\r?\n/)) {
      const line = rawLine.trim();
      if (!line || line.startsWith("#")) continue;
      const idx = line.indexOf("=");
      if (idx <= 0) continue;
      const key = line.slice(0, idx).trim().replace(/^export\s+/, "");
      let val = line.slice(idx + 1).trim();
      if (
        (val.startsWith('"') && val.endsWith('"')) ||
        (val.startsWith("'") && val.endsWith("'"))
      ) {
        val = val.slice(1, -1);
      }
      vars[key] = val;
    }
  } catch {
    // Optional local env file
  }
  return vars;
}

const LOCAL_ENV = loadEnvFile(path.join(os.homedir(), ".second-brain.env"));
const BRAIN_URL =
  process.env.BRAIN_URL ||
  LOCAL_ENV.BRAIN_URL ||
  "https://montcrhzhosanoxzcnjp.supabase.co/functions/v1/brain";
const BRAIN_API_KEY = process.env.BRAIN_API_KEY || LOCAL_ENV.BRAIN_API_KEY || "";
const BRAIN_AGENT = process.env.BRAIN_AGENT || LOCAL_ENV.BRAIN_AGENT || "unknown-agent";
const DEVICE_NAME =
  process.env.BRAIN_DEVICE || LOCAL_ENV.BRAIN_DEVICE || os.hostname();
const CACHE_DIR =
  process.env.BRAIN_CACHE_DIR || path.join(os.homedir(), ".second-brain-cache");
const CACHE_FILE = path.join(CACHE_DIR, "memories.json");
const CACHE_TTL_MS = 60 * 60 * 1000; // 1 hour

async function callBrain(payload) {
  if (!BRAIN_API_KEY) {
    throw new Error(
      "BRAIN_API_KEY is not set. Add BRAIN_API_KEY=... to ~/.second-brain.env (chmod 600)."
    );
  }
  const res = await fetch(BRAIN_URL, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "x-brain-key": BRAIN_API_KEY,
    },
    body: JSON.stringify(payload),
  });
  const data = await res.json();
  if (!res.ok) {
    throw new Error(data.error || `HTTP ${res.status}`);
  }
  return data;
}

async function readCache() {
  try {
    const raw = await fs.readFile(CACHE_FILE, "utf8");
    const parsed = JSON.parse(raw);
    return {
      syncedAt: Number(parsed.syncedAt || 0),
      memories: Array.isArray(parsed.memories) ? parsed.memories : [],
    };
  } catch {
    return { syncedAt: 0, memories: [] };
  }
}

async function writeCache(memories) {
  await fs.mkdir(CACHE_DIR, { recursive: true });
  await fs.writeFile(
    CACHE_FILE,
    JSON.stringify({ syncedAt: Date.now(), memories }, null, 2),
    "utf8"
  );
}

async function syncFromCloud(limit = 100) {
  const data = await callBrain({ action: "list", limit });
  const memories = Array.isArray(data.memories) ? data.memories : [];
  await writeCache(memories);
  return memories;
}

function searchLocalMemories(memories, query, { limit = 8, category, tags } = {}) {
  const terms = query
    .toLowerCase()
    .split(/\s+/)
    .map((t) => t.trim())
    .filter((t) => t.length > 1);

  if (terms.length === 0) return [];

  const scored = [];
  for (const m of memories) {
    if (category && m.category !== category) continue;
    if (tags && tags.length > 0 && !(m.tags || []).some((t) => tags.includes(t))) {
      continue;
    }

    const title = (m.title || "").toLowerCase();
    const content = (m.content || "").toLowerCase();
    const tagStr = (m.tags || []).join(" ").toLowerCase();

    let hits = 0;
    for (const term of terms) {
      if (title.includes(term)) hits += 2;
      else if (tagStr.includes(term)) hits += 1.5;
      else if (content.includes(term)) hits += 1;
    }

    if (hits > 0) {
      const score = Math.min(1, hits / (terms.length * 1.5));
      scored.push({ ...m, local_score: Number(score.toFixed(3)) });
    }
  }

  scored.sort((a, b) => b.local_score - a.local_score);
  return scored.slice(0, limit);
}

const server = new McpServer({
  name: "second-brain",
  version: "1.2.0",
});

server.tool(
  "brain_save",
  "Save a memory, note, decision, preference, or snippet into the shared cloud Second Brain (pgvector) and update the local cache. Deduplicates exact title/content matches.",
  {
    content: z.string().min(1).describe("The memory or knowledge to store"),
    title: z.string().optional().describe("Short descriptive title"),
    category: z
      .enum(["note", "decision", "preference", "project", "snippet", "fact"])
      .default("note")
      .describe("Category of the memory"),
    tags: z.array(z.string()).default([]).describe("Optional topic tags"),
  },
  async ({ content, title, category, tags }) => {
    const normalizedTags = Array.from(
      new Set([
        ...tags.map((t) => t.trim().toLowerCase()).filter(Boolean),
        `agent:${BRAIN_AGENT}`,
      ])
    );

    const cache = await readCache();
    const normContent = content.trim().toLowerCase();
    const normTitle = (title || "").trim().toLowerCase();
    const duplicate = cache.memories.find((m) => {
      const sameContent = (m.content || "").trim().toLowerCase() === normContent;
      const sameTitleAndCat =
        normTitle &&
        (m.title || "").trim().toLowerCase() === normTitle &&
        m.category === category &&
        (m.content || "").trim().toLowerCase() === normContent;
      return sameContent || sameTitleAndCat;
    });

    if (duplicate) {
      return {
        content: [
          {
            type: "text",
            text: JSON.stringify(
              { ok: true, deduplicated: true, memory: duplicate },
              null,
              2
            ),
          },
        ],
      };
    }

    const data = await callBrain({
      action: "save",
      content,
      title,
      category,
      tags: normalizedTags,
      source_device: `${DEVICE_NAME} (${BRAIN_AGENT})`,
    });

    if (data.memory) {
      const updated = [
        { ...data.memory, content, tags: normalizedTags, metadata: {} },
        ...cache.memories.filter((m) => m.id !== data.memory.id),
      ];
      await writeCache(updated);
    }

    return {
      content: [{ type: "text", text: JSON.stringify(data, null, 2) }],
    };
  }
);

server.tool(
  "brain_profile",
  "Load a compact grouped profile of the user's preferences (UI/UX, code style), architecture decisions, and active project facts from local cache (syncing from cloud if stale).",
  {
    categories: z
      .array(z.enum(["preference", "decision", "project", "fact", "note", "snippet"]))
      .default(["preference", "decision", "project"])
      .describe("Categories to include in the profile snapshot"),
    limit_per_category: z.number().int().min(1).max(20).default(10),
    refresh: z.boolean().default(false),
  },
  async ({ categories, limit_per_category, refresh }) => {
    let cache = await readCache();
    const isStale = Date.now() - cache.syncedAt > CACHE_TTL_MS;
    let source = "local_cache";

    if (refresh || cache.memories.length === 0 || isStale) {
      const memories = await syncFromCloud(100);
      cache = { syncedAt: Date.now(), memories };
      source = "supabase_sync";
    }

    const grouped = {};
    for (const cat of categories) {
      grouped[cat] = cache.memories
        .filter((m) => m.category === cat)
        .slice(0, limit_per_category)
        .map((m) => ({
          id: m.id,
          title: m.title,
          content: m.content,
          tags: m.tags || [],
        }));
    }

    return {
      content: [
        {
          type: "text",
          text: JSON.stringify(
            { ok: true, source, agent: BRAIN_AGENT, profile: grouped },
            null,
            2
          ),
        },
      ],
    };
  }
);

server.tool(
  "brain_search",
  "Search the Second Brain. Checks local cache first to save Supabase calls; falls back to cloud pgvector semantic search when needed.",
  {
    query: z.string().min(1).describe("Natural language search query"),
    limit: z.number().int().min(1).max(25).default(8),
    threshold: z.number().min(0).max(1).default(0.45),
    category: z.string().optional().describe("Optional category filter"),
    tags: z.array(z.string()).optional().describe("Optional tag filter"),
    mode: z
      .enum(["auto", "local", "cloud"])
      .default("auto")
      .describe("auto = local cache first, cloud pgvector if <2 matches; local = offline only; cloud = force pgvector"),
  },
  async ({ query, limit, threshold, category, tags, mode }) => {
    const cache = await readCache();
    const isStale = Date.now() - cache.syncedAt > CACHE_TTL_MS;

    if (mode === "local") {
      const local = searchLocalMemories(cache.memories, query, {
        limit,
        category,
        tags,
      });
      return {
        content: [
          {
            type: "text",
            text: JSON.stringify(
              { ok: true, source: "local_cache", query, results: local },
              null,
              2
            ),
          },
        ],
      };
    }

    if (mode === "auto" && cache.memories.length > 0 && !isStale) {
      const local = searchLocalMemories(cache.memories, query, {
        limit,
        category,
        tags,
      });
      if (local.length >= 2) {
        return {
          content: [
            {
              type: "text",
              text: JSON.stringify(
                { ok: true, source: "local_cache", query, results: local },
                null,
                2
              ),
            },
          ],
        };
      }
    }

    const data = await callBrain({
      action: "search",
      query,
      limit,
      threshold,
      category,
      tags,
    });
    return {
      content: [
        {
          type: "text",
          text: JSON.stringify({ ...data, source: "supabase_pgvector" }, null, 2),
        },
      ],
    };
  }
);

server.tool(
  "brain_sync",
  "Sync memories from Supabase cloud into the local cache (~/.second-brain-cache/memories.json) for fast offline/local-first search.",
  {
    limit: z.number().int().min(1).max(100).default(100),
  },
  async ({ limit }) => {
    const memories = await syncFromCloud(limit);
    return {
      content: [
        {
          type: "text",
          text: JSON.stringify(
            { ok: true, synced_count: memories.length, cache_file: CACHE_FILE },
            null,
            2
          ),
        },
      ],
    };
  }
);

server.tool(
  "brain_list",
  "List the most recently updated memories (uses local cache unless refresh=true).",
  {
    limit: z.number().int().min(1).max(100).default(20),
    category: z.string().optional(),
    refresh: z.boolean().default(false),
  },
  async ({ limit, category, refresh }) => {
    if (!refresh) {
      const cache = await readCache();
      if (cache.memories.length > 0 && Date.now() - cache.syncedAt <= CACHE_TTL_MS) {
        const filtered = category
          ? cache.memories.filter((m) => m.category === category)
          : cache.memories;
        return {
          content: [
            {
              type: "text",
              text: JSON.stringify(
                {
                  ok: true,
                  source: "local_cache",
                  memories: filtered.slice(0, limit),
                },
                null,
                2
              ),
            },
          ],
        };
      }
    }

    const data = await callBrain({ action: "list", limit, category });
    if (!category && Array.isArray(data.memories)) {
      await writeCache(data.memories);
    }
    return {
      content: [{ type: "text", text: JSON.stringify(data, null, 2) }],
    };
  }
);

server.tool(
  "brain_delete",
  "Delete a memory by its numeric ID from both cloud and local cache.",
  {
    id: z.number().int().positive(),
  },
  async ({ id }) => {
    const data = await callBrain({ action: "delete", id });
    const cache = await readCache();
    await writeCache(cache.memories.filter((m) => m.id !== id));
    return {
      content: [{ type: "text", text: JSON.stringify(data, null, 2) }],
    };
  }
);

const transport = new StdioServerTransport();
await server.connect(transport);
