#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="/Users/vannethtak/.gemini/config/telegram.env"
if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing $ENV_FILE" >&2
  exit 1
fi

# shellcheck disable=SC1090
source "$ENV_FILE"

MESSAGE="${1:-}"
if [[ -z "$MESSAGE" && ! -t 0 ]]; then
  MESSAGE="$(cat)"
fi

if [[ -z "$MESSAGE" ]]; then
  echo "Usage: $0 <message>" >&2
  exit 1
fi

# Keep within Telegram's 4096-char limit
MESSAGE="${MESSAGE:0:4000}"

PAYLOAD="$(python3 - "$TELEGRAM_CHAT_ID" "$MESSAGE" <<'PY'
import json, sys
print(json.dumps({
    "chat_id": sys.argv[1],
    "text": sys.argv[2],
    "disable_web_page_preview": True,
}))
PY
)"

RESPONSE="$(curl -sS -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
  -H "Content-Type: application/json" \
  -d "$PAYLOAD")"

if ! echo "$RESPONSE" | grep -q '"ok":true'; then
  echo "Telegram error: $RESPONSE" >&2
  exit 1
fi

VOICE_CONFIG="/Users/vannethtak/.gemini/config/scripts/voice-config.json"
LAST_FILE="/Users/vannethtak/.gemini/config/sidecars/daily-tech-career-news/last-summary.txt"
python3 - "$LAST_FILE" "$MESSAGE" "$VOICE_CONFIG" <<'PY'
import datetime, json, os, sys

path, msg, cfg_path = sys.argv[1], sys.argv[2].strip(), sys.argv[3]
max_sessions = 7
if os.path.exists(cfg_path):
    try:
        with open(cfg_path, "r", encoding="utf-8") as cf:
            max_sessions = max(1, int(json.load(cf).get("max_history_sessions", 7)))
    except Exception:
        max_sessions = 7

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

ts = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
entries.append(f"{sep}{ts} ===\n{msg}")
entries = entries[-max_sessions:]

with open(path, "w", encoding="utf-8") as f:
    f.write("\n\n".join(entries) + "\n")
PY

# Strip URLs and category tags for cleaner spoken Khmer audio
SPOKEN_TEXT="$(python3 - "$MESSAGE" <<'PY'
import re, sys
text = sys.argv[1]
text = re.sub(r'https?://\S+', '', text)
text = re.sub(r'\[(AI|Security|Tech)\]\s*', '', text)
text = re.sub(r'\s+', ' ', text).strip()
print(text[:2000])
PY
)"

TMP_DIR="$(mktemp -d /tmp/telegram-voice-XXXXXX)"
trap 'rm -rf "$TMP_DIR"' EXIT

RAW_AUDIO=""
OGG_FILE="$TMP_DIR/voice.ogg"
FFMPEG_BIN="$(command -v ffmpeg || echo /opt/homebrew/bin/ffmpeg)"
EDGE_TTS_BIN="/Users/vannethtak/Library/Python/3.13/bin/edge-tts"

VOICE_CONFIG="/Users/vannethtak/.gemini/config/scripts/voice-config.json"
ENABLE_VOICE="true"
VOICE_PROVIDER="gemini"
GEMINI_MODELS="gemini-3.8-flash-lite-tts gemini-3.8-flash-tts gemini-3.1-flash-tts-preview gemini-2.5-flash-preview-tts"
GEMINI_VOICE="Puck"
VOICE_STYLE="Read in Khmer like a professional TV news anchor: clear, confident, natural, steady pace, and well-articulated"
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
print(f"GEMINI_VOICE={shlex.quote(str(cfg.get('gemini_voice', 'Puck')))}")
print(f"VOICE_STYLE={shlex.quote(str(cfg.get('voice_style', 'Read in Khmer like a professional TV news anchor: clear, confident, natural, steady pace, and well-articulated')))}")
print(f"FALLBACK_EDGE={shlex.quote(str(cfg.get('fallback_edge_tts', True)).lower())}")
PY
)"
fi

if [[ "$ENABLE_VOICE" != "true" ]]; then
  echo "Telegram text sent (voice disabled in voice-config.json)."
  exit 0
fi

# 1) Try Gemini TTS across configured API keys and models (auto-fallback on limit or error)
GEMINI_KEYS=()
[[ -n "${GEMINI_API_KEY:-}" ]] && GEMINI_KEYS+=("$GEMINI_API_KEY")
[[ -n "${GEMINI_API_KEY_2:-}" ]] && GEMINI_KEYS+=("$GEMINI_API_KEY_2")
[[ -n "${GEMINI_API_KEY_3:-}" ]] && GEMINI_KEYS+=("$GEMINI_API_KEY_3")

if [[ "$VOICE_PROVIDER" == "gemini" && -n "$SPOKEN_TEXT" && "${#GEMINI_KEYS[@]}" -gt 0 ]]; then
  TTS_REQ="$(python3 - "$SPOKEN_TEXT" "$GEMINI_VOICE" "$VOICE_STYLE" <<'PY'
import json, sys
print(json.dumps({
    "contents": [{"parts": [{"text": f"{sys.argv[3]}: {sys.argv[1]}"}]}],
    "generationConfig": {
        "responseModalities": ["AUDIO"],
        "speechConfig": {
            "voiceConfig": {
                "prebuiltVoiceConfig": {"voiceName": sys.argv[2]}
            }
        }
    }
}))
PY
)"
  TTS_JSON="$TMP_DIR/gemini_tts.json"
  for API_KEY in "${GEMINI_KEYS[@]}"; do
    for MODEL_ID in $GEMINI_MODELS; do
      HTTP_CODE="$(curl -sS -o "$TTS_JSON" -w "%{http_code}" -X POST \
        "https://generativelanguage.googleapis.com/v1beta/models/${MODEL_ID}:generateContent?key=${API_KEY}" \
        -H "Content-Type: application/json" \
        -d "$TTS_REQ" 2>/dev/null || echo "000")"
      if [[ "$HTTP_CODE" == "200" ]]; then
        WAV_FILE="$TMP_DIR/gemini.wav"
        if python3 - "$TTS_JSON" "$WAV_FILE" <<'PY'
import base64, json, sys
with open(sys.argv[1], 'r', encoding='utf-8') as f:
    data = json.load(f)
parts = data.get("candidates", [{}])[0].get("content", {}).get("parts", [])
for p in parts:
    inline = p.get("inlineData") or p.get("inline_data")
    if inline and inline.get("data"):
        with open(sys.argv[2], "wb") as out:
            out.write(base64.b64decode(inline["data"]))
        sys.exit(0)
sys.exit(1)
PY
        then
          RAW_AUDIO="$WAV_FILE"
          break 2
        fi
      fi
    done
  done
fi

# 2) Fallback to edge-tts if enabled
if [[ -z "$RAW_AUDIO" && "$FALLBACK_EDGE" == "true" && -n "$SPOKEN_TEXT" && -x "$EDGE_TTS_BIN" ]]; then
  MP3_FILE="$TMP_DIR/edge.mp3"
  "$EDGE_TTS_BIN" --voice "km-KH-PisethNeural" --text "$SPOKEN_TEXT" --write-media "$MP3_FILE" >/dev/null 2>&1 || true
  if [[ -s "$MP3_FILE" ]]; then
    RAW_AUDIO="$MP3_FILE"
  fi
fi

# 3) Convert to OGG Opus and send as Telegram Voice Note (sendVoice)
if [[ -n "$RAW_AUDIO" && -x "$FFMPEG_BIN" ]]; then
  if [[ "$RAW_AUDIO" == *.pcm ]]; then
    "$FFMPEG_BIN" -y -f s16le -ar 24000 -ac 1 -i "$RAW_AUDIO" -c:a libopus -b:a 32k -vbr on "$OGG_FILE" >/dev/null 2>&1 || true
  else
    "$FFMPEG_BIN" -y -i "$RAW_AUDIO" -c:a libopus -b:a 32k -vbr on "$OGG_FILE" >/dev/null 2>&1 || true
  fi
fi

if [[ -s "$OGG_FILE" ]]; then
  curl -sS -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendVoice" \
    -F "chat_id=${TELEGRAM_CHAT_ID}" \
    -F "voice=@${OGG_FILE}" >/dev/null || true
  echo "Telegram text and OGG voice note sent."
else
  echo "Telegram text sent (voice skipped)."
fi
