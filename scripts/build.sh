#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT/app"
DEVECO_APP="${DEVECO_APP:-/Applications/DevEco-Studio.app}"
DEVECO_SDK_HOME="${DEVECO_SDK_HOME:-$DEVECO_APP/Contents/sdk}"
NODE_HOME="${NODE_HOME:-$DEVECO_APP/Contents/tools/node}"
HVIGORW="$DEVECO_APP/Contents/tools/hvigor/bin/hvigorw"

for required_path in "$PROJECT_ROOT" "$DEVECO_SDK_HOME" "$NODE_HOME" "$HVIGORW"; do
  if [[ ! -e "$required_path" ]]; then
    echo "缺少 HarmonyOS 构建路径：$required_path" >&2
    exit 2
  fi
done

"$ROOT/scripts/build-web.sh"

cd "$PROJECT_ROOT"
DEVECO_SDK_HOME="$DEVECO_SDK_HOME" NODE_HOME="$NODE_HOME" \
  "$HVIGORW" --mode module -p module=entry@default -p product=default assembleHap --no-daemon

HAP_PATH="$($ROOT/scripts/find-hap.sh app)"
echo "DeepSea HAP 构建完成：$HAP_PATH"
