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
  const arrivalEvidence = runtime.arrivalEvidence;
  if (arrivalEvidence) {
    const readyRegex = new RegExp(arrivalEvidence.readyPattern, 'g');
    let readyMatched = false;
    let readyMatch;
    while ((readyMatch = readyRegex.exec(log)) !== null) {
      const quietSpecies = Number(readyMatch[1]);
      const cameraWrites = Number(readyMatch[2]);
      const automaticSelections = Number(readyMatch[3]);
      if (quietSpecies <= arrivalEvidence.maximumQuietVisibleSpecies &&
          cameraWrites === 0 && automaticSelections === 0) {
        readyMatched = true;
        break;
      }
    }
    if (!readyMatched) {
      console.error('运行证据失败：F-031 未证明初始留白仅保留受限生态且未接管用户。');
      process.exit(1);
    }

    const settledRegex = new RegExp(arrivalEvidence.settledPattern, 'g');
    let settledMatched = false;
    let settledMatch;
    while ((settledMatch = settledRegex.exec(log)) !== null) {
      const elapsedMs = Number(settledMatch[1]);
      const visibleSpecies = Number(settledMatch[2]);
      const visibleIndividuals = Number(settledMatch[3]);
      const habitatSubjects = Number(settledMatch[4]);
      const cameraWrites = Number(settledMatch[5]);
      const automaticSelections = Number(settledMatch[6]);
      const heroRouteWrites = Number(settledMatch[7]);
      if (elapsedMs >= arrivalEvidence.minimumElapsedMs &&
          visibleSpecies >= arrivalEvidence.minimumVisibleSpecies &&
          visibleIndividuals >= arrivalEvidence.minimumVisibleIndividuals &&
          habitatSubjects >= arrivalEvidence.minimumHabitatSubjects &&
          cameraWrites === 0 && automaticSelections === 0 && heroRouteWrites === 0) {
        settledMatched = true;
        break;
      }
    }
    if (!settledMatched) {
      console.error('运行证据失败：F-031 未证明真实三维生态已按节奏汇入且保持用户控制。');
      process.exit(1);
    }
    console.log(`光之浅海到达证据通过：初始留白受限，至少 ${arrivalEvidence.minimumVisibleSpecies} 种/` +
      `${arrivalEvidence.minimumVisibleIndividuals} 个真实生物与 ${arrivalEvidence.minimumHabitatSubjects} 个栖息地对象完成汇入，` +
      '且无相机、自动选择或主角路线写入。');
  }
  const twilightEvidence = runtime.twilightEvidence;
  if (twilightEvidence) {
    const entryRegex = new RegExp(twilightEvidence.entryPattern, 'g');
    let entryMatched = false;
    let entryMatch;
    while ((entryMatch = entryRegex.exec(log)) !== null) {
      const verticalDistancePx = Number(entryMatch[1]);
      const horizontalDistancePx = Number(entryMatch[2]);
      if (verticalDistancePx >= twilightEvidence.minimumEntryVerticalDistancePx &&
          horizontalDistancePx >= 0 &&
          horizontalDistancePx <= verticalDistancePx * twilightEvidence.maximumEntryHorizontalRatio) {
        entryMatched = true;
        break;
      }
    }
    if (!entryMatched) {
      console.error('运行证据失败：F-032 未证明第二次主动下潜满足近似垂直的入口合同。');
      process.exit(1);
    }

    const readyRegex = new RegExp(twilightEvidence.readyPattern, 'g');
    let readyMatched = false;
    let readyMatch;
    while ((readyMatch = readyRegex.exec(log)) !== null) {
      const durationMs = Number(readyMatch[1]);
      const cameraWrites = Number(readyMatch[2]);
      const automaticSelections = Number(readyMatch[3]);
      if (durationMs >= twilightEvidence.minimumElapsedMs &&
          cameraWrites === 0 && automaticSelections === 0) {
        readyMatched = true;
        break;
      }
    }
    if (!readyMatched) {
      console.error('运行证据失败：F-032 未证明真实三维生命流就绪且没有接管用户。');
      process.exit(1);
    }

    const startedRegex = new RegExp(twilightEvidence.startedPattern, 'g');
    let startedMatched = false;
    let startedMatch;
    while ((startedMatch = startedRegex.exec(log)) !== null) {
      const durationMs = Number(startedMatch[1]);
      const cameraWrites = Number(startedMatch[2]);
      const automaticSelections = Number(startedMatch[3]);
      if (durationMs >= twilightEvidence.minimumElapsedMs &&
          cameraWrites === 0 && automaticSelections === 0) {
        startedMatched = true;
        break;
      }
    }
    if (!startedMatched) {
      console.error('运行证据失败：F-032 未证明余光消退由用户主动下潜开始且没有接管用户。');
      process.exit(1);
    }

    const settledRegex = new RegExp(twilightEvidence.settledPattern, 'g');
    let settledMatched = false;
    let settledMatch;
    while ((settledMatch = settledRegex.exec(log)) !== null) {
      const elapsedMs = Number(settledMatch[1]);
      const visibleSpecies = Number(settledMatch[2]);
      const visibleIndividuals = Number(settledMatch[3]);
      const lifeStreamSubjects = Number(settledMatch[4]);
      const cameraWrites = Number(settledMatch[5]);
      const automaticSelections = Number(settledMatch[6]);
      const heroRouteWrites = Number(settledMatch[7]);
      if (elapsedMs >= twilightEvidence.minimumElapsedMs &&
          visibleSpecies >= twilightEvidence.minimumVisibleSpecies &&
          visibleIndividuals >= twilightEvidence.minimumVisibleIndividuals &&
          lifeStreamSubjects >= twilightEvidence.minimumLifeStreamSubjects &&
          cameraWrites === 0 && automaticSelections === 0 && heroRouteWrites === 0) {
        settledMatched = true;
        break;
      }
    }
    if (!settledMatched) {
      console.error('运行证据失败：F-032 未证明半透明生命流按节奏稳定进入，或仍存在强制控制。');
      process.exit(1);
    }
    console.log(`暮光漂流证据通过：第二次主动下潜进入，至少 ${twilightEvidence.minimumVisibleSpecies} 种/` +
      `${twilightEvidence.minimumVisibleIndividuals} 个生命体与 ${twilightEvidence.minimumLifeStreamSubjects} 个生命流对象稳定可见，` +
      '且无相机、自动选择或主角路线写入。');
  }
  const midnightEvidence = runtime.midnightEvidence;
  if (midnightEvidence) {
    const entryRegex = new RegExp(midnightEvidence.entryPattern, 'g');
    let entryMatched = false;
    let entryMatch;
    while ((entryMatch = entryRegex.exec(log)) !== null) {
      const verticalDistancePx = Number(entryMatch[1]);
      const horizontalDistancePx = Number(entryMatch[2]);
      if (verticalDistancePx >= midnightEvidence.minimumEntryVerticalDistancePx &&
          horizontalDistancePx >= 0 &&
          horizontalDistancePx <= verticalDistancePx * midnightEvidence.maximumEntryHorizontalRatio) {
        entryMatched = true;
        break;
      }
    }
    if (!entryMatched) {
      console.error('运行证据失败：F-033 未证明第三次主动下潜满足近似垂直的入口合同。');
      process.exit(1);
    }

    const readyRegex = new RegExp(midnightEvidence.readyPattern, 'g');
    let readyMatched = false;
    let readyMatch;
    while ((readyMatch = readyRegex.exec(log)) !== null) {
      const durationMs = Number(readyMatch[1]);
      const cameraWrites = Number(readyMatch[2]);
      const automaticSelections = Number(readyMatch[3]);
      if (durationMs >= midnightEvidence.minimumElapsedMs &&
          cameraWrites === 0 && automaticSelections === 0) {
        readyMatched = true;
        break;
      }
    }
    if (!readyMatched) {
      console.error('运行证据失败：F-033 未证明近黑水体、骨骼 PBR 主角与发光生命已就绪且没有接管用户。');
      process.exit(1);
    }

    const descendingRegex = new RegExp(midnightEvidence.descendingPattern, 'g');
    let descendingMatched = false;
    let descendingMatch;
    while ((descendingMatch = descendingRegex.exec(log)) !== null) {
      const durationMs = Number(descendingMatch[1]);
      const cameraWrites = Number(descendingMatch[2]);
      const automaticSelections = Number(descendingMatch[3]);
      if (durationMs >= midnightEvidence.minimumElapsedMs &&
          cameraWrites === 0 && automaticSelections === 0) {
        descendingMatched = true;
        break;
      }
    }
    if (!descendingMatched) {
      console.error('运行证据失败：F-033 未证明午夜显现由第三次用户主动下潜开始且没有接管用户。');
      process.exit(1);
    }

    const settledRegex = new RegExp(midnightEvidence.settledPattern, 'g');
    let settledMatched = false;
    let settledMatch;
    while ((settledMatch = settledRegex.exec(log)) !== null) {
      const elapsedMs = Number(settledMatch[1]);
      const visibleSpecies = Number(settledMatch[2]);
      const visibleIndividuals = Number(settledMatch[3]);
      const bioluminescentSubjects = Number(settledMatch[4]);
      const cameraWrites = Number(settledMatch[5]);
      const automaticSelections = Number(settledMatch[6]);
      const heroRouteWrites = Number(settledMatch[7]);
      if (elapsedMs >= midnightEvidence.minimumElapsedMs &&
          visibleSpecies >= midnightEvidence.minimumVisibleSpecies &&
          visibleIndividuals >= midnightEvidence.minimumVisibleIndividuals &&
          bioluminescentSubjects >= midnightEvidence.minimumBioluminescentSubjects &&
          cameraWrites === 0 && automaticSelections === 0 && heroRouteWrites === 0) {
        settledMatched = true;
        break;
      }
    }
    if (!settledMatched) {
      console.error('运行证据失败：F-033 未证明近黑水体内的分层生物发光与真实生命对象已稳定进入，或仍存在强制控制。');
      process.exit(1);
    }
    console.log(`午夜流域证据通过：第三次主动下潜进入，至少 ${midnightEvidence.minimumVisibleSpecies} 种/` +
      `${midnightEvidence.minimumVisibleIndividuals} 个生命体与 ${midnightEvidence.minimumBioluminescentSubjects} 个发光对象稳定可见，` +
      '且无相机、自动选择或主角路线写入。');
  }
  const abyssalEvidence = runtime.abyssalEvidence;
  if (abyssalEvidence) {
    const entryRegex = new RegExp(abyssalEvidence.entryPattern, 'g');
    let entryMatched = false;
    let entryMatch;
    while ((entryMatch = entryRegex.exec(log)) !== null) {
      const verticalDistancePx = Number(entryMatch[1]);
      const horizontalDistancePx = Number(entryMatch[2]);
      if (verticalDistancePx >= abyssalEvidence.minimumEntryVerticalDistancePx &&
          horizontalDistancePx >= 0 &&
          horizontalDistancePx <= verticalDistancePx * abyssalEvidence.maximumEntryHorizontalRatio) {
        entryMatched = true;
        break;
      }
    }
    if (!entryMatched) {
      console.error('运行证据失败：F-034 未证明第四次主动下潜满足近似垂直的入口合同。');
      process.exit(1);
    }

    const readyRegex = new RegExp(abyssalEvidence.readyPattern, 'g');
    let readyMatched = false;
    let readyMatch;
    while ((readyMatch = readyRegex.exec(log)) !== null) {
      const durationMs = Number(readyMatch[1]);
      const cameraWrites = Number(readyMatch[2]);
      const automaticSelections = Number(readyMatch[3]);
      if (durationMs >= abyssalEvidence.minimumElapsedMs &&
          cameraWrites === 0 && automaticSelections === 0) {
        readyMatched = true;
        break;
      }
    }
    if (!readyMatched) {
      console.error('运行证据失败：F-034 未证明辽阔地形、极慢粒子与稀少生命已就绪且没有接管用户。');
      process.exit(1);
    }

    const descendingRegex = new RegExp(abyssalEvidence.descendingPattern, 'g');
    let descendingMatched = false;
    let descendingMatch;
    while ((descendingMatch = descendingRegex.exec(log)) !== null) {
      const durationMs = Number(descendingMatch[1]);
      const cameraWrites = Number(descendingMatch[2]);
      const automaticSelections = Number(descendingMatch[3]);
      if (durationMs >= abyssalEvidence.minimumElapsedMs &&
          cameraWrites === 0 && automaticSelections === 0) {
        descendingMatched = true;
        break;
      }
    }
    if (!descendingMatched) {
      console.error('运行证据失败：F-034 未证明深渊静域由第四次用户主动下潜开始且没有接管用户。');
      process.exit(1);
    }

    const settledRegex = new RegExp(abyssalEvidence.settledPattern, 'g');
    let settledMatched = false;
    let settledMatch;
    while ((settledMatch = settledRegex.exec(log)) !== null) {
      const elapsedMs = Number(settledMatch[1]);
      const visibleSpecies = Number(settledMatch[2]);
      const visibleIndividuals = Number(settledMatch[3]);
      const terrainSubjects = Number(settledMatch[4]);
      const cameraWrites = Number(settledMatch[5]);
      const automaticSelections = Number(settledMatch[6]);
      const heroRouteWrites = Number(settledMatch[7]);
      if (elapsedMs >= abyssalEvidence.minimumElapsedMs &&
          visibleSpecies >= abyssalEvidence.minimumVisibleSpecies &&
          visibleIndividuals >= abyssalEvidence.minimumVisibleIndividuals &&
          terrainSubjects >= abyssalEvidence.minimumTerrainSubjects &&
          cameraWrites === 0 && automaticSelections === 0 && heroRouteWrites === 0) {
        settledMatched = true;
        break;
      }
    }
    if (!settledMatched) {
      console.error('运行证据失败：F-034 未证明辽阔地形、极慢粒子与少量独特生命已稳定进入，或仍存在强制控制。');
      process.exit(1);
    }
    console.log(`深渊静域证据通过：第四次主动下潜进入，至少 ${abyssalEvidence.minimumVisibleSpecies} 种/` +
      `${abyssalEvidence.minimumVisibleIndividuals} 个生命体与 ${abyssalEvidence.minimumTerrainSubjects} 个地形对象稳定可见，` +
      '且无相机、自动选择或主角路线写入。');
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
  const contextualQaSpikeEvidence = runtime.contextualQaSpikeEvidence;
  if (contextualQaSpikeEvidence) {
    const platformRegex = new RegExp(contextualQaSpikeEvidence.platformPattern, 'g');
    let platformMatch;
    let verifiedProbe = false;
    while ((platformMatch = platformRegex.exec(log)) !== null) {
      const naturalLanguage = platformMatch[1] === 'true';
      const localChatModel = platformMatch[2] === 'true';
      const cannLlmEngine = platformMatch[3] === 'true';
      const generateAiLlm = platformMatch[4] === 'true';
      const initialized = platformMatch[5] === 'true';
      const questionSegments = Number(platformMatch[6]);
      const firstFollowupSegments = Number(platformMatch[7]);
      const secondFollowupSegments = Number(platformMatch[8]);
      const elapsedMs = Number(platformMatch[9]);
      const failure = platformMatch[10];
      if (naturalLanguage && initialized && failure === 'none' &&
          questionSegments >= contextualQaSpikeEvidence.minimumQuestionSegments &&
          firstFollowupSegments >= contextualQaSpikeEvidence.minimumFollowupSegments &&
          secondFollowupSegments >= contextualQaSpikeEvidence.minimumFollowupSegments &&
          Number.isFinite(elapsedMs) && elapsedMs >= 0) {
        console.log(`F-050 平台基线：中文自由文本与两次追问输入已由系统 NLP 实机处理（${elapsedMs} ms）；` +
          `LocalChatModel=${localChatModel}、CANN LLMEngine=${cannLlmEngine}、GenerateAI.LLM=${generateAiLlm}。`);
        console.log('该结果只证明公开系统能力边界，不等于离线自由问答已通过；仍须真实生成模型完成 AC-01。');
        verifiedProbe = true;
        break;
      }
    }
    if (!verifiedProbe) {
      console.error('运行证据失败：F-050 未取得系统 NLP 的中文问题与两次追问输入基线；不得据此声称端侧自由问答可用。');
      process.exit(1);
    }

    const copyRegex = new RegExp(contextualQaSpikeEvidence.copyPattern, 'g');
    let copiedModel = false;
    let copyMatch;
    while ((copyMatch = copyRegex.exec(log)) !== null) {
      const objectId = copyMatch[1];
      const rawfile = copyMatch[2];
      const bytes = Number(copyMatch[3]);
      const elapsedMs = Number(copyMatch[4]);
      if (objectId === contextualQaSpikeEvidence.targetContentId &&
          rawfile === contextualQaSpikeEvidence.modelRawfile &&
          bytes === contextualQaSpikeEvidence.modelBytes &&
          Number.isFinite(elapsedMs) && elapsedMs >= 0) {
        copiedModel = true;
        break;
      }
    }
    if (!copiedModel) {
      console.error('运行证据失败：F-050 未证明已从签名 HAP 的精确 rawfile 区间复制经审计的 GGUF 模型。');
      process.exit(1);
    }

    const turnRegex = new RegExp(contextualQaSpikeEvidence.turnPattern, 'g');
    const turns = new Map();
    let turnMatch;
    while ((turnMatch = turnRegex.exec(log)) !== null) {
      const objectId = turnMatch[1];
      const turn = Number(turnMatch[2]);
      const contextMessages = Number(turnMatch[3]);
      const answerChars = Number(turnMatch[4]);
      const promptTokens = Number(turnMatch[5]);
      const generatedTokens = Number(turnMatch[6]);
      const elapsedMs = Number(turnMatch[7]);
      const modelLoadMs = Number(turnMatch[8]);
      const rssBeforeBytes = Number(turnMatch[9]);
      const rssAfterBytes = Number(turnMatch[10]);
      const failure = turnMatch[11];
      if (objectId === contextualQaSpikeEvidence.targetContentId && Number.isInteger(turn) && turn > 0 &&
          Number.isInteger(contextMessages) && Number.isInteger(answerChars) && Number.isInteger(promptTokens) &&
          Number.isInteger(generatedTokens) && Number.isFinite(elapsedMs) && elapsedMs >= 0 &&
          Number.isFinite(modelLoadMs) && modelLoadMs >= 0 && Number.isFinite(rssBeforeBytes) && rssBeforeBytes >= 0 &&
          Number.isFinite(rssAfterBytes) && rssAfterBytes >= 0 && failure === 'none') {
        turns.set(turn, { contextMessages, answerChars, promptTokens, generatedTokens, elapsedMs, modelLoadMs,
          rssBeforeBytes, rssAfterBytes });
      }
    }

    let previousPromptTokens = 0;
    for (let turn = 1; turn <= contextualQaSpikeEvidence.minimumTurns; turn += 1) {
      const evidence = turns.get(turn);
      if (!evidence || evidence.contextMessages !== turn * 2 ||
          evidence.answerChars < contextualQaSpikeEvidence.minimumAnswerCharacters || evidence.promptTokens <= 0 ||
          evidence.generatedTokens <= 0 || evidence.promptTokens <= previousPromptTokens ||
          (turn === 1 && evidence.modelLoadMs <= 0)) {
        console.error(`运行证据失败：F-050 第 ${turn} 轮未证明真实模型生成、同对象追问上下文或可审计的首轮模型装载。`);
        process.exit(1);
      }
      previousPromptTokens = evidence.promptTokens;
    }
    console.log(`F-050 本地生成证据通过：已复制 ${contextualQaSpikeEvidence.modelBytes} 字节 GGUF，` +
      `${contextualQaSpikeEvidence.minimumTurns} 轮回答均来自连续上下文；延迟与 RSS 已记录。`);
  }
} else if ((runtime.rangeProbes ?? []).length > 0) {
  console.error('运行证据失败：范围探针需要 hilog。');
  process.exit(1);
}

console.log(`运行证据契约通过：${featureId}`);
