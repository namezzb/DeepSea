#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMAND="${1:-resume}"

show_usage() {
  cat <<'EOF'
用法：./run.sh [resume|status|check|dev]

  resume  校验 harness、显示恢复上下文，再启动已配置的开发运行器。
  status  校验 harness，仅显示恢复上下文。
  check   校验 harness 文件与功能注册表。
  dev     不显示恢复上下文，直接启动已配置的开发运行器。
EOF
}

check_harness() {
  "$ROOT/scripts/check-harness.sh"
}

show_status() {
  node "$ROOT/scripts/harness-status.mjs"
}

start_dev() {
  if [[ ! -x "$ROOT/scripts/dev.sh" ]]; then
    echo "尚未配置开发运行器。" >&2
    echo "请先完成 F-001：用已验证的 HarmonyOS 开发命令创建 scripts/dev.sh。" >&2
    return 2
  fi

  exec "$ROOT/scripts/dev.sh"
}

case "$COMMAND" in
  check)
    check_harness
    ;;
  status)
    check_harness
    show_status
    ;;
  dev)
    check_harness
    start_dev
    ;;
  resume)
    check_harness
    show_status
    echo
    echo "正在启动已配置的开发运行器……"
    start_dev
    ;;
  -h|--help|help)
    show_usage
    ;;
  *)
    echo "未知命令：$COMMAND" >&2
    show_usage >&2
    exit 2
    ;;
esac
