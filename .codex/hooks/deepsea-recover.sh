#!/usr/bin/env bash

# SessionStart(startup|compact) hook. Its stdout becomes developer
# context, so keep it factual, concise, and free of service-start side effects.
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
      const fields = [value.cwd, value.source, value.session_id]
        .map((field) => typeof field === "string" ? field.replace(/\t|\r|\n/g, " ") : "");
      process.stdout.write(fields.join("\t"));
    });
  ' 2>/dev/null
}

FIELDS="$(read_payload_fields)"
IFS=$'\t' read -r PAYLOAD_CWD SOURCE SESSION_ID <<< "$FIELDS"

if [[ -n "${PAYLOAD_CWD:-}" && -d "$PAYLOAD_CWD" ]]; then
  cd "$PAYLOAD_CWD" || exit 0
fi

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
SCRIPT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

if [[ -z "$ROOT" || "$ROOT" != "$SCRIPT_ROOT" || ! -x "$ROOT/run.sh" ]]; then
  exit 0
fi

print_command() {
  "$@"
  local exit_code=$?
  if [[ $exit_code -ne 0 ]]; then
    printf '[命令退出码：%s]\n' "$exit_code"
  fi
  return 0
}

printf 'DeepSea 自动恢复状态（SessionStart: %s）\n' "${SOURCE:-unknown}"
printf '会话：%s\n' "${SESSION_ID:-unknown}"
printf '\n## 实时位置\n\n'
print_command pwd

printf '\n## 实时 Git 状态\n\n'
print_command git -c core.quotepath=false status --short

printf '\n## 实时改动摘要\n\n'
print_command git -c core.quotepath=false diff --stat
print_command git -c core.quotepath=false diff --cached --stat

printf '\n## Harness 与当前焦点\n\n'
printf '快速恢复校验：只检查功能注册表、当前焦点和 Hook 配置。\n'
printf '完整 harness 仍由人工运行器执行。\n\n'
print_command node "$ROOT/scripts/check-codex-hooks.mjs"
print_command node "$ROOT/scripts/harness-status.mjs"

SNAPSHOT="$ROOT/.codex/runtime/last-compaction.md"
if [[ -f "$SNAPSHOT" ]]; then
  printf '\n## 最近压缩前快照\n\n'
  # A compact snapshot is already bounded to short command outputs. Keep the
  # injected developer context bounded in case a future worktree is unusually noisy.
  sed -n '1,240p' "$SNAPSHOT"
else
  printf '\n## 最近压缩前快照\n\n当前会话尚无快照（通常是首次启动或从旧会话恢复）。\n'
fi

printf '\n恢复规则：以上为实时检查结果；没有自动启动开发服务或 HarmonyOS 工程。\n'
