# Cloud Second Brain (Supabase pgvector + `gte-small` + MCP + CLI)

Your shared, cross-device AI Second Brain hosted on Supabase (`montcrhzhosanoxzcnjp`).
Every device and AI agent reads and writes to the same `pgvector` database using built-in `gte-small` (384-dim) embeddings—no external OpenAI/Gemini embedding API keys required.

## 1. Deploy to Supabase (One-Time Setup)

Run the setup script from this folder (it will prompt for your Supabase login/DB password if not already logged in):

```bash
chmod +x setup.sh
./setup.sh
```

Copy the `BRAIN_API_KEY` printed at the end.

## 2. Connect Any AI Agent (Antigravity, Claude Code, Cursor)

Add this MCP server to your agent's MCP config:

```json
{
  "mcpServers": {
    "second-brain": {
      "command": "node",
      "args": [
        "/home/vanneth-tak/.gemini/antigravity/scratch/second-brain/mcp-server/index.mjs"
      ],
      "env": {
        "BRAIN_URL": "https://montcrhzhosanoxzcnjp.supabase.co/functions/v1/brain",
        "BRAIN_API_KEY": "YOUR_BRAIN_API_KEY",
        "BRAIN_DEVICE": "my-laptop"
      }
    }
  }
}
```

Tools exposed to your agents:
- `brain_save` — Save notes, decisions, preferences, project specs, or snippets
- `brain_search` — Semantic (`pgvector` HNSW) + full-text keyword fallback search
- `brain_list` — List recent memories
- `brain_delete` — Delete a memory by ID

## 3. Use from Any Terminal (CLI)

```bash
export BRAIN_API_KEY="YOUR_BRAIN_API_KEY"
./bin/brain.mjs save "Always use uv for Python projects" --title "Python tooling" --category preference --tags python,tooling
./bin/brain.mjs search "how do I manage python environments"
```

## 4. Use from Any Phone / Webhook / n8n (HTTPS)

Send a `POST` request to `https://montcrhzhosanoxzcnjp.supabase.co/functions/v1/brain` with header `x-brain-key: YOUR_BRAIN_API_KEY`:

```json
{
  "action": "search",
  "query": "deployment checklist"
}
```
