#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KIND="${1:-app}"

case "$KIND" in
  app) OUTPUT="$ROOT/app/entry/build/default/outputs/default" ;;
  test) OUTPUT="$ROOT/app/entry/build/default/outputs/ohosTest" ;;
  *) echo "用法：find-hap.sh [app|test]" >&2; exit 2 ;;
esac

signed="$(find "$OUTPUT" -maxdepth 1 -type f -name '*-signed.hap' -print -quit 2>/dev/null || true)"
if [[ -n "$signed" ]]; then
  echo "$signed"
  exit 0
fi

unsigned="$(find "$OUTPUT" -maxdepth 1 -type f -name '*-unsigned.hap' -print -quit 2>/dev/null || true)"
if [[ -n "$unsigned" ]]; then
  echo "$unsigned"
  exit 0
fi

echo "未找到 ${KIND} HAP 产物：$OUTPUT" >&2
exit 1
