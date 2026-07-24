#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/scripts/record-device-review.sh"

expect_rejection() {
  local expected="$1"
  shift
  local output
  if output=$("$@" 2>&1); then
    echo "错误：真机评审参数门禁接受了无效配置" >&2
    exit 1
  fi
  if [[ "$output" != *"$expected"* ]]; then
    echo "错误：真机评审参数门禁没有返回预期信息：$expected" >&2
    echo "$output" >&2
    exit 1
  fi
}

expect_rejection "当前只支持 F-003 或 F-031" env -u DEEPSEA_HDC_TARGET "$SCRIPT" F-001
expect_rejection "必须显式设置 DEEPSEA_HDC_TARGET" env -u DEEPSEA_HDC_TARGET "$SCRIPT" F-003
expect_rejection "拒绝模拟器目标" env DEEPSEA_HDC_TARGET=127.0.0.1:5555 "$SCRIPT" F-003
expect_rejection "必须是 10–15 的整数" env DEEPSEA_HDC_TARGET=physical-device \
  DEEPSEA_REVIEW_DURATION_SECONDS=9 "$SCRIPT" F-003
expect_rejection "指定真机当前不可见" env DEEPSEA_HDC_TARGET=physical-device "$SCRIPT" F-031

echo "真机评审门禁验证通过：F-003/F-031 均拒绝错误目标、模拟器与越界时长"
