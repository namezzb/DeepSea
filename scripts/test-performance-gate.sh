#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PASS_DIR="$TMP/pass"
FAIL_DIR="$TMP/fail"
mkdir -p "$PASS_DIR/samples"

node - "$ROOT/tests/manifest.json" "$PASS_DIR" <<'NODE'
const fs = require('node:fs');
const path = require('node:path');
const [manifestPath, evidence] = process.argv.slice(2);
const configured = require(manifestPath).features['F-004'].runtime.performanceGate;
fs.writeFileSync(path.join(evidence, 'metadata.env'), [
  'mode=full',
  'feature_id=F-004',
  'hdc_target=synthetic-target',
  'device_model=ALN-AL00',
  'device_version=synthetic',
  `configured_duration_seconds=${configured.durationSeconds}`,
  `duration_seconds=${configured.durationSeconds}`,
  'completed_elapsed_seconds=600'
].join('\n') + '\n');
const index = [];
for (let sample = 0; sample <= 40; sample += 1) {
  const name = String(sample).padStart(4, '0');
  const directory = path.join(evidence, 'samples', name);
  fs.mkdirSync(directory, { recursive: true });
  index.push(`${sample}\t${sample * 15}\t2026-07-22T00:00:00+0800\t100\t101`);
  const mainPss = 500000 + sample * 400;
  const renderPss = 140000 + sample * 200;
  fs.writeFileSync(path.join(directory, 'main-memory.txt'), `Total ${mainPss} 0 0 0 0 0 0 0 0 0\n`);
  fs.writeFileSync(path.join(directory, 'render-memory.txt'), `Total ${renderPss} 0 0 0 0 0 0 0 0 0\n`);
  fs.writeFileSync(path.join(directory, 'thermal.txt'), [
    'Type: Battery', `Temperature: ${33000 + sample * 80}`,
    'Type: shell_front', `Temperature: ${34000 + sample * 100}`,
    'Type: shell_back', `Temperature: ${33500 + sample * 90}`,
    'Type: shell_frame', `Temperature: ${33200 + sample * 80}`
  ].join('\n') + '\n');
  const frequencies = [];
  for (let core = 0; core < 12; core += 1) frequencies.push('1200000', core < 10 ? '2150000' : '2620000');
  fs.writeFileSync(path.join(directory, 'cpufreq.txt'), frequencies.join('\n') + '\n');
}
fs.writeFileSync(path.join(evidence, 'sample-index.tsv'), index.join('\n') + '\n');
const interactions = [];
for (let selection = 1; selection <= 10; selection += 1) interactions.push(`${selection * 60}\tselection\tpassed\t500 900`);
interactions.push('200\tforeground-recovery\tpassed\tready', '400\tforeground-recovery\tpassed\tready');
fs.writeFileSync(path.join(evidence, 'interactions.tsv'), interactions.join('\n') + '\n');
const logs = [];
for (let window = 1; window <= 60; window += 1) {
  logs.push(`[DEEPSEA_G2_FRAME_SAMPLE] ${JSON.stringify({ window, fps: 30, p95Ms: 35, p99Ms: 55 })}`);
}
for (let selection = 1; selection <= 10; selection += 1) logs.push(`requestId\\\":\\\"selection-${selection}`);
fs.writeFileSync(path.join(evidence, 'hilog.log'), logs.join('\n') + '\n');
fs.writeFileSync(path.join(evidence, 'process-final.txt'), '100\n101\n');
fs.writeFileSync(path.join(evidence, 'ui-final.json'), JSON.stringify({ text: 'G1 黄金切片已就绪 10 种生物均已产生可测三维运动 G2 性能采样 60 窗' }));
NODE

node "$ROOT/scripts/verify-performance-evidence.mjs" "$ROOT/tests/manifest.json" F-004 "$PASS_DIR" >/dev/null
cp -R "$PASS_DIR" "$FAIL_DIR"
node - "$FAIL_DIR/hilog.log" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
fs.writeFileSync(file, fs.readFileSync(file, 'utf8').replaceAll('"p95Ms":35', '"p95Ms":75'));
NODE
if node "$ROOT/scripts/verify-performance-evidence.mjs" "$ROOT/tests/manifest.json" F-004 "$FAIL_DIR" >/dev/null 2>&1; then
  echo "错误：F-004 门禁接受了持续帧时间超预算的证据" >&2
  exit 1
fi

echo "F-004 持续性能门禁受控故障验证通过：完整证据被接受，热态帧时间超预算被拒绝"
