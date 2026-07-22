import fs from 'node:fs';
import path from 'node:path';

const [manifestPath, featureId, evidenceDirectory, modeArg] = process.argv.slice(2);
if (!manifestPath || !featureId || !evidenceDirectory) {
  throw new Error('用法：verify-performance-evidence.mjs <manifest> <feature> <evidence-dir> [--smoke]');
}

const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
const runtime = manifest.features?.[featureId]?.runtime;
const budget = runtime?.performanceGate;
if (!budget) throw new Error(`${featureId} 缺少 performanceGate`);
const smoke = modeArg === '--smoke';

function read(file) {
  return fs.readFileSync(path.join(evidenceDirectory, file), 'utf8');
}

function readOptional(file) {
  const fullPath = path.join(evidenceDirectory, file);
  return fs.existsSync(fullPath) ? fs.readFileSync(fullPath, 'utf8') : '';
}

function parseEnv(source) {
  return Object.fromEntries(source.trim().split('\n').filter(Boolean).map((line) => {
    const separator = line.indexOf('=');
    return [line.slice(0, separator), line.slice(separator + 1)];
  }));
}

function percentile(values, fraction) {
  if (values.length === 0) return null;
  const sorted = [...values].sort((left, right) => left - right);
  return sorted[Math.min(sorted.length - 1, Math.max(0, Math.ceil(sorted.length * fraction) - 1))];
}

function median(values) {
  return percentile(values, 0.5);
}

function round(value, digits = 2) {
  return Number(value.toFixed(digits));
}

function parsePssKb(source) {
  const match = source.match(/^\s*Total\s+(\d+)\s+/m);
  return match ? Number(match[1]) : null;
}

function parseThermals(source) {
  const result = {};
  const pattern = /Type:\s*([^\n]+)\nTemperature:\s*(\d+)/g;
  for (const match of source.matchAll(pattern)) result[match[1].trim()] = Number(match[2]) / 1000;
  return result;
}

function parseCpuFrequencies(source) {
  const values = [...source.matchAll(/^([0-9]+)$/gm)].map((match) => Number(match[1]));
  const cores = [];
  for (let index = 0; index + 1 < values.length; index += 2) {
    cores.push({ currentKhz: values[index], maximumKhz: values[index + 1] });
  }
  return cores;
}

const metadata = parseEnv(read('metadata.env'));
const completedDuration = Number(metadata.completed_elapsed_seconds ?? 0);
const expectedDuration = smoke ? Math.min(30, Number(metadata.duration_seconds ?? 0)) : budget.durationSeconds;
if (completedDuration < expectedDuration) {
  throw new Error(`持续时间不足：${completedDuration}s < ${expectedDuration}s`);
}
if (!smoke && metadata.mode !== 'full') throw new Error('正式 F-004 证据不能来自 smoke 模式');

const hilog = `${read('hilog.log')}\n${readOptional('live-telemetry.log')}`;
const frameWindowMap = new Map();
for (const line of hilog.split('\n')) {
  const match = line.match(/\[DEEPSEA_G2_FRAME_SAMPLE\]\s+(\{.*\})/);
  if (!match) continue;
  try {
    const sample = JSON.parse(match[1]);
    const key = `${sample.window}:${sample.startedAtMs ?? ''}:${sample.endedAtMs ?? ''}`;
    if (!frameWindowMap.has(key)) frameWindowMap.set(key, sample);
  } catch {
    throw new Error(`帧时间遥测 JSON 损坏：${line.slice(0, 240)}`);
  }
}
const frameWindows = [...frameWindowMap.values()];
const minimumFrameWindows = smoke ? 2 : budget.minimumFrameWindows;
if (frameWindows.length < minimumFrameWindows) {
  throw new Error(`帧时间窗口不足：${frameWindows.length} < ${minimumFrameWindows}`);
}

const warmWindows = frameWindows.slice(Math.min(3, Math.max(0, frameWindows.length - 2)));
const warmP95Ms = percentile(warmWindows.map((sample) => sample.p95Ms), 0.95);
const warmP99Ms = percentile(warmWindows.map((sample) => sample.p99Ms), 0.95);
const segmentSize = Math.max(3, Math.floor(warmWindows.length / 4));
const earlyP95Ms = median(warmWindows.slice(0, segmentSize).map((sample) => sample.p95Ms));
const lateP95Ms = median(warmWindows.slice(-segmentSize).map((sample) => sample.p95Ms));
const lateP95RegressionRatio = earlyP95Ms > 0 ? (lateP95Ms - earlyP95Ms) / earlyP95Ms : 0;

const sampleIndex = read('sample-index.tsv').trim().split('\n').filter(Boolean).map((line) => {
  const [index, elapsed, at, mainPid, renderPid] = line.split('\t');
  return { index, elapsed: Number(elapsed), at, mainPid, renderPid };
});
const deviceSamples = sampleIndex.map((sample) => {
  const directory = `samples/${String(sample.index).padStart(4, '0')}`;
  const mainPssKb = parsePssKb(readOptional(`${directory}/main-memory.txt`));
  const renderPssKb = parsePssKb(readOptional(`${directory}/render-memory.txt`));
  const thermals = parseThermals(readOptional(`${directory}/thermal.txt`));
  const cpu = parseCpuFrequencies(readOptional(`${directory}/cpufreq.txt`));
  return {
    ...sample,
    mainPssMb: mainPssKb === null ? null : round(mainPssKb / 1024),
    renderPssMb: renderPssKb === null ? null : round(renderPssKb / 1024),
    combinedPssMb: mainPssKb === null || renderPssKb === null ? null : round((mainPssKb + renderPssKb) / 1024),
    thermals,
    highCoreFrequencyRatio: cpu.length >= 2
      ? round(median(cpu.slice(-2).map((core) => core.maximumKhz > 0 ? core.currentKhz / core.maximumKhz : 0)), 4)
      : null
  };
});
const completeMemory = deviceSamples.filter((sample) => sample.combinedPssMb !== null);
if (completeMemory.length < (smoke ? 2 : 10)) throw new Error('主进程与 ArkWeb render 进程的 PSS 曲线不完整');
const combinedPssValues = completeMemory.map((sample) => sample.combinedPssMb);
const maximumCombinedPssMb = Math.max(...combinedPssValues);
const memorySegmentSize = Math.min(3, completeMemory.length);
const initialCombinedPssMb = median(combinedPssValues.slice(0, memorySegmentSize));
const finalCombinedPssMb = median(combinedPssValues.slice(-memorySegmentSize));
const combinedPssGrowthMb = finalCombinedPssMb - initialCombinedPssMb;

const batteryTemperatures = deviceSamples.map((sample) => sample.thermals.Battery).filter(Number.isFinite);
const shellTemperatures = deviceSamples.flatMap((sample) => [
  sample.thermals.shell_front,
  sample.thermals.shell_back,
  sample.thermals.shell_frame
]).filter(Number.isFinite);
if (batteryTemperatures.length < (smoke ? 2 : 10) || shellTemperatures.length < (smoke ? 2 : 10)) {
  throw new Error('ThermalService 温度曲线不完整');
}
const maximumBatteryTemperatureC = Math.max(...batteryTemperatures);
const maximumShellTemperatureC = Math.max(...shellTemperatures);
const initialShellTemperatureC = median(shellTemperatures.slice(0, Math.min(9, shellTemperatures.length)));
const finalShellTemperatureC = median(shellTemperatures.slice(-Math.min(9, shellTemperatures.length)));

const interactionLines = read('interactions.tsv').trim().split('\n').filter(Boolean);
const selectionAttempts = interactionLines.filter((line) => line.includes('\tselection\tpassed\t')).length;
const foregroundRecoveries = interactionLines.filter((line) => line.includes('\tforeground-recovery\tpassed\t')).length;
const selectionAcks = new Set([...hilog.matchAll(/requestId\\?\"?:\\?\"(selection-\d+)/g)].map((match) => match[1])).size;
if (!smoke && selectionAttempts < budget.minimumSelections) throw new Error(`点选次数不足：${selectionAttempts}`);
if (!smoke && selectionAcks < budget.minimumSelections) throw new Error(`点选回执不足：${selectionAcks}`);
if (!smoke && foregroundRecoveries < budget.minimumForegroundRecoveries) {
  throw new Error(`前后台恢复不足：${foregroundRecoveries}`);
}

const forbiddenMatches = [];
for (const pattern of runtime.forbiddenLogPatterns ?? []) {
  const match = hilog.match(new RegExp(pattern, 'i'));
  if (match) forbiddenMatches.push({ pattern, match: match[0] });
}
if (forbiddenMatches.length > 0) throw new Error(`持续运行出现禁止日志：${JSON.stringify(forbiddenMatches)}`);
const finalProcessIds = read('process-final.txt').match(/^\d+$/gm) ?? [];
if (finalProcessIds.length < 2) throw new Error('测试结束时应用或 ArkWeb render 进程不存在');
const finalUi = read('ui-final.json');
for (const requiredText of ['G1 黄金切片已就绪', '10 种生物均已产生可测三维运动', 'G2 性能采样']) {
  if (!finalUi.includes(requiredText)) throw new Error(`结束 UI 缺少：${requiredText}`);
}

const failures = [];
if (!smoke && warmP95Ms > budget.maximumWarmP95FrameTimeMs) failures.push(`warm p95 ${warmP95Ms}ms`);
if (!smoke && warmP99Ms > budget.maximumWarmP99FrameTimeMs) failures.push(`warm p99 ${warmP99Ms}ms`);
if (!smoke && lateP95RegressionRatio > budget.maximumLateP95RegressionRatio) failures.push(`late p95 regression ${round(lateP95RegressionRatio * 100, 1)}%`);
if (!smoke && maximumCombinedPssMb > budget.maximumCombinedPssMb) failures.push(`PSS max ${maximumCombinedPssMb}MB`);
if (!smoke && combinedPssGrowthMb > budget.maximumCombinedPssGrowthMb) failures.push(`PSS growth ${round(combinedPssGrowthMb)}MB`);
if (!smoke && maximumBatteryTemperatureC > budget.maximumBatteryTemperatureC) failures.push(`battery ${maximumBatteryTemperatureC}C`);
if (!smoke && maximumShellTemperatureC > budget.maximumShellTemperatureC) failures.push(`shell ${maximumShellTemperatureC}C`);

const earlyFrequencyRatios = deviceSamples.slice(0, Math.max(3, Math.floor(deviceSamples.length / 4)))
  .map((sample) => sample.highCoreFrequencyRatio).filter(Number.isFinite);
const lateFrequencyRatios = deviceSamples.slice(-Math.max(3, Math.floor(deviceSamples.length / 4)))
  .map((sample) => sample.highCoreFrequencyRatio).filter(Number.isFinite);
const earlyHighCoreFrequencyRatio = median(earlyFrequencyRatios);
const lateHighCoreFrequencyRatio = median(lateFrequencyRatios);
const thermalThrottlingInference = Boolean(
  lateP95RegressionRatio > budget.maximumLateP95RegressionRatio &&
  finalShellTemperatureC - initialShellTemperatureC >= 3 &&
  Number.isFinite(earlyHighCoreFrequencyRatio) && Number.isFinite(lateHighCoreFrequencyRatio) &&
  lateHighCoreFrequencyRatio < earlyHighCoreFrequencyRatio * 0.8
);

const report = {
  schemaVersion: 1,
  featureId,
  result: failures.length === 0 ? 'passed' : 'failed',
  mode: smoke ? 'smoke' : 'full',
  device: {
    model: metadata.device_model,
    version: metadata.device_version,
    hdcTarget: metadata.hdc_target
  },
  durationSeconds: completedDuration,
  frameTime: {
    windows: frameWindows.length,
    warmP95Ms: round(warmP95Ms),
    warmP99Ms: round(warmP99Ms),
    earlyP95Ms: round(earlyP95Ms),
    lateP95Ms: round(lateP95Ms),
    lateP95RegressionRatio: round(lateP95RegressionRatio, 4),
    minimumWindowFps: Math.min(...warmWindows.map((sample) => sample.fps))
  },
  memory: {
    samples: completeMemory.length,
    initialCombinedPssMb: round(initialCombinedPssMb),
    finalCombinedPssMb: round(finalCombinedPssMb),
    maximumCombinedPssMb: round(maximumCombinedPssMb),
    combinedPssGrowthMb: round(combinedPssGrowthMb)
  },
  thermal: {
    maximumBatteryTemperatureC: round(maximumBatteryTemperatureC, 1),
    maximumShellTemperatureC: round(maximumShellTemperatureC, 1),
    initialShellTemperatureC: round(initialShellTemperatureC, 1),
    finalShellTemperatureC: round(finalShellTemperatureC, 1),
    earlyHighCoreFrequencyRatio,
    lateHighCoreFrequencyRatio,
    thermalThrottlingInference,
    evidenceBoundary: '量产机 ThermalService 仅开放温区；降频由温度、帧时间退化和 CPU 频率时序联合推断'
  },
  interactions: { selectionAttempts, selectionAcks, foregroundRecoveries },
  qualityBudget: {
    rendererPixelRatioCap: 1.7,
    species: 10,
    individuals: 26,
    particles: 360,
    gorgonians: 13,
    seagrass: 42,
    parallaxLayers: 4,
    postProcessing: ['RenderPass', 'FXAA'],
    fallbackOrder: ['远景生命密度', '粒子', '后处理', '非主角资产级别']
  },
  failures,
  samples: deviceSamples,
  frameWindows
};
fs.writeFileSync(path.join(evidenceDirectory, 'report.json'), `${JSON.stringify(report, null, 2)}\n`);
console.log(JSON.stringify({
  result: report.result,
  durationSeconds: report.durationSeconds,
  frameTime: report.frameTime,
  memory: report.memory,
  thermal: report.thermal,
  interactions: report.interactions,
  failures
}, null, 2));
if (failures.length > 0) process.exit(1);
