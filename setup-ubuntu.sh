#!/usr/bin/env bash
set -euo pipefail

GEMINI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OLD_HOMES=("/Users/vannethtak" "/home/vanneth-tak")
NEW_HOME="${HOME}"

# Rewrite any absolute home paths in symlinks (rules/, skills/, antigravity/) to local $HOME
python3 - "$GEMINI_DIR" "$NEW_HOME" "${OLD_HOMES[@]}" <<'PY'
import os, sys

base, new, olds = sys.argv[1], sys.argv[2], sys.argv[3:]
updated = 0
for sub in ("rules", "skills", "antigravity"):
    d = os.path.join(base, sub)
    if not os.path.isdir(d):
        continue
    for name in os.listdir(d):
        p = os.path.join(d, name)
        if os.path.islink(p):
            target = os.readlink(p)
            for old in olds:
                if old != new and target.startswith(old + "/"):
                    os.unlink(p)
                    os.symlink(new + target[len(old):], p)
                    updated += 1
                    break
if updated:
    print(f"Updated {updated} symlinks to {new}")
PY

# Rewrite home paths in Antigravity config & scripts to local $HOME
for rel in \
  "config/config.json" \
  "config/scripts/send-telegram.sh" \
  "config/sidecars/daily-tech-career-news/sidecar.json" \
  "antigravity-cli/settings.json"
do
  target="${GEMINI_DIR}/${rel}"
  if [[ -f "$target" ]]; then
    python3 - "$target" "$NEW_HOME" "${OLD_HOMES[@]}" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
new, olds = sys.argv[2], sys.argv[3:]
text = p.read_text(encoding="utf-8")
orig = text
for old in olds:
    if old != new and old in text:
        text = text.replace(old, new)
if text != orig:
    p.write_text(text, encoding="utf-8")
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
