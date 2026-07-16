#!/usr/bin/env bash

set -euo pipefail

REPO="${1:-}"
if [[ -z "$REPO" ]] || ! git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "用法：repo-facts.sh <已克隆的仓库目录>" >&2
  exit 2
fi

origin="$(git -C "$REPO" remote get-url origin 2>/dev/null || true)"
origin="$(printf '%s' "$origin" | sed -E 's#(https?://)[^/@]+@#\1<redacted>@#')"
echo "origin=${origin:-unknown}"
echo "branch=$(git -C "$REPO" branch --show-current 2>/dev/null || true)"
echo "commit=$(git -C "$REPO" rev-parse HEAD)"
echo "checked_at=$(date '+%Y-%m-%d')"

license="$(find "$REPO" -maxdepth 2 -type f \( -iname 'LICENSE*' -o -iname 'COPYING*' \) -print -quit)"
echo "license=${license:-not-found}"
printf 'arkts_files=%s\n' "$(find "$REPO" -type f \( -name '*.ets' -o -name '*.d.ets' \) -not -path '*/build/*' -not -path '*/node_modules/*' | wc -l | tr -d ' ')"
printf 'test_files=%s\n' "$(find "$REPO" -type f \( -path '*/test/*' -o -path '*/ohosTest/*' \) -not -path '*/build/*' | wc -l | tr -d ' ')"

while IFS= read -r profile; do
  echo "build_profile=$profile"
  rg -N '"(targetSdkVersion|compatibleSdkVersion|runtimeOS)"' "$profile" | sed 's/^[[:space:]]*//' || true
done < <(find "$REPO" -maxdepth 4 -type f -name build-profile.json5 -not -path '*/build/*' | sort)
