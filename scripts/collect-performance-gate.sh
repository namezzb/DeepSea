#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUN_DIR="${1:-}"
MANIFEST="$ROOT/tests/manifest.json"
FEATURE_ID="F-004"
DEVECO_APP="${DEVECO_APP:-/Applications/DevEco-Studio.app}"
HDC="$DEVECO_APP/Contents/sdk/default/openharmony/toolchains/hdc"
HDC_TARGET="${DEEPSEA_HDC_TARGET:-}"
BUNDLE_NAME="${DEEPSEA_BUNDLE_NAME:-com.zzb.deepsea}"
MODULE_NAME="${DEEPSEA_MODULE_NAME:-entry}"
ABILITY_NAME="${DEEPSEA_ABILITY_NAME:-EntryAbility}"

if [[ -z "$RUN_DIR" || ! -d "$RUN_DIR" ]]; then
  echo "用法：collect-performance-gate.sh <已有测试证据目录>" >&2
  exit 2
fi
if [[ -z "$HDC_TARGET" ]]; then
  echo "F-004 必须显式设置 DEEPSEA_HDC_TARGET。" >&2
  exit 2
fi
if [[ ! -x "$HDC" ]]; then
  echo "缺少 HDC：$HDC" >&2
  exit 2
fi

read -r configured_duration sample_interval < <(
  node -e 'const g=require(process.argv[1]).features["F-004"].runtime.performanceGate; console.log(g.durationSeconds,g.sampleIntervalSeconds)' "$MANIFEST"
)
duration_seconds="$configured_duration"
mode="full"
if [[ "${DEEPSEA_G2_SMOKE:-0}" == "1" ]]; then
  duration_seconds="${DEEPSEA_G2_DURATION_SECONDS:-45}"
  mode="smoke"
fi

G2_DIR="$RUN_DIR/g2"
SAMPLE_DIR="$G2_DIR/samples"
mkdir -p "$SAMPLE_DIR"
: > "$G2_DIR/sample-index.tsv"
: > "$G2_DIR/interactions.tsv"
: > "$G2_DIR/live-telemetry.log"

device_model="$($HDC -t "$HDC_TARGET" shell "param get const.product.model" 2>/dev/null | tr -d '\r\n ' || true)"
device_version="$($HDC -t "$HDC_TARGET" shell "param get const.product.software.version" 2>/dev/null | tr -d '\r' || true)"
if [[ "$device_model" != ALN-AL00 && "$device_model" != ALN-AL80 ]]; then
  echo "F-004 只接受目标 Mate 60 Pro，当前设备：${device_model:-unknown}" >&2
  exit 2
fi

started_epoch="$(date +%s)"
started_iso="$(date '+%Y-%m-%dT%H:%M:%S%z')"
cat > "$G2_DIR/metadata.env" <<EOF
mode=$mode
feature_id=$FEATURE_ID
hdc_target=$HDC_TARGET
device_model=$device_model
device_version=$device_version
configured_duration_seconds=$configured_duration
duration_seconds=$duration_seconds
sample_interval_seconds=$sample_interval
started_epoch=$started_epoch
started_at=$started_iso
EOF

remote_ui="/data/local/tmp/deepsea-g2-layout.json"

capture_layout() {
  local destination="$1"
  "$HDC" -t "$HDC_TARGET" shell "uitest dumpLayout -p $remote_ui -b $BUNDLE_NAME" >/dev/null 2>&1
  "$HDC" -t "$HDC_TARGET" file recv "$remote_ui" "$destination" >/dev/null 2>&1
  "$HDC" -t "$HDC_TARGET" shell "rm -f $remote_ui" >/dev/null 2>&1 || true
}

wait_for_ready() {
  local destination="$1"
  local deadline=$((SECONDS + 30))
  while (( SECONDS < deadline )); do
    if capture_layout "$destination" && grep -Fq '10 种生物均已产生可测三维运动' "$destination"; then
      return 0
    fi
    sleep 1
  done
  return 1
}

hotspot_center() {
  local layout="$1"
  node -e '
    const fs=require("fs");
    const root=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));
    let found=null;
    const walk=(node)=>{
      const a=node?.attributes ?? {};
      if (!found && (a.originalText === "触碰鱼群 · 验证点选" || a.text === "触碰鱼群 · 验证点选")) found=a.bounds;
      for (const child of node?.children ?? []) walk(child);
    };
    walk(root);
    const match=found?.match(/^\[(\d+),(\d+)\]\[(\d+),(\d+)\]$/);
    if (!match) process.exit(1);
    console.log(Math.round((Number(match[1])+Number(match[3]))/2),Math.round((Number(match[2])+Number(match[4]))/2));
  ' "$layout"
}

sample_device() {
  local index="$1"
  local elapsed="$2"
  local directory="$SAMPLE_DIR/$(printf '%04d' "$index")"
  local main_pid render_pid
  mkdir -p "$directory"
  main_pid="$($HDC -t "$HDC_TARGET" shell "pidof $BUNDLE_NAME" 2>/dev/null | tr -d '\r\n' | awk '{print $1}' || true)"
  render_pid="$($HDC -t "$HDC_TARGET" shell "pidof $BUNDLE_NAME:render" 2>/dev/null | tr -d '\r\n' | awk '{print $1}' || true)"
  printf '%s\t%s\t%s\t%s\t%s\n' "$index" "$elapsed" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${main_pid:-missing}" "${render_pid:-missing}" >> "$G2_DIR/sample-index.tsv"
  if [[ "$main_pid" =~ ^[0-9]+$ ]]; then
    "$HDC" -t "$HDC_TARGET" shell "hidumper --mem $main_pid --prune" > "$directory/main-memory.txt" 2>&1 || true
  fi
  if [[ "$render_pid" =~ ^[0-9]+$ ]]; then
    "$HDC" -t "$HDC_TARGET" shell "hidumper --mem $render_pid --prune" > "$directory/render-memory.txt" 2>&1 || true
  fi
  "$HDC" -t "$HDC_TARGET" shell "hidumper -s ThermalService -a '-t'" > "$directory/thermal.txt" 2>&1 || true
  "$HDC" -t "$HDC_TARGET" shell "hidumper -s BatteryService -a '-i'" > "$directory/battery.txt" 2>&1 || true
  "$HDC" -t "$HDC_TARGET" shell "hidumper --cpufreq" > "$directory/cpufreq.txt" 2>&1 || true
  "$HDC" -t "$HDC_TARGET" shell "hilog -x" 2>/dev/null | \
    grep -E 'DEEPSEA_G2_(FRAME_SAMPLE|QUALITY_TIER|LIFECYCLE)|requestId.*selection-' \
    >> "$G2_DIR/live-telemetry.log" || true
}

perform_selection() {
  local elapsed="$1"
  local layout="$G2_DIR/interaction-${elapsed}.json"
  local coordinates
  if capture_layout "$layout" && coordinates="$(hotspot_center "$layout")"; then
    "$HDC" -t "$HDC_TARGET" shell "uitest uiInput click $coordinates" > "$G2_DIR/interaction-${elapsed}.log" 2>&1 || {
      printf '%s\tselection\tfailed\t%s\n' "$elapsed" "$coordinates" >> "$G2_DIR/interactions.tsv"
      return 1
    }
    printf '%s\tselection\tpassed\t%s\n' "$elapsed" "$coordinates" >> "$G2_DIR/interactions.tsv"
    return 0
  fi
  printf '%s\tselection\tfailed\thotspot-not-found\n' "$elapsed" >> "$G2_DIR/interactions.tsv"
  return 1
}

perform_foreground_recovery() {
  local elapsed="$1"
  local layout="$G2_DIR/recovery-${elapsed}.json"
  "$HDC" -t "$HDC_TARGET" shell "uitest uiInput keyEvent Home" > "$G2_DIR/recovery-${elapsed}.log" 2>&1 || true
  sleep 2
  "$HDC" -t "$HDC_TARGET" shell "aa start -a $ABILITY_NAME -b $BUNDLE_NAME -m $MODULE_NAME" >> "$G2_DIR/recovery-${elapsed}.log" 2>&1 || true
  if wait_for_ready "$layout"; then
    printf '%s\tforeground-recovery\tpassed\tready\n' "$elapsed" >> "$G2_DIR/interactions.tsv"
    return 0
  fi
  printf '%s\tforeground-recovery\tfailed\tnot-ready\n' "$elapsed" >> "$G2_DIR/interactions.tsv"
  return 1
}

"$HDC" -t "$HDC_TARGET" shell "aa force-stop $BUNDLE_NAME" > "$G2_DIR/app-start.log" 2>&1 || true
"$HDC" -t "$HDC_TARGET" shell "hilog -r" >/dev/null 2>&1 || true
"$HDC" -t "$HDC_TARGET" shell "aa start -a $ABILITY_NAME -b $BUNDLE_NAME -m $MODULE_NAME" >> "$G2_DIR/app-start.log" 2>&1
if ! wait_for_ready "$G2_DIR/ui-ready.json"; then
  echo "F-004 场景未在 30 秒内进入 G1 代表性载荷。" >&2
  exit 1
fi

loop_started_epoch="$(date +%s)"
next_sample=0
next_selection=30
next_recovery=200
sample_index=0
recovery_count=0

while true; do
  now_epoch="$(date +%s)"
  elapsed=$((now_epoch - loop_started_epoch))
  if (( elapsed >= duration_seconds )); then
    break
  fi
  if (( elapsed >= next_sample )); then
    sample_device "$sample_index" "$elapsed"
    sample_index=$((sample_index + 1))
    next_sample=$((next_sample + sample_interval))
  fi
  if (( elapsed >= next_selection )); then
    perform_selection "$elapsed" || true
    next_selection=$((next_selection + 60))
  fi
  if [[ "$mode" == "full" && "$recovery_count" -lt 2 && "$elapsed" -ge "$next_recovery" ]]; then
    perform_foreground_recovery "$elapsed" || true
    recovery_count=$((recovery_count + 1))
    next_recovery=$((next_recovery + 200))
  fi
  sleep 1
done

completed_epoch="$(date +%s)"
completed_elapsed=$((completed_epoch - loop_started_epoch))
sample_device "$sample_index" "$completed_elapsed"
capture_layout "$G2_DIR/ui-final.json" || true
"$HDC" -t "$HDC_TARGET" shell "pidof $BUNDLE_NAME; pidof $BUNDLE_NAME:render" > "$G2_DIR/process-final.txt" 2>&1 || true
"$HDC" -t "$HDC_TARGET" shell "hilog -x" 2>/dev/null | \
  grep -E 'com\.zzb\.deepsea|DeepSea|DEEPSEA_|APP_CRASH|cppcrash|fatal signal|SIGSEGV' \
  > "$G2_DIR/hilog.log" || true
remote_screen="/data/local/tmp/deepsea-g2-final.jpeg"
"$HDC" -t "$HDC_TARGET" shell "snapshot_display -f $remote_screen" > "$G2_DIR/screenshot.log" 2>&1 || true
"$HDC" -t "$HDC_TARGET" file recv "$remote_screen" "$G2_DIR/screenshot.jpeg" >> "$G2_DIR/screenshot.log" 2>&1 || true
"$HDC" -t "$HDC_TARGET" shell "rm -f $remote_screen" >/dev/null 2>&1 || true
cat >> "$G2_DIR/metadata.env" <<EOF
loop_started_epoch=$loop_started_epoch
completed_epoch=$completed_epoch
completed_elapsed_seconds=$completed_elapsed
completed_at=$(date '+%Y-%m-%dT%H:%M:%S%z')
sample_count=$((sample_index + 1))
EOF

echo "F-004 受控真机采集完成：${completed_elapsed}s，证据：$G2_DIR"
