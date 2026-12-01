#!/usr/bin/env bash
set -euo pipefail

GEMINI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OLD_HOME="/Users/vannethtak"
NEW_HOME="${HOME}"

# Rewrite macOS home paths in symlinks (rules/, skills/, antigravity/) to local $HOME
python3 - "$GEMINI_DIR" "$OLD_HOME" "$NEW_HOME" <<'PY'
import os, sys

base, old, new = sys.argv[1], sys.argv[2], sys.argv[3]
updated = 0
for sub in ("rules", "skills", "antigravity"):
    d = os.path.join(base, sub)
    if not os.path.isdir(d):
        continue
    for name in os.listdir(d):
        p = os.path.join(d, name)
        if os.path.islink(p):
            target = os.readlink(p)
            if target.startswith(old):
                os.unlink(p)
                os.symlink(new + target[len(old):], p)
                updated += 1
if updated:
    print(f"Updated {updated} symlinks to {new}")
PY

# Rewrite macOS home paths in Antigravity config & scripts to local $HOME
for rel in \
  "config/config.json" \
  "config/scripts/send-telegram.sh" \
  "config/sidecars/daily-tech-career-news/sidecar.json" \
  "antigravity-cli/settings.json"
do
  target="${GEMINI_DIR}/${rel}"
  if [[ -f "$target" ]]; then
    python3 - "$target" "$OLD_HOME" "$NEW_HOME" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
old, new = sys.argv[2], sys.argv[3]
text = p.read_text(encoding="utf-8")
if old in text:
    p.write_text(text.replace(old, new), encoding="utf-8")
    print(f"Updated paths in {p}")
PY
  fi
done

# Reinstall platform-native dependencies for claude-mem plugin
CLAUDE_MEM_DIR="${GEMINI_DIR}/config/plugins/claude-mem"
if [[ -f "${CLAUDE_MEM_DIR}/package.json" && ! -d "${CLAUDE_MEM_DIR}/node_modules" ]]; then
  if command -v bun >/dev/null 2>&1; then
    (cd "$CLAUDE_MEM_DIR" && bun install)
  elif command -v npm >/dev/null 2>&1; then
    (cd "$CLAUDE_MEM_DIR" && npm install)
  else
    echo "Install bun or npm, then run 'bun install' in ${CLAUDE_MEM_DIR}"
  fi
fi

if [[ ! -f "${GEMINI_DIR}/config/telegram.env" ]]; then
  echo "Create ${GEMINI_DIR}/config/telegram.env with: TELEGRAM_BOT_TOKEN, TELEGRAM_CHAT_ID, GEMINI_API_KEY"
fi

echo "Done. Verify symlinks in rules/ and skills/ if ~/.claude or ~/.agents are synced separately."
