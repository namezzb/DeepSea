#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT/app"
DEVECO_APP="${DEVECO_APP:-/Applications/DevEco-Studio.app}"
DEVECO_SDK_HOME="${DEVECO_SDK_HOME:-$DEVECO_APP/Contents/sdk}"
NODE_HOME="${NODE_HOME:-$DEVECO_APP/Contents/tools/node}"
HVIGORW="$DEVECO_APP/Contents/tools/hvigor/bin/hvigorw"
HDC="$DEVECO_APP/Contents/sdk/default/openharmony/toolchains/hdc"
HDC_TARGET="${DEEPSEA_HDC_TARGET:-127.0.0.1:5555}"
BUNDLE_NAME="${DEEPSEA_BUNDLE_NAME:-com.zzb.deepsea}"
APP_HAP="$PROJECT_ROOT/entry/build/default/outputs/default/entry-default-unsigned.hap"
TEST_HAP="$PROJECT_ROOT/entry/build/default/outputs/ohosTest/entry-ohosTest-unsigned.hap"
UNIT_RESULT="$PROJECT_ROOT/entry/.test/default/intermediates/test/coverage_data/test_result.txt"
MODE="${1:-quick}"
FEATURE_ID=""

if [[ "$MODE" == "feature" ]]; then
  FEATURE_ID="${2:-}"
  if [[ -z "$FEATURE_ID" ]]; then
    echo "用法：./run.sh test feature <功能 ID>" >&2
    exit 2
  fi
  node -e 'const m=require(process.argv[1]); if (!m.features[process.argv[2]]) process.exit(1)' \
    "$ROOT/tests/manifest.json" "$FEATURE_ID" || {
      echo "测试清单中没有功能：$FEATURE_ID" >&2
      exit 2
    }
elif [[ "$MODE" != "quick" && "$MODE" != "ui" && "$MODE" != "all" ]]; then
  echo "未知测试模式：$MODE" >&2
  echo "用法：./run.sh test [quick|ui|all|feature <功能 ID>]" >&2
  exit 2
fi

RUN_LABEL="${FEATURE_ID:-$MODE}"
RUN_ID="$(date '+%Y%m%d-%H%M%S')-${RUN_LABEL}"
RUN_DIR="${DEEPSEA_TEST_ARTIFACT_ROOT:-$ROOT/artifacts/test-runs}/$RUN_ID"
mkdir -p "$RUN_DIR"

STAGE="初始化"
RESULT="failed"

write_result() {
  local exit_code="$1"
  printf '{\n  "schemaVersion": 1,\n  "runId": "%s",\n  "scope": "%s",\n  "result": "%s",\n  "stage": "%s",\n  "exitCode": %s,\n  "artifactDirectory": "%s"\n}\n' \
    "$RUN_ID" "$RUN_LABEL" "$RESULT" "$STAGE" "$exit_code" "$RUN_DIR" > "$RUN_DIR/result.json"
}

device_connected() {
  "$HDC" list targets 2>/dev/null | tr -d '\r' | awk -v target="$HDC_TARGET" '$0 == target { found = 1 } END { exit !found }'
}

collect_device_evidence() {
  if [[ ! -x "$HDC" ]] || ! device_connected; then
    printf 'HDC target unavailable: %s\n' "$HDC_TARGET" > "$RUN_DIR/device-unavailable.txt"
    return 0
  fi

  "$HDC" -t "$HDC_TARGET" shell "aa start -a EntryAbility -b $BUNDLE_NAME -m entry" \
    > "$RUN_DIR/restart-for-evidence.log" 2>&1 || true
  sleep 1

  local remote_base="/data/local/tmp/deepsea-${RUN_ID}"
  "$HDC" -t "$HDC_TARGET" shell "uitest dumpLayout -p ${remote_base}-ui.json -b $BUNDLE_NAME" \
    > "$RUN_DIR/ui-tree-command.log" 2>&1 || true
  "$HDC" -t "$HDC_TARGET" shell "uitest screenCap -p ${remote_base}-screen.png" \
    > "$RUN_DIR/screenshot-command.log" 2>&1 || \
    "$HDC" -t "$HDC_TARGET" shell "snapshot_display -f ${remote_base}-screen.png" \
      >> "$RUN_DIR/screenshot-command.log" 2>&1 || true
  "$HDC" -t "$HDC_TARGET" file recv "${remote_base}-ui.json" "$RUN_DIR/ui-tree.json" \
    >> "$RUN_DIR/ui-tree-command.log" 2>&1 || true
  "$HDC" -t "$HDC_TARGET" file recv "${remote_base}-screen.png" "$RUN_DIR/screenshot.png" \
    >> "$RUN_DIR/screenshot-command.log" 2>&1 || true
  "$HDC" -t "$HDC_TARGET" shell "pidof $BUNDLE_NAME" > "$RUN_DIR/app-process.txt" 2>&1 || true
  "$HDC" -t "$HDC_TARGET" shell "hilog -x" 2>/dev/null | \
    grep -E 'com\.zzb\.deepsea|DeepSea|APP_CRASH|FaultLogger|FATAL|ArkTS' \
    > "$RUN_DIR/hilog-filtered.log" || true
  "$HDC" -t "$HDC_TARGET" shell "rm -f ${remote_base}-ui.json ${remote_base}-screen.png" >/dev/null 2>&1 || true
}

finish() {
  local exit_code="$?"
  if [[ "$exit_code" -ne 0 ]]; then
    collect_device_evidence || true
  fi
  write_result "$exit_code"
  echo
  echo "测试结果：${RESULT}（阶段：${STAGE}）"
  echo "证据目录：$RUN_DIR"
}
trap finish EXIT

for required_path in "$PROJECT_ROOT" "$DEVECO_SDK_HOME" "$NODE_HOME" "$HVIGORW"; do
  if [[ ! -e "$required_path" ]]; then
    STAGE="环境检查"
    echo "缺少测试环境路径：$required_path" >&2
    exit 2
  fi
done

printf 'run_id=%s\nscope=%s\npwd=%s\ndev_eco=%s\nhdc_target=%s\n' \
  "$RUN_ID" "$RUN_LABEL" "$ROOT" "$DEVECO_APP" "$HDC_TARGET" > "$RUN_DIR/environment.txt"
git -C "$ROOT" -c core.quotepath=false status --short > "$RUN_DIR/git-status.txt"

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
  if [[ -f "$UNIT_RESULT" ]]; then
    cp "$UNIT_RESULT" "$RUN_DIR/unit-result.txt"
  fi
  if [[ ! -s "$RUN_DIR/unit-result.txt" ]] || \
     ! grep -Eq 'Tests run: [1-9][0-9]*, Failure: 0, Error: 0, Pass: [1-9][0-9]*' "$RUN_DIR/unit-result.txt"; then
    echo "宿主单测报告未满足通过条件；不能仅依据 Hvigor 的退出码或 BUILD SUCCESSFUL。" >&2
    return 1
  fi
}

run_device_ui() {
  STAGE="应用 HAP 构建"
  echo "[$STAGE]"
  (cd "$PROJECT_ROOT" && run_hvigor default assembleHap) 2>&1 | tee "$RUN_DIR/build-app.log"

  STAGE="ohosTest HAP 构建"
  echo "[$STAGE]"
  (cd "$PROJECT_ROOT" && run_hvigor ohosTest assembleHap) 2>&1 | tee "$RUN_DIR/build-ohos-test.log"

  STAGE="设备部署"
  echo "[$STAGE]"
  "$ROOT/scripts/device.sh" "$APP_HAP" 2>&1 | tee "$RUN_DIR/deploy.log"
  "$HDC" -t "$HDC_TARGET" shell "hilog -r" >/dev/null 2>&1 || true
  "$HDC" -t "$HDC_TARGET" install -r "$TEST_HAP" 2>&1 | tee "$RUN_DIR/install-test-hap.log"

  STAGE="设备 UI 测试"
  echo "[$STAGE] ArkXTest/UiTest"
  "$HDC" -t "$HDC_TARGET" shell \
    "aa test -b $BUNDLE_NAME -m entry_test -s unittest OpenHarmonyTestRunner" \
    2>&1 | tee "$RUN_DIR/ui-test.log"

  if ! grep -Eq 'OHOS_REPORT_RESULT: stream=Tests run: [1-9][0-9]*, Failure: 0, Error: 0, Pass: [1-9][0-9]*' "$RUN_DIR/ui-test.log" || \
     ! grep -q 'TestFinished-ResultCode: 0' "$RUN_DIR/ui-test.log"; then
    echo "设备测试报告未满足通过条件；不能仅依据 aa test 的退出码。" >&2
    return 1
  fi

  STAGE="设备证据采集"
  echo "[$STAGE] UI 树、截图、进程与日志"
  collect_device_evidence
  if [[ ! -s "$RUN_DIR/ui-tree.json" || ! -s "$RUN_DIR/screenshot.png" || ! -s "$RUN_DIR/app-process.txt" ]]; then
    echo "设备测试通过，但证据文件不完整。" >&2
    return 1
  fi
}

case "$MODE" in
  quick)
    run_unit
    ;;
  ui)
    run_device_ui
    ;;
  all|feature)
    run_unit
    run_device_ui
    ;;
esac

STAGE="完成"
RESULT="passed"
