#!/usr/bin/env bash

# 仅供 test.sh 与其受控回归测试 source。功能验收默认只能落在实体机；
# 模拟器必须由调用方显式临时授权，且其产物不能被误读为真机证据。

resolve_feature_test_target_kind() {
  local target="${1:-}"
  local allow_simulator="${2:-0}"

  case "$allow_simulator" in
    0|1) ;;
    *)
      echo "DEEPSEA_ALLOW_SIMULATOR_FEATURE 只能为 0 或 1。" >&2
      return 2
      ;;
  esac

  case "$target" in
    ''|127.0.0.1:*|localhost:*|::1:*)
      if [[ "$allow_simulator" != "1" ]]; then
        echo "功能真机验收必须显式设置非模拟器 DEEPSEA_HDC_TARGET；不会回退到 Pura 90。" >&2
        echo "临时模拟器回归须同时设置 DEEPSEA_ALLOW_SIMULATOR_FEATURE=1；其结果不构成真机验收。" >&2
        return 2
      fi
      printf '%s' 'simulator'
      ;;
    *)
      printf '%s' 'physical-device'
      ;;
  esac
}
