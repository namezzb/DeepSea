#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KIND="${1:-app}"
OUTPUT_ROOT="${DEEPSEA_HAP_OUTPUT_ROOT:-$ROOT/app/entry/build/default/outputs}"
HDC_TARGET="${DEEPSEA_HDC_TARGET:-127.0.0.1:5555}"

source "$ROOT/scripts/hap-selection.sh"

case "$KIND" in
  app) OUTPUT="$OUTPUT_ROOT/default" ;;
  test) OUTPUT="$OUTPUT_ROOT/ohosTest" ;;
  *) echo "用法：find-hap.sh [app|test]" >&2; exit 2 ;;
esac

TARGET_KIND="$(resolve_hap_selection_kind "$HDC_TARGET")"
select_hap_for_target "$OUTPUT" "$TARGET_KIND"
