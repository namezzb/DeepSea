#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PAYLOAD='{"cwd":"'"$ROOT"'","session_id":"hook-test","turn_id":"hook-test-turn","trigger":"manual","source":"compact"}'
RECOVERY_OUTPUT="$(mktemp)"
trap 'rm -f "$RECOVERY_OUTPUT"' EXIT

node "$ROOT/scripts/check-codex-hooks.mjs" >/dev/null

printf '%s' "$PAYLOAD" | "$ROOT/.codex/hooks/deepsea-precompact.sh" >/dev/null

SNAPSHOT="$ROOT/.codex/runtime/last-compaction.md"
[[ -f "$SNAPSHOT" ]]
rg -q '^# DeepSea 压缩前快照$' "$SNAPSHOT"
rg -q '^## Harness 校验$' "$SNAPSHOT"
rg -q 'Harness 校验通过。' "$SNAPSHOT"
if awk '/^## Harness 校验$/ { exit } { print }' "$SNAPSHOT" | rg -q '\\[0-7]{3}'; then
  echo "快照不应使用 Git 的八进制路径转义。" >&2
  exit 1
fi

printf '%s' "$PAYLOAD" | "$ROOT/.codex/hooks/deepsea-recover.sh" > "$RECOVERY_OUTPUT"
rg -q '^DeepSea 自动恢复状态（SessionStart: compact）$' "$RECOVERY_OUTPUT"
rg -q '^## Harness 与当前焦点$' "$RECOVERY_OUTPUT"
rg -q '^深境 harness 状态$' "$RECOVERY_OUTPUT"
rg -q '^当前功能注册表状态$' "$RECOVERY_OUTPUT"
rg -q '^## 最近压缩前快照$' "$RECOVERY_OUTPUT"
if awk '/^## Harness 与当前焦点$/ { exit } { print }' "$RECOVERY_OUTPUT" | rg -q '\\[0-7]{3}'; then
  echo "恢复包中的实时 Git 状态不应使用八进制路径转义。" >&2
  exit 1
fi

echo "Codex Hook 行为测试通过。"
