#!/usr/bin/env bash

# PreCompact hook: save an objective, local recovery snapshot. It does not
# infer feature completion and never writes progress.md or memory.md.
set -uo pipefail

PAYLOAD="$(cat || true)"

read_payload_fields() {
  printf '%s' "$PAYLOAD" | node -e '
    let input = "";
    process.stdin.setEncoding("utf8");
    process.stdin.on("data", (chunk) => { input += chunk; });
    process.stdin.on("end", () => {
      let value = {};
      try { value = JSON.parse(input); } catch {}
      const fields = [value.cwd, value.trigger, value.session_id, value.turn_id]
        .map((field) => typeof field === "string" ? field.replace(/\t|\r|\n/g, " ") : "");
      process.stdout.write(fields.join("\t"));
    });
  ' 2>/dev/null
}

FIELDS="$(read_payload_fields)"
IFS=$'\t' read -r PAYLOAD_CWD TRIGGER SESSION_ID TURN_ID <<< "$FIELDS"

if [[ -n "${PAYLOAD_CWD:-}" && -d "$PAYLOAD_CWD" ]]; then
  cd "$PAYLOAD_CWD" || exit 0
fi

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
SCRIPT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# A project hook can be inherited from another cwd; only act for this checkout.
if [[ -z "$ROOT" || "$ROOT" != "$SCRIPT_ROOT" || ! -x "$ROOT/run.sh" ]]; then
  exit 0
fi

RUNTIME_DIR="$ROOT/.codex/runtime"
SNAPSHOT="$RUNTIME_DIR/last-compaction.md"
TEMP_SNAPSHOT="$SNAPSHOT.tmp"
mkdir -p "$RUNTIME_DIR"

section() {
  local title="$1"
  shift
  printf '\n## %s\n\n' "$title"
  "$@"
  local exit_code=$?
  if [[ $exit_code -ne 0 ]]; then
    printf '\n[命令退出码：%s]\n' "$exit_code"
  fi
  return 0
}

marked_section() {
  local source="$1"
  local start_marker="$2"
  local end_marker="$3"
  awk -v start="$start_marker" -v end="$end_marker" '
    index($0, start) { printing = 1 }
    printing { print }
    index($0, end) && printing { exit }
  ' "$source" 2>/dev/null || true
}

quick_consistency_check() {
  node "$ROOT/scripts/harness-status.mjs" --check-only || return $?
  node "$ROOT/scripts/check-codex-hooks.mjs" || return $?
  printf '快速一致性检查通过。\n'
}

{
  printf '# DeepSea 压缩前快照\n\n'
  printf -- '- 时间：%s\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')"
  printf -- '- 触发：%s\n' "${TRIGGER:-unknown}"
  printf -- '- 会话：%s\n' "${SESSION_ID:-unknown}"
  printf -- '- 回合：%s\n' "${TURN_ID:-unknown}"
  printf -- '- Git 根目录：%s\n' "$ROOT"

  section '版本位置' bash -c 'printf "%s" "- 分支："; git -c core.quotepath=false branch --show-current; printf "%s" "- HEAD："; git -c core.quotepath=false rev-parse --short HEAD'
  section '工作区状态' git -c core.quotepath=false status --short
  section '未暂存改动摘要' git -c core.quotepath=false diff --stat
  section '未暂存改动文件' git -c core.quotepath=false diff --name-only
  section '暂存改动摘要' git -c core.quotepath=false diff --cached --stat
  section '暂存改动文件' git -c core.quotepath=false diff --cached --name-only
  section '快速一致性检查' quick_consistency_check

  printf '\n## 当前焦点（来自 progress.md）\n\n'
  marked_section "$ROOT/progress.md" '<!-- harness:current-start -->' '<!-- harness:current-end -->'

  printf '\n## 当前有效经验（来自 memory.md）\n\n'
  marked_section "$ROOT/memory.md" '<!-- harness:active-lessons-start -->' '<!-- harness:active-lessons-end -->'
} > "$TEMP_SNAPSHOT"

mv "$TEMP_SNAPSHOT" "$SNAPSHOT"

# PreCompact ignores ordinary stdout. Emit only its documented JSON status form.
node -e 'process.stdout.write(JSON.stringify({ systemMessage: process.argv[1] }) + "\n")' \
  'DeepSea：压缩前快照已保存到 .codex/runtime/last-compaction.md。' \
  2>/dev/null || true
