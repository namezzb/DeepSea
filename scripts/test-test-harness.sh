#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

printf '%s' '{"features":{"TEST":{"runtime":{"requiredTexts":["READY"],"motionProbe":{"pattern":"TICKS (\\d+)","group":1},"forbiddenLogPatterns":["FATAL"]}}}}' > "$TMP/manifest.json"
printf '%s' '{"text":"READY TICKS 7"}' > "$TMP/before.json"
printf '%s' '{"text":"READY TICKS 7"}' > "$TMP/static.json"
printf '%s' '{"text":"READY TICKS 9"}' > "$TMP/after.json"
printf '%s' 'all clear' > "$TMP/clean.log"
printf '%s' 'FATAL renderer' > "$TMP/fatal.log"

if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/manifest.json" TEST "$TMP/before.json" "$TMP/static.json" "$TMP/clean.log" >/dev/null 2>&1; then
  echo "错误：运行门禁接受了静止探针" >&2
  exit 1
fi
node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/manifest.json" TEST "$TMP/before.json" "$TMP/after.json" "$TMP/clean.log" >/dev/null
if node "$ROOT/scripts/verify-runtime-evidence.mjs" "$TMP/manifest.json" TEST "$TMP/before.json" "$TMP/after.json" "$TMP/fatal.log" >/dev/null 2>&1; then
  echo "错误：运行门禁接受了 fatal 日志" >&2
  exit 1
fi

echo "测试 harness 受控故障验证通过：静止探针与 fatal 日志均被拒绝"
