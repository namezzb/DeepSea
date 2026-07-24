#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEVECO_APP="${DEVECO_APP:-/Applications/DevEco-Studio.app}"
EMULATOR="$DEVECO_APP/Contents/tools/emulator/Emulator"
HDC="$DEVECO_APP/Contents/sdk/default/openharmony/toolchains/hdc"
HAP_PATH="${1:-$($ROOT/scripts/find-hap.sh app)}"
EMULATOR_NAME="Pura 90"
HDC_TARGET="${DEEPSEA_HDC_TARGET:-127.0.0.1:5555}"
BUNDLE_NAME="${DEEPSEA_BUNDLE_NAME:-com.zzb.deepsea}"
MODULE_NAME="${DEEPSEA_MODULE_NAME:-entry}"
ABILITY_NAME="${DEEPSEA_ABILITY_NAME:-EntryAbility}"
WAIT_SECONDS="${DEEPSEA_DEVICE_WAIT_SECONDS:-90}"
APP_WAIT_SECONDS="${DEEPSEA_APP_WAIT_SECONDS:-15}"
EMULATOR_START_LOG="/tmp/deepsea-emulator-start.log"
EMULATOR_LAUNCH_LABEL="com.zzb.deepsea.emulator"
EMULATOR_LAUNCH_PLIST="$ROOT/scripts/launchd/com.zzb.deepsea.emulator.plist"
LAUNCHD_DOMAIN="gui/$(id -u)"
LAUNCHD_SERVICE="$LAUNCHD_DOMAIN/$EMULATOR_LAUNCH_LABEL"

for required_path in "$EMULATOR" "$HDC" "$HAP_PATH" "$EMULATOR_LAUNCH_PLIST"; do
  if [[ ! -e "$required_path" ]]; then
    echo "缺少部署所需路径：$required_path" >&2
    exit 2
  fi
done

target_connected() {
  "$HDC" list targets 2>/dev/null | tr -d '\r' | awk -v target="$HDC_TARGET" '$0 == target { found = 1 } END { exit !found }'
}

if ! target_connected; then
  echo "正在启动 HarmonyOS 模拟器：$EMULATOR_NAME"
  launchctl bootout "$LAUNCHD_SERVICE" >/dev/null 2>&1 || true
  launchctl bootstrap "$LAUNCHD_DOMAIN" "$EMULATOR_LAUNCH_PLIST"
  launchctl kickstart "$LAUNCHD_SERVICE"
  echo "模拟器启动日志：$EMULATOR_START_LOG"
fi

deadline=$((SECONDS + WAIT_SECONDS))
until target_connected; do
  if (( SECONDS >= deadline )); then
    echo "等待 HDC 目标超时：$HDC_TARGET" >&2
    echo "当前可见目标：" >&2
    "$HDC" list targets >&2 || true
    echo "模拟器启动日志：$EMULATOR_START_LOG" >&2
    exit 1
  fi
  sleep 2
done

echo "HDC 目标已连接：$HDC_TARGET"
"$HDC" -t "$HDC_TARGET" install -r "$HAP_PATH"

# 实体机在大 HAP 安装后可能让 HDC 服务短暂重连。安装已返回成功时，不应把
# 这段服务恢复期误报为 Ability 本身无法启动；但恢复仍受既有设备等待上限约束。
reconnect_deadline=$((SECONDS + WAIT_SECONDS))
until target_connected; do
  if (( SECONDS >= reconnect_deadline )); then
    echo "HAP 安装后 HDC 目标未在 ${WAIT_SECONDS} 秒内恢复：$HDC_TARGET" >&2
    exit 1
  fi
  sleep 1
done

DEVICE_LABEL="$("$HDC" -t "$HDC_TARGET" shell param get const.product.name 2>/dev/null | tr -d '\r\n' || true)"
DEVICE_LABEL="${DEVICE_LABEL:-$EMULATOR_NAME}"
start_deadline=$((SECONDS + WAIT_SECONDS + APP_WAIT_SECONDS))
start_output=""
until [[ "$start_output" == *"start ability successfully"* ]]; do
  if ! target_connected; then
    sleep 1
    continue
  fi
  start_output="$("$HDC" -t "$HDC_TARGET" shell "aa start -a $ABILITY_NAME -b $BUNDLE_NAME -m $MODULE_NAME" 2>&1 | tr -d '\r' || true)"
  if (( SECONDS >= start_deadline )); then
    echo "Ability 在 HDC 恢复与启动总计 ${WAIT_SECONDS}+${APP_WAIT_SECONDS} 秒内未进入可启动状态：" >&2
    echo "$start_output" >&2
    exit 1
  fi
  sleep 1
done
echo "$start_output"

app_deadline=$((SECONDS + WAIT_SECONDS + APP_WAIT_SECONDS))
process_id=""
while (( SECONDS < app_deadline )); do
  if ! target_connected; then
    sleep 1
    continue
  fi
  candidate="$("$HDC" -t "$HDC_TARGET" shell "pidof $BUNDLE_NAME" 2>/dev/null | tr -d '\r\n' || true)"
  if [[ "$candidate" =~ ^[0-9]+([[:space:]][0-9]+)*$ ]]; then
    process_id="$candidate"
    break
  fi
  sleep 1
done

if [[ -z "$process_id" ]]; then
  echo "应用启动命令已返回，但在 HDC 恢复与进程检查总计 ${WAIT_SECONDS}+${APP_WAIT_SECONDS} 秒内未找到进程：$BUNDLE_NAME" >&2
  exit 1
fi

echo "DeepSea 已在 ${DEVICE_LABEL} 启动：${BUNDLE_NAME}（PID: ${process_id}）"
