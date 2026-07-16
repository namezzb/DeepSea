#!/usr/bin/env bash

set -euo pipefail

ROOT="${1:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
DEVECO_APP="${DEVECO_APP:-/Applications/DevEco-Studio.app}"
SDK_PACKAGE="$DEVECO_APP/Contents/sdk/default/openharmony/ets/oh-uni-package.json"
HDC="$DEVECO_APP/Contents/sdk/default/openharmony/toolchains/hdc"

echo "project_root=$ROOT"
profiles=()
while IFS= read -r profile; do profiles+=("$profile"); done < <(
  find "$ROOT" -maxdepth 4 -type f -name build-profile.json5 \
    -not -path '*/build/*' -not -path '*/node_modules/*' | sort
)
if (( ${#profiles[@]} > 0 )); then
  for profile in "${profiles[@]}"; do
    echo "build_profile=$profile"
    rg -N '"(targetSdkVersion|compatibleSdkVersion|runtimeOS)"' "$profile" | sed 's/^[[:space:]]*//' || true
  done
else
  echo "build_profile=not-found"
fi

if [[ -f "$SDK_PACKAGE" ]]; then
  version="$(rg -o '"version"[[:space:]]*:[[:space:]]*"[^"]+"' "$SDK_PACKAGE" | head -1 || true)"
  echo "installed_ets_sdk=${version:-unknown}"
else
  echo "installed_ets_sdk=not-found"
fi

if [[ -x "$HDC" ]]; then
  hdc_version="$($HDC version 2>&1 | tr -d '\r' | head -1 || true)"
  echo "hdc_version=${hdc_version:-unknown}"
else
  echo "hdc_version=not-found"
fi
