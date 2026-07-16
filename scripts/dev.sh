#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT/app"
DEVECO_APP="${DEVECO_APP:-/Applications/DevEco-Studio.app}"
DEVECO_SDK_HOME="${DEVECO_SDK_HOME:-$DEVECO_APP/Contents/sdk}"
NODE_HOME="${NODE_HOME:-$DEVECO_APP/Contents/tools/node}"
HVIGORW="$DEVECO_APP/Contents/tools/hvigor/bin/hvigorw"
HAP_PATH="$PROJECT_ROOT/entry/build/default/outputs/default/entry-default-unsigned.hap"

for required_path in "$PROJECT_ROOT" "$DEVECO_SDK_HOME" "$NODE_HOME" "$HVIGORW"; do
  if [[ ! -e "$required_path" ]]; then
    echo "缺少 HarmonyOS 开发环境路径：$required_path" >&2
    echo "请确认 DevEco Studio 已安装，或以 DEVECO_APP 指定它的实际位置。" >&2
    exit 2
  fi
done

cd "$PROJECT_ROOT"
DEVECO_SDK_HOME="$DEVECO_SDK_HOME" \
NODE_HOME="$NODE_HOME" \
"$HVIGORW" --mode module -p module=entry@default -p product=default assembleHap --no-daemon

if [[ ! -f "$HAP_PATH" ]]; then
  echo "构建完成但未找到 HAP 产物：$HAP_PATH" >&2
  exit 1
fi

echo
echo "DeepSea HAP 构建完成：$HAP_PATH"
exec "$ROOT/scripts/device.sh" "$HAP_PATH"
