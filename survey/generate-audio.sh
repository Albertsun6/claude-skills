#!/usr/bin/env bash
# generate-audio.sh — Audio overview generator for /survey reports (macOS `say`)
#
# Usage: generate-audio.sh <report.md>
# Output: <report.md>.audio.aiff
# Env vars (optional):
#   SURVEY_AUDIO_VOICE  — override voice (default: system default)
#   SURVEY_AUDIO_RATE   — override rate WPM (default: 170)
# Exit codes:
#   0  — success
#   2  — usage / report not found
#   65 — non-macOS or `say` unavailable (caller should try generate-audio-openai.sh)
#   66 — say failed

set -euo pipefail

REPORT="${1:-}"
if [[ -z "$REPORT" || ! -f "$REPORT" ]]; then
  echo "Usage: $0 <report.md>" >&2
  exit 2
fi

# Platform detection
if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Audio generation: skipped (not macOS, current: $(uname -s))" >&2
  exit 65
fi

if ! command -v say >/dev/null 2>&1; then
  echo "Audio generation: skipped (say command unavailable on this macOS)" >&2
  exit 65
fi

OUT="${REPORT}.audio.aiff"
TMP_SCRIPT=$(mktemp /tmp/survey-narration.XXXXXX.txt)
trap 'rm -f "$TMP_SCRIPT"' EXIT

VOICE_OPT=""
[[ -n "${SURVEY_AUDIO_VOICE:-}" ]] && VOICE_OPT="-v $SURVEY_AUDIO_VOICE"
RATE_OPT="-r ${SURVEY_AUDIO_RATE:-170}"

# Extract narration: §执行摘要 / §推荐 / §结论
# Strategy: pick H2 sections that contain 执行摘要|推荐|结论|conclusion|summary
# strip markdown formatting (bold/links/code/list markers/headers/blockquotes)
{
  echo "调研报告：$(basename "$REPORT" .md)"
  echo ""

  # Awk: print contents of H2 sections whose heading matches narration keywords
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
    | awk 'NR<=100'  # cap narration length; awk consumes full input (no SIGPIPE under set -euo pipefail)

  echo ""
  echo "完整报告见 $REPORT"
} > "$TMP_SCRIPT"

# Run say
if ! say $VOICE_OPT $RATE_OPT -o "$OUT" -f "$TMP_SCRIPT" 2>&1; then
  echo "Audio generation: failed (say command returned non-zero)" >&2
  exit 66
fi

# Done
echo "Audio overview: $OUT"
# Duration info (afinfo is built-in on macOS)
if command -v afinfo >/dev/null 2>&1; then
  DURATION=$(afinfo "$OUT" 2>/dev/null | awk -F': ' '/estimated duration/ {print $2}' | head -1)
  [[ -n "$DURATION" ]] && echo "Duration: $DURATION"
fi
exit 0
