#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(python3 -c 'import os, sys; print(os.path.dirname(os.path.realpath(sys.argv[1])))' "${BASH_SOURCE[0]}")"
MCP_DIR="$SCRIPT_DIR/mcp-server"
MCP_ENTRY="$MCP_DIR/index.mjs"
ENV_FILE="$HOME/.second-brain.env"
BRAIN_URL="https://montcrhzhosanoxzcnjp.supabase.co/functions/v1/brain"

NODE_BIN="$(command -v node || true)"
if [[ -z "$NODE_BIN" ]]; then
  echo "Error: node is not installed or not in PATH." >&2
  exit 1
fi

echo "==> 1. Checking MCP server dependencies..."
if [[ ! -d "$MCP_DIR/node_modules" ]]; then
  npm ci --prefix "$MCP_DIR"
else
  echo "    Dependencies already installed."
fi

echo "==> 2. Checking ~/.second-brain.env..."
if [[ ! -f "$ENV_FILE" ]] || ! grep -q '^BRAIN_API_KEY=' "$ENV_FILE"; then
  printf "    Paste your BRAIN_API_KEY (hidden): "
  read -rs INPUT_KEY
  echo ""
  if [[ -z "$INPUT_KEY" ]]; then
    echo "Error: BRAIN_API_KEY cannot be empty." >&2
    exit 1
  fi
  umask 077
  printf 'BRAIN_API_KEY="%s"\n' "$INPUT_KEY" > "$ENV_FILE"
  chmod 600 "$ENV_FILE"
  echo "    Saved to $ENV_FILE (chmod 600)."
else
  chmod 600 "$ENV_FILE"
  echo "    Found existing $ENV_FILE."
fi

echo "==> 3. Connecting all detected AI agents..."
python3 - "$NODE_BIN" "$MCP_ENTRY" "$BRAIN_URL" <<'PY'
import json, pathlib, sys

node_bin, mcp_entry, brain_url = sys.argv[1:4]
home = pathlib.Path.home()

json_agents = [
    ("Antigravity App", home / ".gemini/antigravity/mcp_config.json", home / ".gemini/antigravity", "antigravity-app"),
    ("Antigravity CLI", home / ".gemini/config/mcp_config.json", home / ".gemini/config", "antigravity-cli"),
    ("Claude Code", home / ".claude.json", home / ".claude", "claude-code"),
    ("Cursor", home / ".cursor/mcp.json", home / ".cursor", "cursor"),
    ("Windsurf", home / ".codeium/windsurf/mcp_config.json", home / ".codeium/windsurf", "windsurf"),
]

for label, cfg_path, detect_dir, agent_id in json_agents:
    if not detect_dir.exists() and not cfg_path.exists():
        print(f"    - {label}: skipped (not installed)")
        continue
    cfg_path.parent.mkdir(parents=True, exist_ok=True)
    data = json.loads(cfg_path.read_text()) if cfg_path.exists() and cfg_path.read_text().strip() else {}
    servers = data.setdefault("mcpServers", {})
    servers["second-brain"] = {
        "command": node_bin,
        "args": [mcp_entry],
        "env": {
            "BRAIN_URL": brain_url,
            "BRAIN_AGENT": agent_id,
        },
    }
    cfg_path.write_text(json.dumps(data, indent=2) + "\n")
    print(f"    ✓ {label}: connected ({cfg_path})")

codex_dir = home / ".Codex"
codex_toml = codex_dir / "config.toml"
if codex_dir.exists():
    txt = codex_toml.read_text() if codex_toml.exists() else ""
    if "[mcp_servers.second-brain]" not in txt:
        block = f"""
[mcp_servers.second-brain]
command = "{node_bin}"
args = ["{mcp_entry}"]

[mcp_servers.second-brain.env]
BRAIN_URL = "{brain_url}"
BRAIN_AGENT = "codex"
"""
        codex_toml.write_text(txt.rstrip() + "\n" + block)
    print(f"    ✓ Codex: connected ({codex_toml})")
else:
    print("    - Codex: skipped (not installed)")
PY

echo "==> 4. Testing cloud Second Brain connection..."
# shellcheck disable=SC1090
source "$ENV_FILE"
HTTP_CODE="$(curl -s -o /dev/null -w '%{http_code}' -X POST "$BRAIN_URL" \
  -H "Content-Type: application/json" \
  -H "x-brain-key: ${BRAIN_API_KEY:-}" \
  -d '{"action":"list","limit":1}')"

if [[ "$HTTP_CODE" == "200" ]]; then
  echo "    ✓ Cloud connection OK (HTTP 200)."
else
  echo "    ✗ Cloud check returned HTTP $HTTP_CODE — verify BRAIN_API_KEY in $ENV_FILE." >&2
  exit 1
fi

echo ""
echo "Done! Restart your AI agents (Antigravity / Claude Code / Codex) to pick up second-brain."
