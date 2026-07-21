#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEVECO_APP="${DEVECO_APP:-/Applications/DevEco-Studio.app}"
HDC="$DEVECO_APP/Contents/sdk/default/openharmony/toolchains/hdc"
HDC_TARGET="${DEEPSEA_HDC_TARGET:-}"
BUNDLE_NAME="${DEEPSEA_BUNDLE_NAME:-com.zzb.deepsea}"
MODULE_NAME="${DEEPSEA_MODULE_NAME:-entry}"
ABILITY_NAME="${DEEPSEA_ABILITY_NAME:-EntryAbility}"
FEATURE_ID="${1:-F-003}"
DURATION_SECONDS="${DEEPSEA_REVIEW_DURATION_SECONDS:-13}"
READY_WAIT_SECONDS="${DEEPSEA_REVIEW_READY_WAIT_SECONDS:-20}"
ARTIFACT_ROOT="${DEEPSEA_REVIEW_ARTIFACT_ROOT:-$ROOT/artifacts/device-reviews}"
EXPECTED_DEVICE_NAME="HUAWEI Mate 60 Pro"
READY_TEXT="10 种生物均已产生可测三维运动"

if [[ "$FEATURE_ID" != "F-003" ]]; then
  echo "当前只支持 F-003 真机连续画面评审：$FEATURE_ID" >&2
  exit 2
fi

if [[ -z "$HDC_TARGET" ]]; then
  echo "真机评审必须显式设置 DEEPSEA_HDC_TARGET；不会使用默认模拟器。" >&2
  exit 2
fi

case "$HDC_TARGET" in
  127.0.0.1:*|localhost:*|emulator-*|*Pura*)
    echo "真机评审拒绝模拟器目标：$HDC_TARGET" >&2
    exit 2
    ;;
esac

if [[ ! "$DURATION_SECONDS" =~ ^[0-9]+$ ]] || \
   (( DURATION_SECONDS < 10 || DURATION_SECONDS > 15 )); then
  echo "DEEPSEA_REVIEW_DURATION_SECONDS 必须是 10–15 的整数。" >&2
  exit 2
fi

if [[ ! "$READY_WAIT_SECONDS" =~ ^[0-9]+$ ]] || (( READY_WAIT_SECONDS < 1 )); then
  echo "DEEPSEA_REVIEW_READY_WAIT_SECONDS 必须是正整数。" >&2
  exit 2
fi

for required_path in "$HDC" /usr/bin/file /usr/bin/mdimport /usr/bin/mdls; do
  if [[ ! -x "$required_path" ]]; then
    echo "缺少真机评审工具：$required_path" >&2
    exit 2
  fi
done

target_connected() {
  "$HDC" list targets 2>/dev/null | tr -d '\r' | \
    awk -v target="$HDC_TARGET" '$0 == target { found = 1 } END { exit !found }'
}

if ! target_connected; then
  echo "指定真机当前不可见：$HDC_TARGET" >&2
  echo "当前 HDC 目标：" >&2
  "$HDC" list targets >&2 || true
  exit 1
fi

DEVICE_NAME="$("$HDC" -t "$HDC_TARGET" shell param get const.product.name 2>/dev/null | \
  tr -d '\r\n' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
if [[ "$DEVICE_NAME" != "$EXPECTED_DEVICE_NAME" ]]; then
  echo "F-003 评审要求 ${EXPECTED_DEVICE_NAME}，当前目标识别为：${DEVICE_NAME:-未知设备}" >&2
  exit 2
fi

RUN_ID="$(date '+%Y%m%d-%H%M%S')-f003"
RUN_DIR="$ARTIFACT_ROOT/$RUN_ID"
RECORDING_NAME="deepsea-f003-review-${RUN_ID}.mp4"
REMOTE_LAYOUT="/data/local/tmp/deepsea-${RUN_ID}-ready.json"
REMOTE_VIDEO="/data/local/tmp/$RECORDING_NAME"
LOCAL_VIDEO="$RUN_DIR/review.mp4"
mkdir -p "$RUN_DIR"

RECORDING_STARTED=false
cleanup() {
  local exit_code="$?"
  trap - EXIT INT TERM
  if [[ "$RECORDING_STARTED" == true ]]; then
    "$HDC" -t "$HDC_TARGET" shell \
      'aa start -b com.huawei.hmos.screenrecorder -a com.huawei.hmos.screenrecorder.ServiceExtAbility' \
      >/dev/null 2>&1 || true
  fi
  "$HDC" -t "$HDC_TARGET" shell "rm -f '$REMOTE_LAYOUT' '$REMOTE_VIDEO'" \
    >/dev/null 2>&1 || true
  exit "$exit_code"
}
trap cleanup EXIT INT TERM

printf 'feature=%s\nhdc_target=%s\ndevice=%s\nduration_seconds=%s\n' \
  "$FEATURE_ID" "$HDC_TARGET" "$DEVICE_NAME" "$DURATION_SECONDS" \
  > "$RUN_DIR/environment.txt"
git -C "$ROOT" -c core.quotepath=false status --short > "$RUN_DIR/git-status.txt"

echo "正在目标真机启动 DeepSea：${DEVICE_NAME}（${HDC_TARGET}）"
"$HDC" -t "$HDC_TARGET" shell "aa force-stop '$BUNDLE_NAME'" \
  > "$RUN_DIR/app-start.log" 2>&1 || true
"$HDC" -t "$HDC_TARGET" shell \
  "aa start -a '$ABILITY_NAME' -b '$BUNDLE_NAME' -m '$MODULE_NAME'" \
  >> "$RUN_DIR/app-start.log" 2>&1

deadline=$((SECONDS + READY_WAIT_SECONDS))
ready=false
while (( SECONDS < deadline )); do
  "$HDC" -t "$HDC_TARGET" shell \
    "uitest dumpLayout -p '$REMOTE_LAYOUT' -b '$BUNDLE_NAME'" \
    > "$RUN_DIR/ready-command.log" 2>&1 || true
  "$HDC" -t "$HDC_TARGET" file recv "$REMOTE_LAYOUT" "$RUN_DIR/ready.json" \
    >> "$RUN_DIR/ready-command.log" 2>&1 || true
  if [[ -s "$RUN_DIR/ready.json" ]] && grep -Fq -- "$READY_TEXT" "$RUN_DIR/ready.json"; then
    ready=true
    break
  fi
  sleep 1
done

if [[ "$ready" != true ]]; then
  echo "页面在 ${READY_WAIT_SECONDS} 秒内没有达到 F-003 运动就绪语义；不录制无效画面。" >&2
  exit 1
fi

echo "正在录制 ${DURATION_SECONDS} 秒真机竖屏连续画面……"
"$HDC" -t "$HDC_TARGET" shell \
  "aa start -b com.huawei.hmos.screenrecorder -a com.huawei.hmos.screenrecorder.ServiceExtAbility --ps 'CustomizedFileName' '$RECORDING_NAME'" \
  > "$RUN_DIR/record-start.log" 2>&1
RECORDING_STARTED=true
sleep "$DURATION_SECONDS"
"$HDC" -t "$HDC_TARGET" shell \
  'aa start -b com.huawei.hmos.screenrecorder -a com.huawei.hmos.screenrecorder.ServiceExtAbility' \
  > "$RUN_DIR/record-stop.log" 2>&1
RECORDING_STARTED=false

media_uri=""
for _ in 1 2 3 4 5 6 7 8; do
  "$HDC" -t "$HDC_TARGET" shell "mediatool query '$RECORDING_NAME' -u" \
    > "$RUN_DIR/query.log" 2>&1 || true
  media_uri="$(sed -n 's/^[[:space:]]*"\(file:\/\/media\/[^\"]*\)"[[:space:]]*$/\1/p' "$RUN_DIR/query.log" | head -1)"
  [[ -n "$media_uri" ]] && break
  sleep 1
done

if [[ -z "$media_uri" ]]; then
  echo "系统录屏已停止，但媒体库没有返回 ${RECORDING_NAME}。" >&2
  exit 1
fi

"$HDC" -t "$HDC_TARGET" shell "mediatool recv '$media_uri' '$REMOTE_VIDEO'" \
  > "$RUN_DIR/export.log" 2>&1
"$HDC" -t "$HDC_TARGET" file recv "$REMOTE_VIDEO" "$LOCAL_VIDEO" \
  > "$RUN_DIR/receive.log" 2>&1

if [[ ! -s "$LOCAL_VIDEO" ]]; then
  echo "真机录屏未成功导出：$LOCAL_VIDEO" >&2
  exit 1
fi

/usr/bin/mdimport "$LOCAL_VIDEO" >/dev/null 2>&1 || true
duration=""
width=""
height=""
metadata_source="spotlight-index"
for _ in 1 2 3 4 5 6; do
  duration="$(/usr/bin/mdls -raw -name kMDItemDurationSeconds "$LOCAL_VIDEO" 2>/dev/null || true)"
  width="$(/usr/bin/mdls -raw -name kMDItemPixelWidth "$LOCAL_VIDEO" 2>/dev/null || true)"
  height="$(/usr/bin/mdls -raw -name kMDItemPixelHeight "$LOCAL_VIDEO" 2>/dev/null || true)"
  if [[ "$duration" =~ ^[0-9]+([.][0-9]+)?$ ]] && \
     [[ "$width" =~ ^[0-9]+$ ]] && [[ "$height" =~ ^[0-9]+$ ]]; then
    break
  fi
  /usr/bin/mdimport "$LOCAL_VIDEO" >/dev/null 2>&1 || true
  sleep 1
done

# A freshly received MP4 can be valid before Spotlight has committed its
# attributes to the index. Test-import asks the same system importer to inspect
# this exact file synchronously, avoiding a false failure on indexing latency.
if [[ ! "$duration" =~ ^[0-9]+([.][0-9]+)?$ ]] || \
   [[ ! "$width" =~ ^[0-9]+$ ]] || [[ ! "$height" =~ ^[0-9]+$ ]]; then
  imported_metadata="$(/usr/bin/mdimport -t -d2 "$LOCAL_VIDEO" 2>/dev/null || true)"
  duration="$(printf '%s\n' "$imported_metadata" | awk -F ' = ' \
    '/kMDItemDurationSeconds/ { gsub(/[";]/, "", $2); print $2; exit }')"
  width="$(printf '%s\n' "$imported_metadata" | awk -F ' = ' \
    '/kMDItemPixelWidth/ { gsub(/[";]/, "", $2); print $2; exit }')"
  height="$(printf '%s\n' "$imported_metadata" | awk -F ' = ' \
    '/kMDItemPixelHeight/ { gsub(/[";]/, "", $2); print $2; exit }')"
  metadata_source="spotlight-test-import"
fi

bytes="$(stat -f '%z' "$LOCAL_VIDEO")"
file_type="$(/usr/bin/file -b "$LOCAL_VIDEO")"
printf 'duration_seconds=%s\nwidth=%s\nheight=%s\nbytes=%s\nfile_type=%s\nmedia_uri=%s\nmetadata_source=%s\n' \
  "$duration" "$width" "$height" "$bytes" "$file_type" "$media_uri" "$metadata_source" \
  > "$RUN_DIR/metadata.txt"

if [[ ! "$duration" =~ ^[0-9]+([.][0-9]+)?$ ]] || \
   ! awk -v value="$duration" 'BEGIN { exit !(value >= 9 && value <= 18) }'; then
  echo "录屏时长异常：$duration 秒" >&2
  exit 1
fi
if (( width < 720 || height < 1280 || bytes < 1000000 )); then
  echo "录屏分辨率或文件大小不足：${width}×${height}，${bytes} bytes" >&2
  exit 1
fi
if [[ "$file_type" != *"ISO Media"* && "$file_type" != *"MP4"* ]]; then
  echo "录屏文件类型不是 MP4：$file_type" >&2
  exit 1
fi

echo "真机评审视频已归档：$LOCAL_VIDEO"
echo "媒体库原片保留在 Mate 60 Pro；脚本只清理 /data/local/tmp 中转文件。"
