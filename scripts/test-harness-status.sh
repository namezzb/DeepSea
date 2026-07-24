#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIXTURE="$(mktemp -d "${TMPDIR:-/tmp}/deepsea-harness-status.XXXXXX")"

cleanup() {
  rm -rf "$FIXTURE"
}
trap cleanup EXIT

cp "$ROOT/features.json" "$FIXTURE/features.json"
cp "$ROOT/features.schema.json" "$FIXTURE/features.schema.json"
cp "$ROOT/progress.md" "$FIXTURE/progress.md"
cp "$ROOT/memory.md" "$FIXTURE/memory.md"

run_fixture() {
  NODE_ENV=test DEEPSEA_HARNESS_TEST_ROOT="$FIXTURE" \
    node "$ROOT/scripts/harness-status.mjs"
}

CURRENT_FEATURE_ID="$(node - "$FIXTURE/progress.md" <<'NODE'
const fs = require('node:fs');
const progress = fs.readFileSync(process.argv[2], 'utf8');
const match = progress.match(/^-\s*当前功能：\s*`(F-\d{3})`/m);
if (!match) process.exit(1);
process.stdout.write(match[1]);
NODE
)"
CURRENT_FEATURE_STATUS="$(node - "$FIXTURE/features.json" "$CURRENT_FEATURE_ID" <<'NODE'
const fs = require('node:fs');
const registry = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const feature = registry.features.find((candidate) => candidate.id === process.argv[3]);
if (!feature) process.exit(1);
process.stdout.write(feature.status);
NODE
)"

run_fixture > "$FIXTURE/valid.out"
grep -F "$CURRENT_FEATURE_ID = $CURRENT_FEATURE_STATUS" "$FIXTURE/valid.out" > /dev/null

node - "$FIXTURE/features.json" "$CURRENT_FEATURE_ID" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
const currentFeatureId = process.argv[3];
const registry = JSON.parse(fs.readFileSync(file, 'utf8'));
const feature = registry.features.find((candidate) => candidate.id === currentFeatureId);
if (!feature) process.exit(1);
feature.description = '';
fs.writeFileSync(file, `${JSON.stringify(registry, null, 2)}\n`);
NODE

if run_fixture > "$FIXTURE/invalid-schema.out" 2>&1; then
  echo 'Harness 功能描述负例未被拒绝。' >&2
  exit 1
fi

grep -F '每个功能都必须包含非空文本字段 description' "$FIXTURE/invalid-schema.out" > /dev/null
cp "$ROOT/features.json" "$FIXTURE/features.json"

node - "$FIXTURE/features.json" "$CURRENT_FEATURE_ID" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
const currentFeatureId = process.argv[3];
const registry = JSON.parse(fs.readFileSync(file, 'utf8'));
const feature = registry.features.find((candidate) => candidate.id === currentFeatureId);
if (!feature) process.exit(1);
feature.status = 'verified';
feature.verification = { state: 'not-run', checkedAt: null, evidence: [] };
fs.writeFileSync(file, `${JSON.stringify(registry, null, 2)}\n`);
NODE

if run_fixture > "$FIXTURE/invalid-verification.out" 2>&1; then
  echo 'Harness verified 证据负例未被拒绝。' >&2
  exit 1
fi

grep -F '标为 verified 时必须具有 passed、checkedAt 和真实 evidence' \
  "$FIXTURE/invalid-verification.out" > /dev/null
cp "$ROOT/features.json" "$FIXTURE/features.json"

node - "$FIXTURE/progress.md" "$FIXTURE/features.json" <<'NODE'
const fs = require('node:fs');
const progressFile = process.argv[2];
const featuresFile = process.argv[3];
const progress = fs.readFileSync(progressFile, 'utf8');
const registry = JSON.parse(fs.readFileSync(featuresFile, 'utf8'));
const f031 = registry.features.find((feature) => feature.id === 'F-031');
const f032 = registry.features.find((feature) => feature.id === 'F-032');
if (!f031 || !f032) process.exit(1);
const changedProgress = progress.replace(/^(-\s*当前功能：\s*`)F-\d{3}(`)/m, '$1F-032$2');
if (!/^\-\s*当前功能：\s*`F-032`/m.test(changedProgress)) process.exit(1);
f031.developmentReadiness = { state: 'not-ready', checkedAt: null, evidence: [] };
fs.writeFileSync(progressFile, changedProgress);
fs.writeFileSync(featuresFile, `${JSON.stringify(registry, null, 2)}\n`);
NODE

if run_fixture > "$FIXTURE/invalid-implemented-dependency.out" 2>&1; then
  echo 'Harness 未拒绝缺少非视觉通过证据的 implemented 依赖。' >&2
  exit 1
fi

grep -F '当前功能 F-032 仍有未就绪依赖：F-031' \
  "$FIXTURE/invalid-implemented-dependency.out" > /dev/null
cp "$ROOT/features.json" "$FIXTURE/features.json"
cp "$ROOT/progress.md" "$FIXTURE/progress.md"

node - "$FIXTURE/progress.md" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
const progress = fs.readFileSync(file, 'utf8');
const match = progress.match(/^-\s*当前功能：\s*`(F-\d{3})`/m);
if (!match) process.exit(1);
const changed = progress.slice(0, match.index) +
  match[0].replace(match[1], 'F-999') +
  progress.slice(match.index + match[0].length);

if (changed === progress) {
  process.exitCode = 1;
} else {
  fs.writeFileSync(file, changed);
}
NODE

if run_fixture > "$FIXTURE/invalid.out" 2>&1; then
  echo 'Harness 当前焦点负例未被拒绝。' >&2
  exit 1
fi

grep -F 'features.json 中不存在的功能：F-999' "$FIXTURE/invalid.out" > /dev/null
