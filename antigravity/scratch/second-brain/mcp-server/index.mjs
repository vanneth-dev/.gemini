import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { z } from "zod";
import os from "node:os";

const BRAIN_URL =
  process.env.BRAIN_URL ||
  "https://montcrhzhosanoxzcnjp.supabase.co/functions/v1/brain";
const BRAIN_API_KEY = process.env.BRAIN_API_KEY || "";
const DEVICE_NAME = process.env.BRAIN_DEVICE || os.hostname();

async function callBrain(payload) {
  if (!BRAIN_API_KEY) {
    throw new Error(
      "BRAIN_API_KEY is not set. Export BRAIN_API_KEY in your MCP env config."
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

const server = new McpServer({
  name: "second-brain",
  version: "1.0.0",
});

server.tool(
  "brain_save",
  "Save a memory, note, decision, preference, or snippet into the shared cloud Second Brain (pgvector).",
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
    const data = await callBrain({
      action: "save",
      content,
      title,
      category,
      tags,
      source_device: DEVICE_NAME,
    });
    return {
      content: [{ type: "text", text: JSON.stringify(data, null, 2) }],
    };
  }
);

server.tool(
  "brain_search",
  "Semantically search the shared cloud Second Brain across all devices.",
  {
    query: z.string().min(1).describe("Natural language search query"),
    limit: z.number().int().min(1).max(25).default(8),
    threshold: z.number().min(0).max(1).default(0.45),
    category: z.string().optional().describe("Optional category filter"),
    tags: z.array(z.string()).optional().describe("Optional tag filter"),
  },
  async ({ query, limit, threshold, category, tags }) => {
    const data = await callBrain({
      action: "search",
      query,
      limit,
      threshold,
      category,
      tags,
    });
    return {
      content: [{ type: "text", text: JSON.stringify(data, null, 2) }],
    };
  }
);

server.tool(
  "brain_list",
  "List the most recently updated memories from the Second Brain.",
  {
    limit: z.number().int().min(1).max(100).default(20),
    category: z.string().optional(),
  },
  async ({ limit, category }) => {
    const data = await callBrain({ action: "list", limit, category });
    return {
      content: [{ type: "text", text: JSON.stringify(data, null, 2) }],
    };
  }
);

server.tool(
  "brain_delete",
  "Delete a memory by its numeric ID.",
  {
    id: z.number().int().positive(),
  },
  async ({ id }) => {
    const data = await callBrain({ action: "delete", id });
    return {
      content: [{ type: "text", text: JSON.stringify(data, null, 2) }],
    };
  }
);

const transport = new StdioServerTransport();
await server.connect(transport);
