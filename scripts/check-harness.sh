#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REQUIRED_FILES=(
  "AGENTS.md"
  "features.json"
  "features.schema.json"
  "progress.md"
  "memory.md"
  "run.sh"
  "scripts/README.md"
  "scripts/AGENTS.md"
  "scripts/build.sh"
  "scripts/dev.sh"
  "scripts/device.sh"
  "scripts/find-hap.sh"
  "scripts/test.sh"
  "scripts/check-test-manifest.mjs"
  "scripts/check-exploration-boundaries.mjs"
  "scripts/verify-content-registry.mjs"
  "scripts/test-content-registry.mjs"
  "scripts/verify-runtime-evidence.mjs"
  "scripts/collect-performance-gate.sh"
  "scripts/verify-performance-evidence.mjs"
  "scripts/test-performance-gate.sh"
  "scripts/test-test-harness.sh"
  "scripts/record-device-review.sh"
  "scripts/test-device-review.sh"
  "scripts/launchd/com.zzb.deepsea.emulator.plist"
  "scripts/harness-status.mjs"
  "scripts/test-harness-status.sh"
  "scripts/check-codex-hooks.mjs"
  ".codex/hooks.json"
  ".codex/hooks/deepsea-precompact.sh"
  ".codex/hooks/deepsea-recover.sh"
  "docs/开发运行手册.md"
  "docs/测试闭环.md"
  "tests/AGENTS.md"
  "tests/manifest.json"
  "content/registry/schema.json"
  "content/registry/shallows-content-registry.json"
  "content/registry/README.md"
)

for relative_path in "${REQUIRED_FILES[@]}"; do
  if [[ ! -f "$ROOT/$relative_path" ]]; then
    echo "Harness 校验失败：缺少 $relative_path" >&2
    exit 1
  fi
done

node "$ROOT/scripts/harness-status.mjs" --check-only
"$ROOT/scripts/test-harness-status.sh"
node "$ROOT/scripts/check-codex-hooks.mjs"
node "$ROOT/scripts/check-test-manifest.mjs"
node "$ROOT/scripts/check-exploration-boundaries.mjs"
node "$ROOT/scripts/test-content-registry.mjs"
"$ROOT/scripts/test-test-harness.sh"
"$ROOT/scripts/test-performance-gate.sh"
"$ROOT/scripts/test-device-review.sh"
echo "Harness 校验通过。"
