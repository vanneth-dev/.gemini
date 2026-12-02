#!/usr/bin/env sh
set -e

python3 - <<'EOF'
import json, os, shutil

home = os.path.expanduser("~")

# 1. Unlink .agents symlinks from ~/.gemini/skills and ~/.gemini/config/skills
for d in [f"{home}/.gemini/skills", f"{home}/.gemini/config/skills"]:
    if os.path.exists(d):
        for name in os.listdir(d):
            p = os.path.join(d, name)
            if os.path.islink(p) and ".agents" in os.readlink(p):
                os.unlink(p)

# 2. Remove unused skills from ~/.agents/skills (keep break-ui & emil-design-eng)
remove_agents = [
    "animate", "animate-expo", "animation-performance", "animation-vocabulary",
    "apple-design", "ask-emil", "ask-sonner", "choreograph",
    "find-animation-opportunities", "find-skills", "gestures",
    "improve-animations", "learn-taste", "mobile-native", "pick-ui-library",
    "prototype", "remove-animations", "review-animations", "write-swift",
]
for name in remove_agents:
    p = f"{home}/.agents/skills/{name}"
    if os.path.islink(p):
        os.unlink(p)
    elif os.path.isdir(p):
        shutil.rmtree(p)

# 3. Disable bloat/migrated plugins & keep the 9 lean plugins enabled
cfg_path = f"{home}/.gemini/config/config.json"
if os.path.exists(cfg_path):
    with open(cfg_path) as f:
        cfg = json.load(f)
    plugins = cfg.setdefault("plugins", {})
    for name in [
        "auth0", "chrome-devtools-plugin", "claude-mem", "claude-seo", "cloudflare",
        "expo", "firebase", "gcalendar", "gdocs", "gdrive", "gemini-api", "gmail",
        "google-antigravity-sdk", "gsheets", "gslides", "migrated-settings",
        "modern-web-guidance", "mongodb-atlas", "notion", "playwright", "ponytail",
        "postman", "supabase", "vercel-plugin",
    ]:
        plugins.setdefault(name, {})["enabled"] = False
    for name in [
        "code-review", "commit-commands", "context-mode", "context7",
        "frontend-design", "security-guidance", "superpowers", "swarm", "ui-ux-pro-max",
    ]:
        plugins.setdefault(name, {})["enabled"] = True
    with open(cfg_path, "w") as f:
        json.dump(cfg, f, indent=2)
        f.write("\n")

# 4. Clean MCP configs (keep context7 & context-mode)
cfg_mcp = f"{home}/.gemini/config/mcp_config.json"
if os.path.exists(os.path.dirname(cfg_mcp)):
    with open(cfg_mcp, "w") as f:
        json.dump({"mcpServers": {}}, f, indent=2)
        f.write("\n")

agy_mcp = f"{home}/.gemini/antigravity/mcp_config.json"
if os.path.exists(agy_mcp):
    with open(agy_mcp) as f:
        mcp = json.load(f)
    for srv in ["claude-mem", "supabase", "playwright", "21st", "graphify", "markitdown"]:
        mcp.get("mcpServers", {}).pop(srv, None)
    with open(agy_mcp, "w") as f:
        json.dump(mcp, f, indent=2)
        f.write("\n")

print("Mac Antigravity config synced and cleaned.")
EOF
