#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT/app"
MANIFEST="$ROOT/tests/manifest.json"
DEVECO_APP="${DEVECO_APP:-/Applications/DevEco-Studio.app}"
DEVECO_SDK_HOME="${DEVECO_SDK_HOME:-$DEVECO_APP/Contents/sdk}"
NODE_HOME="${NODE_HOME:-$DEVECO_APP/Contents/tools/node}"
HVIGORW="$DEVECO_APP/Contents/tools/hvigor/bin/hvigorw"
HDC="$DEVECO_APP/Contents/sdk/default/openharmony/toolchains/hdc"
HDC_TARGET="${DEEPSEA_HDC_TARGET:-127.0.0.1:5555}"
BUNDLE_NAME="${DEEPSEA_BUNDLE_NAME:-com.zzb.deepsea}"
UNIT_RESULT="$PROJECT_ROOT/entry/.test/default/intermediates/test/coverage_data/test_result.txt"
MODE="${1:-quick}"
FEATURE_ID=""

DEFAULT_FEATURE="$(node -e "const m=require(process.argv[1]); process.stdout.write(m.defaultFeature)" "$MANIFEST")"
case "$MODE" in
  feature)
    FEATURE_ID="${2:-}"
    if [[ -z "$FEATURE_ID" ]]; then
      echo "用法：./run.sh test feature <功能 ID>" >&2
      exit 2
    fi
    ;;
  quick) FEATURE_ID="$DEFAULT_FEATURE" ;;
  ui) FEATURE_ID="$DEFAULT_FEATURE" ;;
  all) FEATURE_ID="$DEFAULT_FEATURE" ;;
  *)
    echo "未知测试模式：$MODE" >&2
    echo "用法：./run.sh test [quick|ui|all|feature <功能 ID>]" >&2
    exit 2
    ;;
esac

# feature 是可写入 features.json 的完整产品验收，不能静默退回本机模拟器。
# 日常 dev/ui 工程链路仍可沿用默认 Pura 90；只有 feature 闭环强制用户显式
# 指定一台非本地 HDC 目标，确保“通过”始终有实体设备证据。
if [[ "$MODE" == "feature" ]]; then
  case "${DEEPSEA_HDC_TARGET:-}" in
    ''|127.0.0.1:*|localhost:*|::1:*)
      echo "功能真机验收必须显式设置非模拟器 DEEPSEA_HDC_TARGET；不会回退到 Pura 90。" >&2
      exit 2
      ;;
  esac
fi

node -e 'const m=require(process.argv[1]); if (!m.features[process.argv[2]]) process.exit(1)' \
  "$MANIFEST" "$FEATURE_ID" || {
    echo "测试清单中没有功能：$FEATURE_ID" >&2
    exit 2
  }

RUN_LABEL="$MODE-$FEATURE_ID"
RUN_ID="$(date '+%Y%m%d-%H%M%S')-$RUN_LABEL"
RUN_DIR="${DEEPSEA_TEST_ARTIFACT_ROOT:-$ROOT/artifacts/test-runs}/$RUN_ID"
mkdir -p "$RUN_DIR"

STAGE="初始化"
RESULT="failed"
DEVICE_APP_DEPLOYED=false

write_result() {
  local exit_code="$1"
  RUN_ID_VALUE="$RUN_ID" RUN_LABEL_VALUE="$RUN_LABEL" RESULT_VALUE="$RESULT" \
    STAGE_VALUE="$STAGE" EXIT_CODE_VALUE="$exit_code" RUN_DIR_VALUE="$RUN_DIR" \
    node -e 'const fs=require("fs"); const e=process.env; fs.writeFileSync(process.argv[1], JSON.stringify({schemaVersion:1,runId:e.RUN_ID_VALUE,scope:e.RUN_LABEL_VALUE,result:e.RESULT_VALUE,stage:e.STAGE_VALUE,exitCode:Number(e.EXIT_CODE_VALUE),artifactDirectory:e.RUN_DIR_VALUE}, null, 2)+"\n")' \
    "$RUN_DIR/result.json"
}

finish() {
  local exit_code="$?"
  trap - EXIT
  if [[ "$exit_code" -ne 0 && "$DEVICE_APP_DEPLOYED" == true ]]; then
    collect_device_evidence || true
  fi
  write_result "$exit_code"
  echo
  echo "测试结果：${RESULT}（阶段：${STAGE}）"
  echo "证据目录：$RUN_DIR"
  exit "$exit_code"
}
trap finish EXIT

for required_path in "$PROJECT_ROOT" "$MANIFEST" "$DEVECO_SDK_HOME" "$NODE_HOME" "$HVIGORW"; do
  if [[ ! -e "$required_path" ]]; then
    STAGE="环境检查"
    echo "缺少测试环境路径：$required_path" >&2
    exit 2
  fi
done

printf 'run_id=%s\nscope=%s\npwd=%s\ndev_eco=%s\nhdc_target=%s\n' \
  "$RUN_ID" "$RUN_LABEL" "$ROOT" "$DEVECO_APP" "$HDC_TARGET" > "$RUN_DIR/environment.txt"
git -C "$ROOT" -c core.quotepath=false status --short > "$RUN_DIR/git-status.txt"

run_content_registry_internal() {
  STAGE="内容登记内部构建校验"
  echo "[$STAGE]"
  node "$ROOT/scripts/verify-content-registry.mjs" --target internal \
    | tee "$RUN_DIR/content-registry-internal.log"
}

run_content_registry_release_tests() {
  [[ "$FEATURE_ID" == "F-006" ]] || return 0
  STAGE="F-006 发布资格门禁"
  echo "[$STAGE]"
  node "$ROOT/scripts/test-content-registry.mjs" \
    | tee "$RUN_DIR/content-registry-release-gate.log"
}

run_hvigor() {
  local target="$1"
  local task="$2"
  DEVECO_SDK_HOME="$DEVECO_SDK_HOME" NODE_HOME="$NODE_HOME" \
    "$HVIGORW" --mode module -p "module=entry@$target" -p product=default "$task" --no-daemon
}

run_unit() {
  STAGE="宿主单元测试"
  echo "[$STAGE] ArkTS/Hypium"
  rm -f "$UNIT_RESULT"
  (cd "$PROJECT_ROOT" && run_hvigor default test) 2>&1 | tee "$RUN_DIR/unit.log"
  [[ -f "$UNIT_RESULT" ]] && cp "$UNIT_RESULT" "$RUN_DIR/unit-result.txt"
  if [[ ! -s "$RUN_DIR/unit-result.txt" ]] || \
     ! grep -Eq 'Tests run: [1-9][0-9]*, Failure: 0, Error: 0, Pass: [1-9][0-9]*' "$RUN_DIR/unit-result.txt"; then
    echo "宿主单测报告未满足通过条件；不能只依据 Hvigor 退出码。" >&2
    return 1
  fi
}

device_connected() {
  "$HDC" list targets 2>/dev/null | tr -d '\r' | awk -v target="$HDC_TARGET" '$0 == target { found = 1 } END { exit !found }'
}

capture_ui() {
  local label="$1"
  local remote="/data/local/tmp/deepsea-${RUN_ID}-${label}.json"
  "$HDC" -t "$HDC_TARGET" shell "uitest dumpLayout -p $remote -b $BUNDLE_NAME" \
    > "$RUN_DIR/ui-${label}-command.log" 2>&1
  "$HDC" -t "$HDC_TARGET" file recv "$remote" "$RUN_DIR/ui-${label}.json" \
    >> "$RUN_DIR/ui-${label}-command.log" 2>&1
  "$HDC" -t "$HDC_TARGET" shell "rm -f $remote" >/dev/null 2>&1 || true
}

capture_screenshot() {
  local remote="/data/local/tmp/deepsea-${RUN_ID}.jpeg"
  "$HDC" -t "$HDC_TARGET" shell "snapshot_display -f $remote" \
    > "$RUN_DIR/screenshot-command.log" 2>&1
  "$HDC" -t "$HDC_TARGET" file recv "$remote" "$RUN_DIR/screenshot.jpeg" \
    >> "$RUN_DIR/screenshot-command.log" 2>&1
  "$HDC" -t "$HDC_TARGET" shell "rm -f $remote" >/dev/null 2>&1 || true
}

capture_motion_frames() {
  [[ "$FEATURE_ID" == "F-003" ]] || return 0
  local frame_dir="$RUN_DIR/motion-frames"
  local capture_log="$frame_dir/capture.log"
  local sample frame index remote
  mkdir -p "$frame_dir"
  : > "$capture_log"
  # Six moments over roughly 10–15 seconds, with a close pair at each moment:
  # wide spacing exposes route and lighting movement, while close pairs expose
  # fast tail/fin deformation without relying on unavailable screen recording.
  for sample in 1 2 3 4 5 6; do
    for frame in 1 2; do
      index=$(( (sample - 1) * 2 + frame ))
      remote="/data/local/tmp/deepsea-${RUN_ID}-motion-${index}.jpeg"
      "$HDC" -t "$HDC_TARGET" shell "snapshot_display -f $remote" >> "$capture_log" 2>&1
      "$HDC" -t "$HDC_TARGET" file recv "$remote" "$frame_dir/frame-${index}.jpeg" >> "$capture_log" 2>&1
      "$HDC" -t "$HDC_TARGET" shell "rm -f $remote" >/dev/null 2>&1 || true
      [[ "$frame" == "1" ]] && sleep 0.12
    done
    [[ "$sample" != "6" ]] && sleep 1.45
  done
  shasum -a 256 "$frame_dir"/frame-*.jpeg > "$frame_dir/sha256.txt"
}

wait_for_ui_text() {
  local expected="$1"
  local timeout_seconds="$2"
  local deadline=$((SECONDS + timeout_seconds))
  while (( SECONDS < deadline )); do
    capture_ui ready-probe || true
    if [[ -s "$RUN_DIR/ui-ready-probe.json" ]] && grep -Fq -- "$expected" "$RUN_DIR/ui-ready-probe.json"; then
      printf 'ready_text=%s\nwaited_seconds=%s\n' "$expected" "$((timeout_seconds - (deadline - SECONDS)))" \
        > "$RUN_DIR/ui-ready-wait.txt"
      return 0
    fi
    sleep 1
  done
  printf 'timeout_text=%s\ntimeout_seconds=%s\n' "$expected" "$timeout_seconds" \
    > "$RUN_DIR/ui-ready-wait.txt"
  return 1
}

capture_hilog_snapshot() {
  local destination="$1"
  "$HDC" -t "$HDC_TARGET" shell "hilog -x" 2>/dev/null | \
    grep -E 'com\.zzb\.deepsea|DeepSea|DEEPSEA_|APP_CRASH|cppcrash|fatal signal|SIGSEGV' \
    > "$destination" || true
}

assemble_hilog_evidence() {
  : > "$RUN_DIR/hilog-filtered.log"
  local snapshot
  for snapshot in "$RUN_DIR/hilog-ui-test.log" "$RUN_DIR/hilog-runtime.log"; do
    [[ -s "$snapshot" ]] || continue
    cat "$snapshot" >> "$RUN_DIR/hilog-filtered.log"
  done
}

collect_device_evidence() {
  device_connected || return 0
  "$HDC" -t "$HDC_TARGET" shell "pidof $BUNDLE_NAME" > "$RUN_DIR/app-process.txt" 2>&1 || true
  wait_for_ui_text '10 种生物均已产生可测三维运动' 15 || true
  capture_ui before || true
  sleep 2
  capture_ui after || true
  capture_screenshot || true
  capture_motion_frames || true
  capture_hilog_snapshot "$RUN_DIR/hilog-runtime.log"
  assemble_hilog_evidence
}

restart_application_for_evidence() {
  "$HDC" -t "$HDC_TARGET" shell "aa force-stop $BUNDLE_NAME" \
    >> "$RUN_DIR/restart-for-evidence.log" 2>&1 || true
  "$HDC" -t "$HDC_TARGET" shell "aa start -a EntryAbility -b $BUNDLE_NAME -m entry" \
    >> "$RUN_DIR/restart-for-evidence.log" 2>&1
}

validate_screenshot() {
  local min_width min_height min_bytes width height bytes
  read -r min_width min_height min_bytes < <(node -e 'const m=require(process.argv[1]).features[process.argv[2]].runtime.screenshot; console.log(m.minWidth,m.minHeight,m.minBytes)' "$MANIFEST" "$FEATURE_ID")
  bytes="$(stat -f '%z' "$RUN_DIR/screenshot.jpeg")"
  width="$(sips -g pixelWidth "$RUN_DIR/screenshot.jpeg" | awk '/pixelWidth/ {print $2}')"
  height="$(sips -g pixelHeight "$RUN_DIR/screenshot.jpeg" | awk '/pixelHeight/ {print $2}')"
  printf 'width=%s\nheight=%s\nbytes=%s\n' "$width" "$height" "$bytes" > "$RUN_DIR/screenshot-metadata.txt"
  [[ "$width" =~ ^[0-9]+$ && "$height" =~ ^[0-9]+$ && "$bytes" =~ ^[0-9]+$ ]] || return 1
  (( width >= min_width && height >= min_height && bytes >= min_bytes ))
}

validate_motion_frames() {
  [[ "$FEATURE_ID" == "F-003" ]] || return 0
  local frame_dir="$RUN_DIR/motion-frames"
  local frame_count unique_count audit_dir audit_frame
  frame_count="$(find "$frame_dir" -type f -name 'frame-*.jpeg' -size +0c | wc -l | tr -d ' ')"
  unique_count="$(awk '{print $1}' "$frame_dir/sha256.txt" | sort -u | wc -l | tr -d ' ')"
  printf 'frames=%s\nunique_hashes=%s\n' "$frame_count" "$unique_count" > "$frame_dir/summary.txt"
  (( frame_count == 12 && unique_count >= 6 )) || return 1
  audit_dir="$(mktemp -d /tmp/deepsea-frame-audit-XXXXXX)"
  for audit_frame in 1 3 5 7 9 11; do
    sips -s format bmp "$frame_dir/frame-${audit_frame}.jpeg" \
      --out "$audit_dir/frame-${audit_frame}.bmp" >/dev/null
  done
  if ! node "$ROOT/scripts/verify-frame-motion.mjs" "$MANIFEST" "$FEATURE_ID" \
      "$audit_dir/frame-1.bmp" "$audit_dir/frame-3.bmp" "$audit_dir/frame-5.bmp" \
      "$audit_dir/frame-7.bmp" "$audit_dir/frame-9.bmp" "$audit_dir/frame-11.bmp" \
      | tee "$frame_dir/background-motion.json"; then
    rm -rf "$audit_dir"
    return 1
  fi
  rm -rf "$audit_dir"
}

run_device_ui() {
  for required_path in "$HDC"; do
    [[ -x "$required_path" ]] || { echo "缺少设备测试工具：$required_path" >&2; return 2; }
  done

  STAGE="ArkWeb 离线包构建"
  "$ROOT/scripts/build-web.sh" 2>&1 | tee "$RUN_DIR/build-web.log"

  STAGE="应用 HAP 构建"
  echo "[$STAGE]"
  (cd "$PROJECT_ROOT" && run_hvigor default assembleHap) 2>&1 | tee "$RUN_DIR/build-app.log"

  STAGE="ohosTest HAP 构建"
  echo "[$STAGE]"
  (cd "$PROJECT_ROOT" && run_hvigor ohosTest assembleHap) 2>&1 | tee "$RUN_DIR/build-ohos-test.log"
  local app_hap test_hap
  app_hap="$($ROOT/scripts/find-hap.sh app)"
  test_hap="$($ROOT/scripts/find-hap.sh test)"
  printf 'app_hap=%s\ntest_hap=%s\n' "$app_hap" "$test_hap" > "$RUN_DIR/hap-paths.txt"

  STAGE="设备部署"
  echo "[$STAGE] $HDC_TARGET"
  # 必须在 device.sh 启动应用前清空日志：F-030 的首次真实进入就是重入变体
  # 证据的一部分；若在启动后清空，会丢掉 visit=1，只留下重启后的 visit=2。
  "$HDC" -t "$HDC_TARGET" shell "hilog -r" >/dev/null 2>&1 || true
  # install -r 不保证终止旧进程。先停止已有实例，确保 UI 用例从一个新的
  # Index 生命周期开始，避免上一轮已消费的生态状态污染本轮真实手势。
  "$HDC" -t "$HDC_TARGET" shell "aa force-stop $BUNDLE_NAME" \
    > "$RUN_DIR/pretest-restart.log" 2>&1 || true
  "$ROOT/scripts/device.sh" "$app_hap" 2>&1 | tee "$RUN_DIR/deploy.log"
  DEVICE_APP_DEPLOYED=true
  "$HDC" -t "$HDC_TARGET" install -r "$test_hap" 2>&1 | tee "$RUN_DIR/install-test-hap.log"

  STAGE="设备 UI 测试"
  echo "[$STAGE] ArkXTest/UiTest"
  "$HDC" -t "$HDC_TARGET" shell \
    "aa test -b $BUNDLE_NAME -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 60000 -w 180000" \
    2>&1 | tee "$RUN_DIR/ui-test.log"
  if ! grep -Eq 'OHOS_REPORT_RESULT: stream=Tests run: [1-9][0-9]*, Failure: 0, Error: 0, Pass: [1-9][0-9]*' "$RUN_DIR/ui-test.log" || \
     ! grep -q 'TestFinished-ResultCode: 0' "$RUN_DIR/ui-test.log"; then
    echo "设备报告未满足通过条件；不能只依据 aa test 退出码。" >&2
    return 1
  fi

  # F-030 的 dwell/presentation 是 UI 真实手势后的短时事件；先在重启前冻结
  # 完整系统日志快照，再采集续潜重访，避免高频 ArkWeb 日志挤出早期事实。
  capture_hilog_snapshot "$RUN_DIR/hilog-ui-test.log"

  STAGE="运行证据采集"
  : > "$RUN_DIR/restart-for-evidence.log"
  restart_application_for_evidence
  if [[ "$FEATURE_ID" == "F-030" ]]; then
    # 两次实际进程启动才构成可审计的重访：先等待第一次进入真正就绪并写入
    # 本地 visit ledger，再启动第二次；不以测试计数器或伪造事件代替产品路径。
    wait_for_ui_text '10 种生物均已产生可测三维运动' 15 || true
    restart_application_for_evidence
  fi
  sleep 2
  collect_device_evidence
  if [[ ! -s "$RUN_DIR/ui-before.json" || ! -s "$RUN_DIR/ui-after.json" || ! -s "$RUN_DIR/screenshot.jpeg" ]] || \
     ! grep -Eq '^[0-9]+([[:space:]][0-9]+)*$' "$RUN_DIR/app-process.txt"; then
    echo "设备测试通过，但运行证据不完整。" >&2
    return 1
  fi
  node "$ROOT/scripts/verify-runtime-evidence.mjs" "$MANIFEST" "$FEATURE_ID" \
    "$RUN_DIR/ui-before.json" "$RUN_DIR/ui-after.json" "$RUN_DIR/hilog-filtered.log" \
    2>&1 | tee "$RUN_DIR/runtime-verification.log"
  if ! validate_screenshot; then
    echo "截图尺寸或文件大小未满足测试清单。" >&2
    return 1
  fi
  if ! validate_motion_frames; then
    echo "F-003 真机连续帧数量、动态唯一性或开放水域动态不足。" >&2
    return 1
  fi
}

run_performance_gate() {
  [[ "$FEATURE_ID" == "F-004" ]] || return 0
  STAGE="F-004 持续性能与热稳定门禁"
  echo "[$STAGE] 目标真机 10–15 分钟受控时序"
  "$ROOT/scripts/collect-performance-gate.sh" "$RUN_DIR"
  if [[ "${DEEPSEA_G2_SMOKE:-0}" == "1" ]]; then
    node "$ROOT/scripts/verify-performance-evidence.mjs" "$MANIFEST" "$FEATURE_ID" "$RUN_DIR/g2" --smoke \
      | tee "$RUN_DIR/g2/verification.log"
  else
    node "$ROOT/scripts/verify-performance-evidence.mjs" "$MANIFEST" "$FEATURE_ID" "$RUN_DIR/g2" \
      | tee "$RUN_DIR/g2/verification.log"
  fi
}

case "$MODE" in
  quick) run_content_registry_internal; run_unit ;;
  ui) run_content_registry_internal; run_device_ui ;;
  all|feature) run_content_registry_internal; run_unit; run_device_ui; run_content_registry_release_tests; run_performance_gate ;;
esac

STAGE="完成"
RESULT="passed"
