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
  for (const pattern of runtime.requiredLogPatterns ?? []) {
    if (!new RegExp(pattern, 'i').test(log)) {
      console.error(`运行证据失败：日志未命中必要模式：${pattern}`);
      process.exit(1);
    }
  }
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
  const ecologyEvidence = runtime.ecologyEvidence;
  if (ecologyEvidence) {
    const presentationRegex = new RegExp(ecologyEvidence.presentationPattern, 'g');
    let presentationMatched = false;
    let presentationMatch;
    while ((presentationMatch = presentationRegex.exec(log)) !== null) {
      const visibleFrames = Number(presentationMatch[3]);
      const viewBefore = Number(presentationMatch[4]);
      const viewAfter = Number(presentationMatch[5]);
      const selectionBefore = Number(presentationMatch[6]);
      const selectionAfter = Number(presentationMatch[7]);
      const cameraWrites = Number(presentationMatch[8]);
      const automaticSelections = Number(presentationMatch[9]);
      const heroRouteWrites = Number(presentationMatch[10]);
      if (visibleFrames >= ecologyEvidence.minimumVisibleFrames && viewBefore === viewAfter &&
          selectionBefore === selectionAfter && cameraWrites === 0 && automaticSelections === 0 &&
          heroRouteWrites === 0) {
        presentationMatched = true;
        break;
      }
    }
    if (!presentationMatched) {
      console.error('运行证据失败：F-030 未证明真实可见生命且未接管用户视角或选择。');
      process.exit(1);
    }

    const reentryRegex = new RegExp(ecologyEvidence.reentryPattern, 'g');
    const visits = new Set();
    const routeVariants = new Set();
    let reentryMatch;
    while ((reentryMatch = reentryRegex.exec(log)) !== null) {
      visits.add(reentryMatch[1]);
      routeVariants.add(reentryMatch[2]);
    }
    if (visits.size < 2 || routeVariants.size < 2) {
      console.error('运行证据失败：F-030 未观察到至少两次真实进入及不同路线变体。');
      process.exit(1);
    }
    console.log(`生态观赏证据通过：可见帧不少于 ${ecologyEvidence.minimumVisibleFrames}，` +
      `${visits.size} 次进入、${routeVariants.size} 个确定性路线变体，且无相机/自动选择写入。`);
  }
  const observationFocusEvidence = runtime.observationFocusEvidence;
  if (observationFocusEvidence) {
    const completionRegex = new RegExp(observationFocusEvidence.completionPattern, 'g');
    let focusMatched = false;
    let match;
    while ((match = completionRegex.exec(log)) !== null) {
      const targetId = match[1];
      const zoomGestures = Number(match[3]);
      const automaticPoseWrites = Number(match[4]);
      const controlReturned = match[5] === 'true';
      const cardRequested = Number(match[6]);
      const completionReason = match[7];
      if (targetId === observationFocusEvidence.targetId &&
          zoomGestures >= observationFocusEvidence.minimumZoomGestures &&
          automaticPoseWrites === 0 && controlReturned && cardRequested === 0 &&
          completionReason === observationFocusEvidence.completionReason) {
        focusMatched = true;
        break;
      }
    }
    if (!focusMatched) {
      console.error('运行证据失败：F-040 未证明主角归属、真实 pinch、零自动姿态写入、自然归还控制且未提前请求观察卡。');
      process.exit(1);
    }
    console.log(`观察聚焦证据通过：${observationFocusEvidence.targetId} 主角归属、` +
      `pinch 不少于 ${observationFocusEvidence.minimumZoomGestures} 次、自然归还控制、零自动姿态写入且未请求观察卡。`);
  }
  const observationCardEvidence = runtime.observationCardEvidence;
  if (observationCardEvidence) {
    const presentationRegex = new RegExp(observationCardEvidence.presentationPattern, 'g');
    const presentedCardIds = new Set();
    let presented = false;
    let presentationMatch;
    while ((presentationMatch = presentationRegex.exec(log)) !== null) {
      const targetId = presentationMatch[1];
      const cardId = presentationMatch[3];
      const nameVisible = Number(presentationMatch[4]);
      const environmentVisible = Number(presentationMatch[5]);
      const featureVisible = Number(presentationMatch[6]);
      const scienceEntryVisible = Number(presentationMatch[7]);
      const questionEntryVisible = Number(presentationMatch[8]);
      const unobscured = presentationMatch[9] === 'true';
      if (targetId === observationCardEvidence.targetId && nameVisible === 1 && environmentVisible === 1 &&
          featureVisible === 1 && scienceEntryVisible === 1 && questionEntryVisible === 1 && unobscured) {
        presented = true;
        presentedCardIds.add(cardId);
      }
    }
    if (!presented) {
      console.error('运行证据失败：F-041 未证明名称、环境、特征、两个入口与主体无遮挡同时成立。');
      process.exit(1);
    }

    const dismissalRegex = new RegExp(observationCardEvidence.dismissalPattern, 'g');
    const dismissalKinds = new Set();
    let validDismissalCount = 0;
    let dismissalMatch;
    while ((dismissalMatch = dismissalRegex.exec(log)) !== null) {
      const targetId = dismissalMatch[1];
      const cardId = dismissalMatch[2];
      const dismissal = dismissalMatch[3];
      const viewBefore = Number(dismissalMatch[4]);
      const viewAfter = Number(dismissalMatch[5]);
      const stillVisible = dismissalMatch[6] === 'true';
      if (targetId === observationCardEvidence.targetId && presentedCardIds.has(cardId) &&
          viewBefore === viewAfter && !stillVisible) {
        validDismissalCount += 1;
        dismissalKinds.add(dismissal);
      }
    }
    if (validDismissalCount < observationCardEvidence.minimumDismissals ||
        !dismissalKinds.has('blank-tap') || !dismissalKinds.has('swipe-down')) {
      console.error('运行证据失败：F-041 未证明空白点按与下滑均能原处收起观察卡。');
      process.exit(1);
    }
    console.log(`观察卡证据通过：${observationCardEvidence.targetId} 已显示轻量内容和两个入口，` +
      `${validDismissalCount} 次原处收起覆盖空白点按与下滑。`);
  }
  const scienceSheetEvidence = runtime.scienceSheetEvidence;
  if (scienceSheetEvidence) {
    const presentationRegex = new RegExp(scienceSheetEvidence.presentationPattern, 'g');
    const presentedSheets = new Map();
    let presentationMatch;
    while ((presentationMatch = presentationRegex.exec(log)) !== null) {
      const targetId = presentationMatch[1];
      const cardId = presentationMatch[2];
      const sheetId = presentationMatch[3];
      const contentId = presentationMatch[4];
      const scientificNameVisible = Number(presentationMatch[5]);
      const typicalDepthVisible = Number(presentationMatch[6]);
      const sourceVisible = Number(presentationMatch[7]);
      const updatedAtVisible = Number(presentationMatch[8]);
      const reviewStatus = presentationMatch[9];
      const editorialContextVisible = Number(presentationMatch[10]);
      const cardVisible = presentationMatch[11] === 'true';
      const sheetVisible = presentationMatch[12] === 'true';
      const userViewRevision = Number(presentationMatch[13]);
      if (targetId === scienceSheetEvidence.targetId && contentId === scienceSheetEvidence.contentId &&
          scientificNameVisible === 1 && typicalDepthVisible === 1 && sourceVisible === 1 &&
          updatedAtVisible === 1 && reviewStatus === scienceSheetEvidence.reviewStatus &&
          editorialContextVisible === 1 && cardVisible && sheetVisible &&
          Number.isInteger(userViewRevision) && userViewRevision >= 0) {
        presentedSheets.set(sheetId, { cardId, userViewRevision });
      }
    }
    if (presentedSheets.size === 0) {
      console.error('运行证据失败：F-042 未证明学名、典型深度、出处、更新时间、审核状态与策展边界同时可见。');
      process.exit(1);
    }

    const sourceRegex = new RegExp(scienceSheetEvidence.sourcePattern, 'g');
    const sourceRequestedSheets = new Set();
    let sourceMatch;
    while ((sourceMatch = sourceRegex.exec(log)) !== null) {
      const targetId = sourceMatch[1];
      const cardId = sourceMatch[2];
      const sheetId = sourceMatch[3];
      const sourceId = sourceMatch[4];
      const sourceUrl = sourceMatch[5];
      const presentation = presentedSheets.get(sheetId);
      if (targetId === scienceSheetEvidence.targetId && sourceId === scienceSheetEvidence.sourceId &&
          sourceUrl === scienceSheetEvidence.sourceUrl && presentation?.cardId === cardId) {
        sourceRequestedSheets.add(sheetId);
      }
    }
    if (sourceRequestedSheets.size === 0) {
      console.error('运行证据失败：F-042 未证明已呈现资料的可查看出处链接。');
      process.exit(1);
    }

    const dismissalRegex = new RegExp(scienceSheetEvidence.dismissalPattern, 'g');
    let returnedToCard = false;
    let dismissalMatch;
    while ((dismissalMatch = dismissalRegex.exec(log)) !== null) {
      const targetId = dismissalMatch[1];
      const cardId = dismissalMatch[2];
      const sheetId = dismissalMatch[3];
      const viewBefore = Number(dismissalMatch[4]);
      const viewAfter = Number(dismissalMatch[5]);
      const cardVisible = dismissalMatch[6] === 'true';
      const sheetVisible = dismissalMatch[7] === 'true';
      const presentation = presentedSheets.get(sheetId);
      if (targetId === scienceSheetEvidence.targetId && sourceRequestedSheets.has(sheetId) &&
          presentation?.cardId === cardId && presentation.userViewRevision === viewBefore &&
          viewBefore === viewAfter && cardVisible && !sheetVisible) {
        returnedToCard = true;
        break;
      }
    }
    if (!returnedToCard) {
      console.error('运行证据失败：F-042 未证明关闭科学资料后回到同一观察卡且观察位置不变。');
      process.exit(1);
    }
    console.log(`科学展开证据通过：${scienceSheetEvidence.contentId} 已展示可追溯事实、` +
      `离线出处链接，并在同一观察版本返回原卡。`);
  }
} else if ((runtime.rangeProbes ?? []).length > 0) {
  console.error('运行证据失败：范围探针需要 hilog。');
  process.exit(1);
}

console.log(`运行证据契约通过：${featureId}`);
