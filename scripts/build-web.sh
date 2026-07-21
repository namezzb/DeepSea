#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WEB_ROOT="$ROOT/app/web/arkweb-g1"
NPM="${DEEPSEA_NPM:-$(command -v npm || true)}"

if [[ -z "$NPM" || ! -x "$NPM" ]]; then
  echo "缺少可执行的 npm；可通过 DEEPSEA_NPM 指定 Node 20+ 对应的 npm。" >&2
  exit 2
fi
if [[ ! -x "$WEB_ROOT/node_modules/.bin/vite" ]]; then
  echo "ArkWeb 依赖尚未安装：请先在 $WEB_ROOT 执行 npm ci。" >&2
  exit 2
fi

echo "[ArkWeb 离线包构建]"
(cd "$WEB_ROOT" && "$NPM" run build)
