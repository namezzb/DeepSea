#!/usr/bin/env node

import fs from 'node:fs';

const [manifestPath, featureId, beforePath, afterPath, logPath] = process.argv.slice(2);
if (!manifestPath || !featureId || !beforePath || !afterPath) {
  console.error('用法：verify-runtime-evidence.mjs <manifest> <功能 ID> <before UI> <after UI> [hilog]');
  process.exit(2);
}

const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
const config = manifest.features?.[featureId];
if (!config) throw new Error(`测试清单中不存在功能：${featureId}`);
const runtime = config.runtime;
const before = fs.readFileSync(beforePath, 'utf8');
const after = fs.readFileSync(afterPath, 'utf8');

for (const required of runtime.requiredTexts) {
  if (!before.includes(required) || !after.includes(required)) {
    console.error(`运行证据失败：两次 UI 快照未同时包含：${required}`);
    process.exit(1);
  }
}

if (runtime.motionProbe) {
  const regex = new RegExp(runtime.motionProbe.pattern);
  const beforeMatch = before.match(regex);
  const afterMatch = after.match(regex);
  if (!beforeMatch || !afterMatch) {
    console.error(`运行证据失败：未匹配运动探针：${runtime.motionProbe.pattern}`);
    process.exit(1);
  }
  const group = Number(runtime.motionProbe.group);
  const beforeValue = Number(beforeMatch[group]);
  const afterValue = Number(afterMatch[group]);
  if (!Number.isFinite(beforeValue) || !Number.isFinite(afterValue) || afterValue <= beforeValue) {
    console.error(`运行证据失败：运动探针未增长：${beforeValue} -> ${afterValue}`);
    process.exit(1);
  }
  console.log(`运动探针通过：${beforeValue} -> ${afterValue}`);
}

if (logPath) {
  const log = fs.readFileSync(logPath, 'utf8');
  for (const pattern of runtime.forbiddenLogPatterns ?? []) {
    if (new RegExp(pattern, 'i').test(log)) {
      console.error(`运行证据失败：日志命中禁止模式：${pattern}`);
      process.exit(1);
    }
  }
  for (const probe of runtime.rangeProbes ?? []) {
    const regex = new RegExp(probe.pattern, 'g');
    let match;
    let maximumSpread = Number.NEGATIVE_INFINITY;
    let observedRange = null;
    while ((match = regex.exec(log)) !== null) {
      const lower = Number(match[probe.lowerGroup]);
      const upper = Number(match[probe.upperGroup]);
      const spread = upper - lower;
      if (Number.isFinite(spread) && spread > maximumSpread) {
        maximumSpread = spread;
        observedRange = [lower, upper];
      }
    }
    if (!observedRange || maximumSpread < probe.minimumSpread) {
      console.error(`运行证据失败：${probe.label} 展开不足：` +
        `${observedRange ? maximumSpread.toFixed(3) : '未匹配'} < ${probe.minimumSpread}`);
      process.exit(1);
    }
    console.log(`范围探针通过：${probe.label} ${observedRange[0]} -> ${observedRange[1]} ` +
      `(spread=${maximumSpread.toFixed(3)})`);
  }
} else if ((runtime.rangeProbes ?? []).length > 0) {
  console.error('运行证据失败：范围探针需要 hilog。');
  process.exit(1);
}

console.log(`运行证据契约通过：${featureId}`);
