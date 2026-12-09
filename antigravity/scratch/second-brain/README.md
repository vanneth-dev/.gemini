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

### How to get or rotate `BRAIN_API_KEY`
- **From another already-connected machine:** check your local `~/.second-brain.env` (or old MCP config where you saved `BRAIN_API_KEY`).
- **If you lost it (rotate in 1 command):** Supabase Edge Function secrets are write-only (the Dashboard hides the value once saved). Generate a new key and update Supabase:
  ```bash
  NEW_KEY="$(openssl rand -hex 24)"
  npx --yes supabase secrets set --project-ref montcrhzhosanoxzcnjp "BRAIN_API_KEY=$NEW_KEY"
  printf 'BRAIN_API_KEY="%s"\n' "$NEW_KEY" > "$HOME/.second-brain.env" && chmod 600 "$HOME/.second-brain.env"
  ```
  Then update `~/.second-brain.env` on your other devices with that new key.

## 2. Connect All AI Agents (1 Command — macOS & Linux)

Run the auto-connector once on any machine (after `git -C "$HOME/.gemini" pull --ff-only`):

```bash
~/.gemini/antigravity/scratch/second-brain/connect-agents.sh
# or via symlink:
~/.gemini/bin/brain-connect
```

This single command automatically:
1. Installs `mcp-server` dependencies (`npm ci`).
2. Prompts securely (hidden input) for your `BRAIN_API_KEY` and saves it once in `~/.second-brain.env` (`chmod 600` — never stored in git or MCP configs).
3. Auto-detects and connects all installed AI agents on your machine:
   - **Antigravity App** (`~/.gemini/antigravity/mcp_config.json`, tagged `agent:antigravity-app`)
   - **Antigravity CLI (`agy`)** (`~/.gemini/config/mcp_config.json`, tagged `agent:antigravity-cli`)
   - **Claude Code** (`~/.claude.json`, tagged `agent:claude-code`)
   - **Codex** (`~/.Codex/config.toml`, tagged `agent:codex`)
   - **Cursor** (`~/.cursor/mcp.json`, tagged `agent:cursor`)
   - **Windsurf** (`~/.codeium/windsurf/mcp_config.json`, tagged `agent:windsurf`)
4. Verifies the live Supabase cloud connection (`HTTP 200`).

Restart your AI agents afterward.

### Manual MCP Config (for any other MCP-compatible agent)

Add this to the agent's MCP config (it automatically reads `BRAIN_API_KEY` from `~/.second-brain.env`):

```json
{
  "mcpServers": {
    "second-brain": {
      "command": "node",
      "args": [
        "<HOME>/.gemini/antigravity/scratch/second-brain/mcp-server/index.mjs"
      ],
      "env": {
        "BRAIN_URL": "https://montcrhzhosanoxzcnjp.supabase.co/functions/v1/brain",
        "BRAIN_AGENT": "other-agent"
      }
    }
  }
}
```

Tools exposed to your agents:
- `brain_profile` — Load a compact grouped snapshot of your UI/UX taste, code style, decisions, and active project context (local cache first)
- `brain_save` — Save notes, decisions, preferences, project specs, or snippets (auto-deduplicated and tagged with `agent:<name>`)
- `brain_search` — Local cache first (`~/.second-brain-cache/memories.json`), with `pgvector` HNSW semantic fallback
- `brain_sync` — Pull latest cloud memories into the local cache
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
