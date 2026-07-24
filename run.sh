#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMAND="${1:-resume}"

show_usage() {
  cat <<'EOF'
用法：./run.sh [resume|status|check|build|dev|test|review|dashboard]

  resume  兼容人工恢复：校验 harness、显示恢复上下文，再启动开发运行器。
  status  校验 harness，仅显示恢复上下文。
  check   校验 harness 文件与功能注册表。
  build   只构建 HarmonyOS HAP，不访问设备。
  dev     日常开发入口：不显示恢复上下文，直接启动开发运行器。
  test    测试入口：test [quick|ui|all|feature <功能 ID>]；feature 默认真机，临时模拟器需显式授权且不构成真机验收。
  review  在显式指定的 Mate 60 Pro 上录制 F-003 或 F-031 的 10–15 秒连续评审视频。
  dashboard  启动本地只读 H5 开发面板，可附加 --port <端口>。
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
    echo "请检查 scripts/dev.sh，或参阅 docs/开发运行手册.md。" >&2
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
  build)
    check_harness
    exec "$ROOT/scripts/build.sh"
    ;;
  test)
    check_harness
    shift
    exec "$ROOT/scripts/test.sh" "$@"
    ;;
  review)
    check_harness
    shift
    exec "$ROOT/scripts/record-device-review.sh" "$@"
    ;;
  dashboard)
    shift
    exec node "$ROOT/tools/agent-progress-dashboard/server.mjs" "$@"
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
