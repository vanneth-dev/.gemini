import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const model = new Supabase.ai.Session("gte-small");

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-brain-key",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

function isAuthorized(req: Request): boolean {
  const brainKey = Deno.env.get("BRAIN_API_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

  const headerBrainKey = req.headers.get("x-brain-key") ?? "";
  if (brainKey && headerBrainKey && timingSafeEqual(headerBrainKey, brainKey)) {
    return true;
  }

  const authHeader = req.headers.get("authorization") ?? "";
  const bearer = authHeader.startsWith("Bearer ")
    ? authHeader.slice(7).trim()
    : "";
  const apiKey = req.headers.get("apikey") ?? "";

  if (serviceKey && (timingSafeEqual(bearer, serviceKey) || timingSafeEqual(apiKey, serviceKey))) {
    return true;
  }

  return false;
}

async function embedText(text: string): Promise<number[]> {
  // gte-small truncates at 512 tokens; keep input reasonable
  const output = await model.run(text, {
    mean_pool: true,
    normalize: true,
  });
  return Array.from(output as Iterable<number>);
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return json({ error: "Method not allowed. Use POST." }, 405);
  }

  if (!isAuthorized(req)) {
    return json({ error: "Unauthorized. Provide x-brain-key or service_role Bearer token." }, 401);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const supabase = createClient(supabaseUrl, serviceRoleKey);

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return json({ error: "Invalid JSON body" }, 400);
  }

  const action = String(body.action ?? "search");

  try {
    if (action === "health") {
      return json({ ok: true, model: "gte-small", dims: 384 });
    }

    if (action === "save") {
      const content = String(body.content ?? "").trim();
      if (!content) return json({ error: "content is required" }, 400);

      const title = body.title ? String(body.title).trim() : null;
      const category = body.category ? String(body.category).trim() : "note";
      const tags = Array.isArray(body.tags) ? body.tags.map(String) : [];
      const source_device = body.source_device ? String(body.source_device).trim() : null;
      const metadata =
        body.metadata && typeof body.metadata === "object" ? body.metadata : {};

      const textToEmbed = title ? `${title}\n\n${content}` : content;
      const embedding = await embedText(textToEmbed);

      const { data, error } = await supabase
        .from("memories")
        .insert({
          title,
          content,
          category,
          tags,
          source_device,
          metadata,
          embedding: JSON.stringify(embedding),
        })
        .select("id, title, category, tags, source_device, created_at")
        .single();

      if (error) return json({ error: error.message }, 500);
      return json({ ok: true, memory: data });
    }

    if (action === "search") {
      const query = String(body.query ?? "").trim();
      if (!query) return json({ error: "query is required" }, 400);

      const match_threshold =
        typeof body.threshold === "number" ? body.threshold : 0.45;
      const match_count = typeof body.limit === "number" ? body.limit : 8;
      const filter_category = body.category ? String(body.category) : null;
      const filter_tags = Array.isArray(body.tags)
        ? body.tags.map(String)
        : null;

      const queryEmbedding = await embedText(query);

      const { data: semanticResults, error: rpcError } = await supabase.rpc(
        "match_memories",
        {
          query_embedding: JSON.stringify(queryEmbedding),
          match_threshold,
          match_count,
          filter_category,
          filter_tags,
        }
      );

      if (rpcError) return json({ error: rpcError.message }, 500);

      // Keyword fallback if semantic search returned few results
      let keywordResults: unknown[] = [];
      if ((semanticResults?.length ?? 0) < 3) {
        let ftsQuery = supabase
          .from("memories")
          .select("id, title, content, category, tags, source_device, metadata, created_at, updated_at")
          .textSearch("fts", query, { type: "websearch", config: "english" })
          .limit(match_count);
        if (filter_category) ftsQuery = ftsQuery.eq("category", filter_category);
        const { data: ftsData } = await ftsQuery;
        keywordResults = ftsData ?? [];
      }

      return json({
        ok: true,
        query,
        results: semanticResults ?? [],
        keyword_matches: keywordResults,
      });
    }

    if (action === "list") {
      const limit = typeof body.limit === "number" ? Math.min(body.limit, 100) : 20;
      const category = body.category ? String(body.category) : null;

      let q = supabase
        .from("memories")
        .select("id, title, content, category, tags, source_device, created_at, updated_at")
        .order("updated_at", { ascending: false })
        .limit(limit);
      if (category) q = q.eq("category", category);

      const { data, error } = await q;
      if (error) return json({ error: error.message }, 500);
      return json({ ok: true, memories: data });
    }

    if (action === "delete") {
      const id = body.id;
      if (!id) return json({ error: "id is required" }, 400);
      const { error } = await supabase.from("memories").delete().eq("id", id);
      if (error) return json({ error: error.message }, 500);
      return json({ ok: true, deleted_id: id });
    }

    return json({ error: `Unknown action: ${action}` }, 400);
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    return json({ error: message }, 500);
  }
});
