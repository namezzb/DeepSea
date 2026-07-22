#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PAYLOAD='{"cwd":"'"$ROOT"'","session_id":"hook-test","turn_id":"hook-test-turn","trigger":"manual","source":"compact"}'
RECOVERY_OUTPUT="$(mktemp)"
trap 'rm -f "$RECOVERY_OUTPUT"' EXIT

node "$ROOT/scripts/check-codex-hooks.mjs" >/dev/null

PRECOMPACT_STARTED="$SECONDS"
printf '%s' "$PAYLOAD" | "$ROOT/.codex/hooks/deepsea-precompact.sh" >/dev/null
PRECOMPACT_ELAPSED=$((SECONDS - PRECOMPACT_STARTED))
if (( PRECOMPACT_ELAPSED >= 8 )); then
  echo "PreCompact hook 超过 8 秒快速预算：${PRECOMPACT_ELAPSED}s" >&2
  exit 1
fi

SNAPSHOT="$ROOT/.codex/runtime/last-compaction.md"
[[ -f "$SNAPSHOT" ]]
rg -q '^# DeepSea 压缩前快照$' "$SNAPSHOT"
rg -q '^## 快速一致性检查$' "$SNAPSHOT"
rg -q '^快速一致性检查通过。$' "$SNAPSHOT"
if awk '/^## 快速一致性检查$/ { exit } { print }' "$SNAPSHOT" | rg -q '\\[0-7]{3}'; then
  echo "快照不应使用 Git 的八进制路径转义。" >&2
  exit 1
fi

RECOVERY_STARTED="$SECONDS"
printf '%s' "$PAYLOAD" | "$ROOT/.codex/hooks/deepsea-recover.sh" > "$RECOVERY_OUTPUT"
RECOVERY_ELAPSED=$((SECONDS - RECOVERY_STARTED))
if (( RECOVERY_ELAPSED >= 8 )); then
  echo "SessionStart hook 超过 8 秒快速预算：${RECOVERY_ELAPSED}s" >&2
  exit 1
fi
rg -q '^DeepSea 自动恢复状态（SessionStart: compact）$' "$RECOVERY_OUTPUT"
rg -q '^## Harness 与当前焦点$' "$RECOVERY_OUTPUT"
rg -q '^快速恢复校验：只检查功能注册表、当前焦点和 Hook 配置。$' "$RECOVERY_OUTPUT"
rg -q '^深境 harness 状态$' "$RECOVERY_OUTPUT"
rg -q '^当前功能注册表状态$' "$RECOVERY_OUTPUT"
rg -q '^## 最近压缩前快照$' "$RECOVERY_OUTPUT"
if awk '/^## Harness 与当前焦点$/ { exit } { print }' "$RECOVERY_OUTPUT" | rg -q '\\[0-7]{3}'; then
  echo "恢复包中的实时 Git 状态不应使用八进制路径转义。" >&2
  exit 1
fi

echo "Codex Hook 行为测试通过。"
