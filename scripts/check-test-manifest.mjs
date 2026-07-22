import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '..');
const features = JSON.parse(fs.readFileSync(path.join(root, 'features.json'), 'utf8'));
const manifest = JSON.parse(fs.readFileSync(path.join(root, 'tests/manifest.json'), 'utf8'));
const knownFeatures = new Set(features.features.map((feature) => feature.id));
const pageSource = fs.readFileSync(path.join(root, 'app/entry/src/main/ets/pages/Index.ets'), 'utf8');

if (manifest.schemaVersion !== 1 || typeof manifest.features !== 'object') {
  throw new Error('tests/manifest.json 的 schemaVersion 或 features 无效。');
}
if (!manifest.features[manifest.defaultFeature]) {
  throw new Error(`默认测试功能不存在：${manifest.defaultFeature}`);
}

for (const [featureId, config] of Object.entries(manifest.features)) {
  if (!knownFeatures.has(featureId)) throw new Error(`测试清单引用了不存在的功能：${featureId}`);
  if (!Array.isArray(config.suites) || config.suites.length === 0) throw new Error(`${featureId} 未声明测试套件。`);
  for (const entry of [config.unitEntry, config.deviceEntry]) {
    if (!entry || !fs.existsSync(path.join(root, entry))) throw new Error(`${featureId} 的测试入口不存在：${entry}`);
  }
  for (const anchor of config.anchors ?? []) {
    if (!pageSource.includes(`.id('${anchor}')`) && !pageSource.includes(`.id(\`${anchor}\`)`)) {
      throw new Error(`${featureId} 的页面测试锚点不存在：${anchor}`);
    }
  }
  const runtime = config.runtime;
  if (!runtime || !Array.isArray(runtime.requiredTexts) || runtime.requiredTexts.length === 0) {
    throw new Error(`${featureId} 未声明 requiredTexts。`);
  }
  if (runtime.motionProbe !== null) {
    if (!runtime.motionProbe?.pattern || !runtime.motionProbe?.group) throw new Error(`${featureId} 的 motionProbe 无效。`);
    new RegExp(runtime.motionProbe.pattern);
  }
  const backgroundProbe = runtime.backgroundMotionProbe;
  if (featureId === 'F-003' && !backgroundProbe) {
    throw new Error('F-003 必须声明 backgroundMotionProbe，避免鱼群运动掩盖静态背景。');
  }
  if (featureId !== 'F-003' && backgroundProbe) {
    throw new Error(`${featureId} 不应声明只由 F-003 连续帧执行的 backgroundMotionProbe。`);
  }
  if (backgroundProbe) {
    const normalizedRegion = Array.isArray(backgroundProbe.region) && backgroundProbe.region.length === 4 &&
      backgroundProbe.region.every((value) => Number.isFinite(value) && value >= 0 && value <= 1) &&
      backgroundProbe.region[0] < backgroundProbe.region[2] &&
      backgroundProbe.region[1] < backgroundProbe.region[3];
    if (!normalizedRegion || !(backgroundProbe.pixelDelta > 0) ||
        !(backgroundProbe.minChangedRatio > 0 && backgroundProbe.minChangedRatio <= 1) ||
        !Number.isInteger(backgroundProbe.minPassingComparisons) || backgroundProbe.minPassingComparisons < 1 ||
        !(backgroundProbe.maxShiftPx >= 0)) {
      throw new Error('F-003 的 backgroundMotionProbe 参数无效。');
    }
  }
  const rangeProbes = runtime.rangeProbes ?? [];
  if (featureId === 'F-003' && rangeProbes.length === 0) {
    throw new Error('F-003 必须声明 rangeProbes，验证尾频不是固定数值。');
  }
  for (const probe of rangeProbes) {
    if (!probe.label || !probe.pattern || !Number.isInteger(probe.lowerGroup) ||
        !Number.isInteger(probe.upperGroup) || !(probe.minimumSpread > 0)) {
      throw new Error(`${featureId} 的 rangeProbes 无效。`);
    }
    new RegExp(probe.pattern, 'g');
  }
  const performanceGate = runtime.performanceGate;
  if (featureId === 'F-004') {
    if (!config.suites.includes('performance-gate') || !performanceGate) {
      throw new Error('F-004 必须声明 performance-gate 套件与持续性能预算。');
    }
    const numericKeys = [
      'durationSeconds',
      'sampleIntervalSeconds',
      'minimumFrameWindows',
      'maximumWarmP95FrameTimeMs',
      'maximumWarmP99FrameTimeMs',
      'maximumLateP95RegressionRatio',
      'maximumCombinedPssMb',
      'maximumCombinedPssGrowthMb',
      'maximumBatteryTemperatureC',
      'maximumShellTemperatureC',
      'minimumSelections',
      'minimumForegroundRecoveries'
    ];
    if (numericKeys.some((key) => !Number.isFinite(performanceGate[key]) || performanceGate[key] <= 0) ||
        performanceGate.durationSeconds < 600 || performanceGate.durationSeconds > 900 ||
        performanceGate.sampleIntervalSeconds > 30 ||
        performanceGate.maximumLateP95RegressionRatio >= 1) {
      throw new Error('F-004 的持续时间、采样间隔或性能预算无效。');
    }
  } else if (performanceGate) {
    throw new Error(`${featureId} 不应声明只由 F-004 执行的 performanceGate。`);
  }
  for (const pattern of runtime.forbiddenLogPatterns ?? []) new RegExp(pattern, 'i');
  for (const pattern of runtime.requiredLogPatterns ?? []) new RegExp(pattern, 'i');
  const ecologyEvidence = runtime.ecologyEvidence;
  if (featureId === 'F-030' && !ecologyEvidence) {
    throw new Error('F-030 必须声明 ecologyEvidence，验证真实可见性、无强制镜头与重访变体。');
  }
  if (ecologyEvidence) {
    if (featureId !== 'F-030' || !Number.isInteger(ecologyEvidence.minimumVisibleFrames) ||
        ecologyEvidence.minimumVisibleFrames < 8 || !ecologyEvidence.presentationPattern ||
        !ecologyEvidence.reentryPattern) {
      throw new Error(`${featureId} 的 ecologyEvidence 无效。`);
    }
    new RegExp(ecologyEvidence.presentationPattern, 'g');
    new RegExp(ecologyEvidence.reentryPattern, 'g');
  }
  const observationFocusEvidence = runtime.observationFocusEvidence;
  if (featureId === 'F-040' && !observationFocusEvidence) {
    throw new Error('F-040 必须声明 observationFocusEvidence，验证主角归属、真实 pinch 与控制权归还。');
  }
  if (observationFocusEvidence) {
    if (featureId !== 'F-040' || !/^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(observationFocusEvidence.targetId ?? '') ||
        !Number.isInteger(observationFocusEvidence.minimumZoomGestures) ||
        observationFocusEvidence.minimumZoomGestures < 1 || observationFocusEvidence.completionReason !== 'elapsed' ||
        !observationFocusEvidence.completionPattern) {
      throw new Error(`${featureId} 的 observationFocusEvidence 无效。`);
    }
    new RegExp(observationFocusEvidence.completionPattern, 'g');
  }
  const observationCardEvidence = runtime.observationCardEvidence;
  if (featureId === 'F-041' && !observationCardEvidence) {
    throw new Error('F-041 必须声明 observationCardEvidence，验证轻量内容、主体无遮挡与原处收起。');
  }
  if (observationCardEvidence) {
    if (featureId !== 'F-041' || !/^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(observationCardEvidence.targetId ?? '') ||
        !Number.isInteger(observationCardEvidence.minimumDismissals) ||
        observationCardEvidence.minimumDismissals < 1 || !observationCardEvidence.presentationPattern ||
        !observationCardEvidence.dismissalPattern) {
      throw new Error(`${featureId} 的 observationCardEvidence 无效。`);
    }
    new RegExp(observationCardEvidence.presentationPattern, 'g');
    new RegExp(observationCardEvidence.dismissalPattern, 'g');
  }
  const scienceSheetEvidence = runtime.scienceSheetEvidence;
  if (featureId === 'F-042' && !scienceSheetEvidence) {
    throw new Error('F-042 必须声明 scienceSheetEvidence，验证可追溯事实、出处链接与原卡原处返回。');
  }
  if (scienceSheetEvidence) {
    const stableId = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;
    if (featureId !== 'F-042' || !stableId.test(scienceSheetEvidence.targetId ?? '') ||
        !stableId.test(scienceSheetEvidence.contentId ?? '') || !stableId.test(scienceSheetEvidence.sourceId ?? '') ||
        typeof scienceSheetEvidence.sourceUrl !== 'string' || !/^https:\/\/[^\s]+$/i.test(scienceSheetEvidence.sourceUrl) ||
        !['approved-for-release', 'internal-only'].includes(scienceSheetEvidence.reviewStatus) ||
        !scienceSheetEvidence.presentationPattern || !scienceSheetEvidence.sourcePattern ||
        !scienceSheetEvidence.dismissalPattern) {
      throw new Error(`${featureId} 的 scienceSheetEvidence 无效。`);
    }
    new RegExp(scienceSheetEvidence.presentationPattern, 'g');
    new RegExp(scienceSheetEvidence.sourcePattern, 'g');
    new RegExp(scienceSheetEvidence.dismissalPattern, 'g');
  }
}

console.log('测试清单校验通过。');
