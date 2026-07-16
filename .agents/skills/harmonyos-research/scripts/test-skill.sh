#!/usr/bin/env bash

set -euo pipefail

SKILL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$(git -C "$SKILL_ROOT" rev-parse --show-toplevel)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

for script in "$SKILL_ROOT"/scripts/*.sh; do bash -n "$script"; done

line_count="$(wc -l < "$SKILL_ROOT/SKILL.md" | tr -d ' ')"
if (( line_count > 100 )); then
  echo "SKILL.md 超过 100 行：$line_count" >&2
  exit 1
fi

"$SKILL_ROOT/scripts/project-context.sh" "$PROJECT_ROOT" > "$TMP/context.txt"
for expected in 'targetSdkVersion.*6.1.1\(24\)' 'compatibleSdkVersion.*6.1.0\(23\)' 'runtimeOS.*HarmonyOS'; do
  rg -q "$expected" "$TMP/context.txt" || { echo "项目上下文缺少：$expected" >&2; exit 1; }
done

"$SKILL_ROOT/scripts/search-sdk.sh" --lane graphics3d --context 6 --limit 80 'static load' > "$TMP/sdk.txt"
for expected in 'static load\(uri' '@since 12' 'SystemCapability.ArkUi.Graphics3D'; do
  rg -q "$expected" "$TMP/sdk.txt" || { echo "SDK 检索缺少：$expected" >&2; exit 1; }
done

"$SKILL_ROOT/scripts/repo-facts.sh" "$PROJECT_ROOT" > "$TMP/repo.txt"
rg -q '^commit=[0-9a-f]+' "$TMP/repo.txt"
rg -q 'runtimeOS.*HarmonyOS' "$TMP/repo.txt"

echo "HarmonyOS research skill 自测通过。"
