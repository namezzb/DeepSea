#!/usr/bin/env bash

# 运行证据一旦开始采集，失败路径只能保留它，不能以第二次采集覆盖首轮事实。
# 此文件只供 test.sh 与其受控回归测试 source，不是公共 CLI。

runtime_evidence_capture_started() {
  local run_dir="$1"
  [[ -s "$run_dir/runtime-evidence-capture-started.txt" ]]
}

mark_runtime_evidence_capture_started() {
  local run_dir="$1"
  printf 'capture_started_at_utc=%s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" \
    > "$run_dir/runtime-evidence-capture-started.txt"
}
