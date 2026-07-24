import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '..');
const features = JSON.parse(fs.readFileSync(path.join(root, 'features.json'), 'utf8'));
const manifestPath = process.env.DEEPSEA_TEST_MANIFEST
  ? path.resolve(process.env.DEEPSEA_TEST_MANIFEST)
  : path.join(root, 'tests/manifest.json');
const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
const knownFeatures = new Set(features.features.map((feature) => feature.id));
const pageSource = fs.readFileSync(path.join(root, 'app/entry/src/main/ets/pages/Index.ets'), 'utf8');
const baselineDeviceTestSuite = 'DeepSeaBaselineUiTest';
const f050DeviceTestSuites = [
  'DeepSeaF050PlatformCapabilityTest',
  'DeepSeaF050NativeBridgeTest',
  'DeepSeaF050OfflineContextualQaTest'
];
const validDeviceTestSuite = /^[A-Za-z][A-Za-z0-9]*$/;

if (manifest.schemaVersion !== 1 || typeof manifest.features !== 'object') {
  throw new Error('tests/manifest.json 的 schemaVersion 或 features 无效。');
}
if (!manifest.features[manifest.defaultFeature]) {
  throw new Error(`默认测试功能不存在：${manifest.defaultFeature}`);
}
if (!Array.isArray(manifest.defaultDeviceTestSuites) ||
    manifest.defaultDeviceTestSuites.length !== 1 ||
    manifest.defaultDeviceTestSuites[0] !== baselineDeviceTestSuite) {
  throw new Error(`defaultDeviceTestSuites 必须且只能选择 ${baselineDeviceTestSuite}，不能让常规功能验收连带执行离线模型。`);
}

for (const [featureId, config] of Object.entries(manifest.features)) {
  if (!knownFeatures.has(featureId)) throw new Error(`测试清单引用了不存在的功能：${featureId}`);
  if (!Array.isArray(config.suites) || config.suites.length === 0) throw new Error(`${featureId} 未声明测试套件。`);
  for (const entry of [config.unitEntry, config.deviceEntry]) {
    if (!entry || !fs.existsSync(path.join(root, entry))) throw new Error(`${featureId} 的测试入口不存在：${entry}`);
  }
  const deviceTestSuites = config.deviceTestSuites ?? manifest.defaultDeviceTestSuites;
  if (!Array.isArray(deviceTestSuites) || deviceTestSuites.length === 0 ||
      new Set(deviceTestSuites).size !== deviceTestSuites.length ||
      deviceTestSuites.some((suite) => typeof suite !== 'string' || !validDeviceTestSuite.test(suite))) {
    throw new Error(`${featureId} 的 deviceTestSuites 无效。`);
  }
  if (featureId === 'F-050') {
    if (!Array.isArray(config.deviceTestSuites) ||
        deviceTestSuites.length !== f050DeviceTestSuites.length ||
        f050DeviceTestSuites.some((suite) => !deviceTestSuites.includes(suite))) {
      throw new Error('F-050 必须且只能显式选择平台探针、原生桥与三轮本地生成套件。');
    }
  } else if (deviceTestSuites.some((suite) => f050DeviceTestSuites.includes(suite))) {
    throw new Error(`${featureId} 不得选择 F-050 离线模型套件。`);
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
  const arrivalEvidence = runtime.arrivalEvidence;
  if (featureId === 'F-031' && !arrivalEvidence) {
    throw new Error('F-031 必须声明 arrivalEvidence，验证初始留白、真实三维汇入与零强制控制。');
  }
  if (arrivalEvidence) {
    if (featureId !== 'F-031' || !Number.isInteger(arrivalEvidence.maximumQuietVisibleSpecies) ||
        arrivalEvidence.maximumQuietVisibleSpecies < 1 || arrivalEvidence.maximumQuietVisibleSpecies > 2 ||
        !Number.isInteger(arrivalEvidence.minimumVisibleSpecies) || arrivalEvidence.minimumVisibleSpecies < 3 ||
        !Number.isInteger(arrivalEvidence.minimumVisibleIndividuals) || arrivalEvidence.minimumVisibleIndividuals < 6 ||
        !Number.isInteger(arrivalEvidence.minimumHabitatSubjects) || arrivalEvidence.minimumHabitatSubjects < 4 ||
        !Number.isInteger(arrivalEvidence.minimumElapsedMs) || arrivalEvidence.minimumElapsedMs < 2200 ||
        !arrivalEvidence.readyPattern || !arrivalEvidence.settledPattern) {
      throw new Error(`${featureId} 的 arrivalEvidence 无效。`);
    }
    new RegExp(arrivalEvidence.readyPattern, 'g');
    new RegExp(arrivalEvidence.settledPattern, 'g');
  }
  const twilightEvidence = runtime.twilightEvidence;
  if (featureId === 'F-032' && !twilightEvidence) {
    throw new Error('F-032 必须声明 twilightEvidence，验证第二次主动下潜、真实生命流与零强制控制。');
  }
  if (twilightEvidence) {
    if (featureId !== 'F-032' || !Number.isInteger(runtime.deviceTestTimeoutMs) ||
        runtime.deviceTestTimeoutMs < 90000 || runtime.deviceTestTimeoutMs > 180000 ||
        !Number.isInteger(twilightEvidence.minimumEntryVerticalDistancePx) ||
        twilightEvidence.minimumEntryVerticalDistancePx < 96 ||
        !Number.isFinite(twilightEvidence.maximumEntryHorizontalRatio) ||
        twilightEvidence.maximumEntryHorizontalRatio <= 0 || twilightEvidence.maximumEntryHorizontalRatio > 0.45 ||
        !Number.isInteger(twilightEvidence.minimumElapsedMs) || twilightEvidence.minimumElapsedMs < 2600 ||
        !Number.isInteger(twilightEvidence.minimumVisibleSpecies) || twilightEvidence.minimumVisibleSpecies < 2 ||
        !Number.isInteger(twilightEvidence.minimumVisibleIndividuals) || twilightEvidence.minimumVisibleIndividuals < 6 ||
        !Number.isInteger(twilightEvidence.minimumLifeStreamSubjects) || twilightEvidence.minimumLifeStreamSubjects < 3 ||
        !twilightEvidence.entryPattern || !twilightEvidence.readyPattern || !twilightEvidence.startedPattern ||
        !twilightEvidence.settledPattern) {
      throw new Error(`${featureId} 的 twilightEvidence 无效。`);
    }
    new RegExp(twilightEvidence.entryPattern, 'g');
    new RegExp(twilightEvidence.readyPattern, 'g');
    new RegExp(twilightEvidence.startedPattern, 'g');
    new RegExp(twilightEvidence.settledPattern, 'g');
  }
  const midnightEvidence = runtime.midnightEvidence;
  if (featureId === 'F-033' && !midnightEvidence) {
    throw new Error('F-033 必须声明 midnightEvidence，验证第三次主动下潜、分层生物发光与零强制控制。');
  }
  if (midnightEvidence) {
    if (featureId !== 'F-033' || !Number.isInteger(runtime.deviceTestTimeoutMs) ||
        runtime.deviceTestTimeoutMs < 120000 || runtime.deviceTestTimeoutMs > 180000 ||
        !Number.isInteger(midnightEvidence.minimumEntryVerticalDistancePx) ||
        midnightEvidence.minimumEntryVerticalDistancePx < 96 ||
        !Number.isFinite(midnightEvidence.maximumEntryHorizontalRatio) ||
        midnightEvidence.maximumEntryHorizontalRatio <= 0 || midnightEvidence.maximumEntryHorizontalRatio > 0.45 ||
        !Number.isInteger(midnightEvidence.minimumElapsedMs) || midnightEvidence.minimumElapsedMs < 2800 ||
        !Number.isInteger(midnightEvidence.minimumVisibleSpecies) || midnightEvidence.minimumVisibleSpecies < 2 ||
        !Number.isInteger(midnightEvidence.minimumVisibleIndividuals) || midnightEvidence.minimumVisibleIndividuals < 5 ||
        !Number.isInteger(midnightEvidence.minimumBioluminescentSubjects) ||
        midnightEvidence.minimumBioluminescentSubjects < 4 ||
        !midnightEvidence.entryPattern || !midnightEvidence.readyPattern ||
        !midnightEvidence.descendingPattern || !midnightEvidence.settledPattern) {
      throw new Error(`${featureId} 的 midnightEvidence 无效。`);
    }
    new RegExp(midnightEvidence.entryPattern, 'g');
    new RegExp(midnightEvidence.readyPattern, 'g');
    new RegExp(midnightEvidence.descendingPattern, 'g');
    new RegExp(midnightEvidence.settledPattern, 'g');
  }
  const abyssalEvidence = runtime.abyssalEvidence;
  if (featureId === 'F-034' && !abyssalEvidence) {
    throw new Error('F-034 必须声明 abyssalEvidence，验证第四次主动下潜、辽阔地形与零强制控制。');
  }
  if (abyssalEvidence) {
    if (featureId !== 'F-034' || !Number.isInteger(runtime.deviceTestTimeoutMs) ||
        runtime.deviceTestTimeoutMs < 150000 || runtime.deviceTestTimeoutMs > 240000 ||
        !Number.isInteger(abyssalEvidence.minimumEntryVerticalDistancePx) ||
        abyssalEvidence.minimumEntryVerticalDistancePx < 96 ||
        !Number.isFinite(abyssalEvidence.maximumEntryHorizontalRatio) ||
        abyssalEvidence.maximumEntryHorizontalRatio <= 0 || abyssalEvidence.maximumEntryHorizontalRatio > 0.45 ||
        !Number.isInteger(abyssalEvidence.minimumElapsedMs) || abyssalEvidence.minimumElapsedMs < 5600 ||
        !Number.isInteger(abyssalEvidence.minimumVisibleSpecies) || abyssalEvidence.minimumVisibleSpecies < 2 ||
        !Number.isInteger(abyssalEvidence.minimumVisibleIndividuals) || abyssalEvidence.minimumVisibleIndividuals < 3 ||
        !Number.isInteger(abyssalEvidence.minimumTerrainSubjects) || abyssalEvidence.minimumTerrainSubjects < 6 ||
        !abyssalEvidence.entryPattern || !abyssalEvidence.readyPattern ||
        !abyssalEvidence.descendingPattern || !abyssalEvidence.settledPattern) {
      throw new Error(`${featureId} 的 abyssalEvidence 无效。`);
    }
    new RegExp(abyssalEvidence.entryPattern, 'g');
    new RegExp(abyssalEvidence.readyPattern, 'g');
    new RegExp(abyssalEvidence.descendingPattern, 'g');
    new RegExp(abyssalEvidence.settledPattern, 'g');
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
  const contextualQaSpikeEvidence = runtime.contextualQaSpikeEvidence;
  if (featureId === 'F-050' && !contextualQaSpikeEvidence) {
    throw new Error('F-050 必须声明 contextualQaSpikeEvidence，记录公开端侧能力边界而不是伪造问答通过。');
  }
  if (contextualQaSpikeEvidence) {
    const stableId = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;
    if (featureId !== 'F-050' ||
        !Number.isInteger(runtime.deviceTestTimeoutMs) ||
        runtime.deviceTestTimeoutMs < 180000 || runtime.deviceTestTimeoutMs > 600000 ||
        !stableId.test(contextualQaSpikeEvidence.targetContentId ?? '') ||
        typeof contextualQaSpikeEvidence.modelRawfile !== 'string' || !contextualQaSpikeEvidence.modelRawfile ||
        !Number.isSafeInteger(contextualQaSpikeEvidence.modelBytes) || contextualQaSpikeEvidence.modelBytes <= 0 ||
        !Number.isInteger(contextualQaSpikeEvidence.minimumTurns) || contextualQaSpikeEvidence.minimumTurns < 3 ||
        !Number.isInteger(contextualQaSpikeEvidence.minimumAnswerCharacters) ||
        contextualQaSpikeEvidence.minimumAnswerCharacters < 1 ||
        !contextualQaSpikeEvidence.platformPattern || !contextualQaSpikeEvidence.copyPattern ||
        !contextualQaSpikeEvidence.turnPattern ||
        !Number.isInteger(contextualQaSpikeEvidence.minimumQuestionSegments) ||
        !Number.isInteger(contextualQaSpikeEvidence.minimumFollowupSegments) ||
        contextualQaSpikeEvidence.minimumQuestionSegments < 1 ||
        contextualQaSpikeEvidence.minimumFollowupSegments < 1) {
      throw new Error(`${featureId} 的 contextualQaSpikeEvidence 无效：必须同时声明真实模型复制与三轮生成证据。`);
    }
    new RegExp(contextualQaSpikeEvidence.platformPattern, 'g');
    new RegExp(contextualQaSpikeEvidence.copyPattern, 'g');
    new RegExp(contextualQaSpikeEvidence.turnPattern, 'g');
  }
  const offlineNetworkEvidence = runtime.offlineNetworkEvidence;
  if (featureId === 'F-050' && !offlineNetworkEvidence) {
    throw new Error('F-050 必须声明 offlineNetworkEvidence，真机断网验收不能只依赖人工口述。');
  }
  if (offlineNetworkEvidence) {
    const monitoredInterfaces = offlineNetworkEvidence.monitoredInterfaces;
    if (featureId !== 'F-050' || !Array.isArray(monitoredInterfaces) ||
        monitoredInterfaces.length !== 2 || new Set(monitoredInterfaces).size !== monitoredInterfaces.length ||
        !monitoredInterfaces.includes('wlan0') || !monitoredInterfaces.includes('rmnet0') ||
        monitoredInterfaces.some((name) => typeof name !== 'string' || !/^[a-z0-9_]+$/.test(name))) {
      throw new Error(`${featureId} 的 offlineNetworkEvidence 无效：必须同时审计 wlan0 与 rmnet0。`);
    }
  }
}

console.log('测试清单校验通过。');
