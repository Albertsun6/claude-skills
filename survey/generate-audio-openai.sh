#!/usr/bin/env bash
# generate-audio-openai.sh — OpenAI TTS fallback for /survey reports
#
# Usage: generate-audio-openai.sh <report.md>
# Output: <report.md>.audio.mp3
# Requires: $OPENAI_API_KEY env var; curl + jq
# Exit codes:
#   0  — success
#   2  — usage / report not found / no OPENAI_API_KEY
#   65 — dependency unavailable (curl/jq)
#   66 — OpenAI API call failed
#
# 仅在 generate-audio.sh 失败（非 macOS 或 say 不可用）且用户已 export OPENAI_API_KEY 时调用

set -euo pipefail

REPORT="${1:-}"
if [[ -z "$REPORT" || ! -f "$REPORT" ]]; then
  echo "Usage: $0 <report.md>" >&2
  exit 2
fi

if [[ -z "${OPENAI_API_KEY:-}" ]]; then
  echo "Audio generation: skipped (OPENAI_API_KEY not set)" >&2
  exit 2
fi

for cmd in curl jq; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Audio generation: skipped ($cmd unavailable)" >&2
    exit 65
  fi
done

OUT="${REPORT}.audio.mp3"
TMP_SCRIPT=$(mktemp /tmp/survey-narration.XXXXXX.txt)
trap 'rm -f "$TMP_SCRIPT"' EXIT

# Same narration extraction as generate-audio.sh
{
  echo "调研报告：$(basename "$REPORT" .md)"
  echo ""
  awk '
    /^## / {
      if ($0 ~ /执行摘要|执行 摘要|推荐|结论|conclusion|summary|verdict/i) {
        capture=1; print ""; next
      } else {
        capture=0; next
      }
    }
    capture { print }
  ' "$REPORT" \
    | sed -E '
        s/\*\*([^*]+)\*\*/\1/g
        s/\*([^*]+)\*/\1/g
        s/\[([^]]+)\]\([^)]+\)/\1/g
        s/`([^`]+)`/\1/g
        s/^[[:space:]]*[-*+>]+[[:space:]]*//
        s/^#+[[:space:]]+//
        /^[[:space:]]*$/d
      ' \
    | awk 'NR<=100'
  echo ""
  echo "完整报告见 $REPORT"
} > "$TMP_SCRIPT"

# OpenAI TTS API: model=tts-1, voice=alloy（中性 voice，支持中英混合）
NARRATION=$(jq -Rs . < "$TMP_SCRIPT")

VOICE="${SURVEY_AUDIO_VOICE:-alloy}"
MODEL="${SURVEY_AUDIO_MODEL:-tts-1}"

HTTP_CODE=$(curl -s -o "$OUT" -w "%{http_code}" \
  -X POST "https://api.openai.com/v1/audio/speech" \
  -H "Authorization: Bearer $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"model\":\"$MODEL\",\"voice\":\"$VOICE\",\"input\":$NARRATION,\"response_format\":\"mp3\"}" \
  || echo "000")

if [[ "$HTTP_CODE" != "200" ]]; then
  echo "Audio generation: failed (OpenAI API returned HTTP $HTTP_CODE)" >&2
  # Output may contain error JSON, log it
  head -c 500 "$OUT" >&2 2>/dev/null || true
  rm -f "$OUT"
  exit 66
fi

echo "Audio overview: $OUT (voice: $VOICE, model: $MODEL)"
exit 0
