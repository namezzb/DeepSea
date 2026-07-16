#!/usr/bin/env bash

set -euo pipefail

LANE="all"
CONTEXT=18
LIMIT=180
while [[ "$#" -gt 0 ]]; do
  case "$1" in
    --lane) LANE="${2:-}"; shift 2 ;;
    --context) CONTEXT="${2:-}"; shift 2 ;;
    --limit) LIMIT="${2:-}"; shift 2 ;;
    -h|--help)
      echo "用法：search-sdk.sh [--lane all|openharmony|openharmony-kits|hms|graphics3d] [--context N] [--limit N] <符号>"
      exit 0
      ;;
    --) shift; break ;;
    -*) echo "未知参数：$1" >&2; exit 2 ;;
    *) break ;;
  esac
done

if [[ "$#" -lt 1 || -z "$1" ]]; then
  echo "缺少 API、Kit 或 ArkTS 符号；使用 --help 查看用法。" >&2
  exit 2
fi

QUERY="$1"
DEVECO_APP="${DEVECO_APP:-/Applications/DevEco-Studio.app}"
SDK="$DEVECO_APP/Contents/sdk/default"
case "$LANE" in
  all) ROOTS=("$SDK/openharmony/ets/api" "$SDK/openharmony/ets/kits" "$SDK/hms/ets/api" "$SDK/hms/ets/kits") ;;
  openharmony) ROOTS=("$SDK/openharmony/ets/api" "$SDK/openharmony/ets/kits") ;;
  openharmony-kits) ROOTS=("$SDK/openharmony/ets/kits") ;;
  hms) ROOTS=("$SDK/hms/ets/api" "$SDK/hms/ets/kits") ;;
  graphics3d) ROOTS=("$SDK/openharmony/ets/api/graphics3d" "$SDK/openharmony/ets/kits/@kit.ArkGraphics3D.d.ts") ;;
  *) echo "未知检索 lane：$LANE" >&2; exit 2 ;;
esac

if [[ ! "$LIMIT" =~ ^[1-9][0-9]*$ || ! "$CONTEXT" =~ ^[0-9]+$ ]]; then
  echo "--limit 必须为正整数，--context 必须为非负整数。" >&2
  exit 2
fi

for root in "${ROOTS[@]}"; do
  if [[ ! -e "$root" ]]; then
    echo "缺少 SDK 声明路径：$root" >&2
    exit 2
  fi
done

echo "query=$QUERY"
echo "lane=$LANE"
echo "sdk=$SDK"
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
if ! rg -n -i -F -C "$CONTEXT" \
  --glob '*.d.ts' \
  --glob '*.d.ets' \
  --glob '*.json' \
  -- "$QUERY" "${ROOTS[@]}" > "$tmp"; then
  echo "未在 $LANE lane 找到声明：$QUERY" >&2
  exit 1
fi
sed -n "1,${LIMIT}p" "$tmp"
