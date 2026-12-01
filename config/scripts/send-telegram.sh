#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="${HOME}/.gemini/config/telegram.env"
if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing $ENV_FILE" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

MESSAGE="${1:-}"
if [[ -z "$MESSAGE" && ! -t 0 ]]; then
  MESSAGE="$(cat)"
fi

if [[ -z "$MESSAGE" ]]; then
  echo "Usage: $0 <message>" >&2
  exit 1
fi

python3 - "$MESSAGE" <<'PY'
import json, os, subprocess, sys

token = os.environ["TELEGRAM_BOT_TOKEN"]
chat_id = os.environ["TELEGRAM_CHAT_ID"]
msg = sys.argv[1].strip()
max_len = 4000

def split_telegram_chunks(text, limit=4000):
    if len(text) <= limit:
        return [text]
    blocks = [b.strip() for b in text.split("\n\n") if b.strip()]
    chunks, cur = [], ""
    for blk in blocks:
        if len(blk) > limit:
            if cur:
                chunks.append(cur)
                cur = ""
            for line in blk.splitlines():
                cand = f"{cur}\n{line}".strip() if cur else line
                if len(cand) <= limit:
                    cur = cand
                else:
                    if cur:
                        chunks.append(cur)
                    while len(line) > limit:
                        chunks.append(line[:limit])
                        line = line[limit:]
                    cur = line
            continue
        cand = f"{cur}\n\n{blk}".strip() if cur else blk
        if len(cand) <= limit:
            cur = cand
        else:
            if cur:
                chunks.append(cur)
            cur = blk
    if cur:
        chunks.append(cur)
    return chunks

url = f"https://api.telegram.org/bot{token}/sendMessage"
for part in split_telegram_chunks(msg, max_len):
    payload = json.dumps({
        "chat_id": chat_id,
        "text": part,
        "disable_web_page_preview": True,
    })
    res = subprocess.run(
        ["curl", "-sS", "--max-time", "30", "-X", "POST", url, "-H", "Content-Type: application/json", "-d", payload],
        capture_output=True,
        text=True,
    )
    if res.returncode != 0 or '"ok":true' not in res.stdout:
        print(f"Telegram error: {res.stdout or res.stderr}", file=sys.stderr)
        sys.exit(1)
PY

VOICE_CONFIG="${HOME}/.gemini/config/scripts/voice-config.json"
LAST_FILE="${HOME}/.gemini/config/sidecars/daily-tech-career-news/last-summary.txt"
python3 - "$LAST_FILE" "$MESSAGE" "$VOICE_CONFIG" <<'PY'
import datetime, json, os, re, sys

path, msg, cfg_path = sys.argv[1], sys.argv[2].strip(), sys.argv[3]
os.makedirs(os.path.dirname(path), exist_ok=True)
max_days = 30
if os.path.exists(cfg_path):
    try:
        with open(cfg_path, "r", encoding="utf-8") as cf:
            cfg = json.load(cf)
            max_days = max(1, int(cfg.get("max_history_days", cfg.get("max_history_sessions", 30))))
    except Exception:
        max_days = 30

sep = "=== RUN "
entries = []

if os.path.exists(path):
    with open(path, "r", encoding="utf-8") as f:
        raw = f.read().strip()
    if raw:
        if sep in raw:
            parts = raw.split(sep)
            entries = [sep + p.strip() for p in parts if p.strip()]
        else:
            entries = [f"{sep}PREVIOUS ===\n{raw}"]

now = datetime.datetime.now()
ts = now.strftime("%Y-%m-%d %H:%M")
new_entry = f"{sep}{ts} ===\n{msg}"
if not entries or entries[-1] != new_entry:
    entries.append(new_entry)

cutoff = (now - datetime.timedelta(days=max_days)).strftime("%Y-%m-%d")
filtered = []
for e in entries:
    m = re.match(r"=== RUN (\d{4}-\d{2}-\d{2})", e)
    if m and m.group(1) < cutoff:
        continue
    filtered.append(e)
filtered = filtered[-120:]

with open(path, "w", encoding="utf-8") as f:
    f.write("\n\n".join(filtered) + "\n")
PY

TMP_DIR="$(mktemp -d /tmp/telegram-voice-XXXXXX)"
trap 'rm -rf "$TMP_DIR"' EXIT

FFMPEG_BIN="$(command -v ffmpeg || true)"
if [[ -z "$FFMPEG_BIN" && -x "${HOME}/.local/bin/ffmpeg" ]]; then
  FFMPEG_BIN="${HOME}/.local/bin/ffmpeg"
elif [[ -z "$FFMPEG_BIN" && -x "/opt/homebrew/bin/ffmpeg" ]]; then
  FFMPEG_BIN="/opt/homebrew/bin/ffmpeg"
fi

EDGE_TTS_BIN="$(command -v edge-tts || true)"
if [[ -z "$EDGE_TTS_BIN" && -x "${HOME}/.local/bin/edge-tts" ]]; then
  EDGE_TTS_BIN="${HOME}/.local/bin/edge-tts"
fi

ENABLE_VOICE="true"
VOICE_PROVIDER="gemini"
GEMINI_MODELS="gemini-3.8-flash-lite-tts gemini-3.8-flash-tts"
GEMINI_VOICE="Charon"
VOICE_STYLE="Speak as a friendly, clear Cambodian male technology news presenter in standard Khmer with a natural Phnom Penh accent."
FALLBACK_EDGE="true"

if [[ -f "$VOICE_CONFIG" ]]; then
  eval "$(python3 - "$VOICE_CONFIG" <<'PY'
import json, shlex, sys
with open(sys.argv[1], 'r', encoding='utf-8') as f:
    cfg = json.load(f)
models = cfg.get('gemini_models')
if not models:
    single = cfg.get('gemini_model', 'gemini-3.8-flash-lite-tts')
    models = [single]
print(f"ENABLE_VOICE={shlex.quote(str(cfg.get('enable_voice', True)).lower())}")
print(f"VOICE_PROVIDER={shlex.quote(str(cfg.get('voice_provider', 'gemini')))}")
print(f"GEMINI_MODELS={shlex.quote(' '.join(models))}")
print(f"GEMINI_VOICE={shlex.quote(str(cfg.get('gemini_voice', 'Charon')))}")
print(f"VOICE_STYLE={shlex.quote(str(cfg.get('voice_style', 'Speak clearly in Khmer')))}")
print(f"FALLBACK_EDGE={shlex.quote(str(cfg.get('fallback_edge_tts', True)).lower())}")
PY
)"
fi

if [[ "$ENABLE_VOICE" != "true" ]]; then
  echo "Telegram text sent (voice disabled in voice-config.json)."
  exit 0
fi

CHUNKS_DIR="$TMP_DIR/chunks"
mkdir -p "$CHUNKS_DIR"

python3 - "$MESSAGE" "$CHUNKS_DIR" <<'PY'
import os, re, sys

text = sys.argv[1]
out_dir = sys.argv[2]
max_chars = 1300

text = re.sub(r'https?://\S+', '', text)
text = re.sub(r'\[[^\]]+\]\s*', '', text)
text = re.sub(r'[•*`_#]', ' ', text)
text = re.sub(r'[ \t]+', ' ', text)
text = re.sub(r'\n{3,}', '\n\n', text).strip()

if not text:
    sys.exit(0)

blocks = [b.strip() for b in re.split(r'\n\n+', text) if b.strip()]
chunks = []
current = ""

for block in blocks:
    if len(block) > max_chars:
        if current:
            chunks.append(current)
            current = ""
        for line in block.splitlines():
            line = line.strip()
            if not line:
                continue
            candidate = f"{current}\n{line}".strip() if current else line
            if len(candidate) <= max_chars:
                current = candidate
            else:
                if current:
                    chunks.append(current)
                current = line[:max_chars]
        continue

    candidate = f"{current}\n\n{block}".strip() if current else block
    if len(candidate) <= max_chars:
        current = candidate
    else:
        if current:
            chunks.append(current)
        current = block

if current:
    chunks.append(current)

for idx, chunk in enumerate(chunks):
    with open(os.path.join(out_dir, f"chunk_{idx:03d}.txt"), "w", encoding="utf-8") as f:
        f.write(chunk)
PY

GEMINI_KEYS=()
[[ -n "${GEMINI_API_KEY:-}" ]] && GEMINI_KEYS+=("$GEMINI_API_KEY")
[[ -n "${GEMINI_API_KEY_2:-}" ]] && GEMINI_KEYS+=("$GEMINI_API_KEY_2")
[[ -n "${GEMINI_API_KEY_3:-}" ]] && GEMINI_KEYS+=("$GEMINI_API_KEY_3")

AUDIO_PARTS=()
shopt -s nullglob
CHUNK_FILES=("$CHUNKS_DIR"/chunk_*.txt)
shopt -u nullglob

for CHUNK_FILE in "${CHUNK_FILES[@]}"; do
  CHUNK_TEXT="$(cat "$CHUNK_FILE")"
  BASE_NAME="$(basename "$CHUNK_FILE" .txt)"
  PART_AUDIO=""

  if [[ "$VOICE_PROVIDER" == "gemini" && -n "$CHUNK_TEXT" && "${#GEMINI_KEYS[@]}" -gt 0 ]]; then
    TTS_JSON="$TMP_DIR/${BASE_NAME}_tts.json"
    for API_KEY in "${GEMINI_KEYS[@]}"; do
      for MODEL_ID in $GEMINI_MODELS; do
        if [[ "$MODEL_ID" == gemini-3.8-* ]]; then
          TTS_REQ="$(python3 - "$MODEL_ID" "$CHUNK_TEXT" "$GEMINI_VOICE" "$VOICE_STYLE" <<'PY'
import json, sys
model_id, text, voice, style = sys.argv[1:5]
text_part = {"type": "text", "text": text}
if style.strip():
    text_part["annotations"] = [{"type": "speech_metadata", "style": style.strip()}]
print(json.dumps({
    "model": model_id,
    "input": [{"type": "user_input", "content": [text_part]}],
    "response_format": {"type": "audio"},
    "generation_config": {
        "speech_config": [{"voice": voice}]
    }
}))
PY
)"
          HTTP_CODE="$(curl -sS -o "$TTS_JSON" -w "%{http_code}" -X POST \
            "https://generativelanguage.googleapis.com/v1beta/interactions" \
            -H "x-goog-api-key: ${API_KEY}" \
            -H "Content-Type: application/json" \
            -d "$TTS_REQ" 2>/dev/null || echo "000")"
        else
          TTS_REQ="$(python3 - "$CHUNK_TEXT" "$GEMINI_VOICE" "$VOICE_STYLE" <<'PY'
import json, sys
text, voice, style = sys.argv[1:4]
payload = {
    "contents": [{"parts": [{"text": text}]}],
    "generationConfig": {
        "responseModalities": ["AUDIO"],
        "speechConfig": {
            "voiceConfig": {
                "prebuiltVoiceConfig": {"voiceName": voice}
            }
        }
    }
}
if style.strip():
    payload["systemInstruction"] = {"parts": [{"text": style.strip()}]}
print(json.dumps(payload))
PY
)"
          HTTP_CODE="$(curl -sS -o "$TTS_JSON" -w "%{http_code}" -X POST \
            "https://generativelanguage.googleapis.com/v1beta/models/${MODEL_ID}:generateContent?key=${API_KEY}" \
            -H "Content-Type: application/json" \
            -d "$TTS_REQ" 2>/dev/null || echo "000")"
        fi
        if [[ "$HTTP_CODE" == "200" ]]; then
          WAV_FILE="$TMP_DIR/${BASE_NAME}.wav"
          if python3 - "$TTS_JSON" "$WAV_FILE" <<'PY'
import base64, json, re, sys, wave
with open(sys.argv[1], 'r', encoding='utf-8') as f:
    data = json.load(f)

audio_items = []
for step in data.get("steps", []):
    if step.get("type") == "model_output":
        for c in step.get("content", []):
            if c.get("type") == "audio" and c.get("data"):
                audio_items.append((c["data"], c.get("mime_type", "")))
if audio_items:
    b64, mime = audio_items[-1]
else:
    parts = data.get("candidates", [{}])[0].get("content", {}).get("parts", [])
    b64, mime = "", ""
    for p in parts:
        inline = p.get("inlineData") or p.get("inline_data")
        if inline and inline.get("data"):
            b64 = inline["data"]
            mime = inline.get("mimeType") or inline.get("mime_type") or ""
            break

if not b64:
    sys.exit(1)

raw = base64.b64decode(b64)
mime = mime.lower()
if raw[:4] == b"RIFF" or ("wav" in mime and "pcm" not in mime and "l16" not in mime):
    with open(sys.argv[2], "wb") as out:
        out.write(raw)
else:
    m = re.search(r"rate=(\d+)", mime)
    rate = int(m.group(1)) if m else 24000
    with wave.open(sys.argv[2], "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(rate)
        wf.writeframes(raw)
sys.exit(0)
PY
          then
            PART_AUDIO="$WAV_FILE"
            break 2
          fi
        fi
      done
    done
  fi

  if [[ -z "$PART_AUDIO" && "$FALLBACK_EDGE" == "true" && -n "$CHUNK_TEXT" && -n "$EDGE_TTS_BIN" && -x "$EDGE_TTS_BIN" ]]; then
    MP3_FILE="$TMP_DIR/${BASE_NAME}.mp3"
    "$EDGE_TTS_BIN" --voice "km-KH-PisethNeural" --text "$CHUNK_TEXT" --write-media "$MP3_FILE" >/dev/null 2>&1 || true
    if [[ -s "$MP3_FILE" ]]; then
      PART_AUDIO="$MP3_FILE"
    fi
  fi

  if [[ -n "$PART_AUDIO" && -s "$PART_AUDIO" ]]; then
    AUDIO_PARTS+=("$PART_AUDIO")
  fi
done

OGG_FILE="$TMP_DIR/voice.ogg"
if [[ "${#AUDIO_PARTS[@]}" -gt 0 && -n "$FFMPEG_BIN" && -x "$FFMPEG_BIN" ]]; then
  if [[ "${#AUDIO_PARTS[@]}" -eq 1 ]]; then
    "$FFMPEG_BIN" -y -i "${AUDIO_PARTS[0]}" -c:a libopus -b:a 32k -vbr on "$OGG_FILE" >/dev/null 2>&1 || true
  else
    CONCAT_FILE="$TMP_DIR/concat.txt"
    : > "$CONCAT_FILE"
    for P in "${AUDIO_PARTS[@]}"; do
      printf "file '%s'\n" "$P" >> "$CONCAT_FILE"
    done
    "$FFMPEG_BIN" -y -f concat -safe 0 -i "$CONCAT_FILE" -c:a libopus -b:a 32k -vbr on "$OGG_FILE" >/dev/null 2>&1 || true
  fi
fi

if [[ -s "$OGG_FILE" ]]; then
  VOICE_RESP="$(curl -sS -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendVoice" \
    -F "chat_id=${TELEGRAM_CHAT_ID}" \
    -F "voice=@${OGG_FILE}")"
  if echo "$VOICE_RESP" | grep -q '"ok":true'; then
    echo "Telegram text and combined OGG voice note (${#AUDIO_PARTS[@]} part(s)) sent."
  else
    echo "Telegram text sent, but sendVoice failed: $VOICE_RESP" >&2
    exit 1
  fi
else
  echo "Telegram text sent (voice skipped)."
fi
