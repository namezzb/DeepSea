const ECOLOGY_VERSION = 1;
const LAYER_KINDS = ['distant-life', 'controlled-school', 'hero-life', 'scene-direction'];
const DIRECTIVE_KINDS = [
  'vary-routes',
  'present-nearby-life',
  'limited-attention-avoidance',
  'shift-light'
];
const MINIMUM_VISIBLE_FRAMES = 12;
const MINIMUM_PRESENTATION_SECONDS = 1.1;

function hasStableId(value) {
  return typeof value === 'string' && /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(value);
}

function knownTargetIds(sceneContract) {
  return new Set([
    ...(sceneContract?.objects ?? []).map((sceneObject) => sceneObject.id),
    ...(sceneContract?.phenomena ?? []).map((phenomenon) => phenomenon.id)
  ]);
}

function routeVariantId(sceneId, directive) {
  return `${sceneId}.route.visit-${directive.visitOrdinal}.seed-${directive.variantSeed}`;
}

function validateProgram(program, sceneContract) {
  if (!program || program.version !== ECOLOGY_VERSION || !hasStableId(program.id) ||
      program.sceneId !== sceneContract?.id || !Array.isArray(program.layers) || !Array.isArray(program.cues)) {
    throw new Error('生态程序版本、场景或层级声明无效。');
  }
  const layerKinds = program.layers.map((layer) => layer.kind);
  if (program.layers.length !== LAYER_KINDS.length || new Set(layerKinds).size !== LAYER_KINDS.length ||
      !LAYER_KINDS.every((kind) => layerKinds.includes(kind))) {
    throw new Error('生态程序没有完整声明远景、群游、主角和场景调度四层。');
  }
  const targetIds = knownTargetIds(sceneContract);
  program.layers.forEach((layer) => {
    if (!hasStableId(layer.id) || !LAYER_KINDS.includes(layer.kind) ||
        (layer.kind !== 'scene-direction' && !targetIds.has(layer.targetObjectId)) ||
        (layer.kind === 'scene-direction' && layer.targetObjectId !== '')) {
      throw new Error('生态层引用了未知目标或越过了场景调度边界。');
    }
  });
  program.cues.forEach((cue) => {
    if (!hasStableId(cue.id) || !DIRECTIVE_KINDS.includes(cue.directive) ||
        !['entry', 'dwell', 'attention', 'revisit'].includes(cue.signal) ||
        !Number.isFinite(cue.strength) || cue.strength <= 0 || cue.strength > 1 ||
        !Number.isInteger(cue.variantSeed)) {
      throw new Error('生态 cue 不满足有限、可追踪的调度契约。');
    }
    if (cue.directive === 'shift-light') {
      if (cue.targetObjectId !== '') throw new Error('光影调度不得伪装为对象或相机命令。');
    } else if (!targetIds.has(cue.targetObjectId)) {
      throw new Error('生态 cue 引用了当前场景不存在的目标。');
    }
  });
}

function validateDirective(directive, program, sceneContract) {
  if (!directive || directive.version !== ECOLOGY_VERSION || directive.programId !== program?.id ||
      directive.sceneId !== sceneContract?.id || !hasStableId(directive.id) || !hasStableId(directive.visitId) ||
      !Number.isInteger(directive.visitOrdinal) || directive.visitOrdinal < 1 ||
      !DIRECTIVE_KINDS.includes(directive.kind) || !Number.isFinite(directive.strength) ||
      directive.strength <= 0 || directive.strength > 1 || !Number.isInteger(directive.variantSeed)) {
    throw new Error('生态指令缺少版本化身份或越过有限调度边界。');
  }
  const targets = knownTargetIds(sceneContract);
  if (directive.kind === 'shift-light') {
    if (directive.targetObjectId !== '') throw new Error('光影指令不得引用对象。');
  } else if (!targets.has(directive.targetObjectId)) {
    throw new Error('生态指令引用了未知场景对象。');
  }
  if (directive.kind === 'limited-attention-avoidance' && !hasStableId(directive.attentionObjectId)) {
    throw new Error('有限避让缺少用户主动注意力对象。');
  }
  if (directive.kind !== 'limited-attention-avoidance' && directive.attentionObjectId !== '') {
    throw new Error('非注意力指令不得携带对象来伪造自动聚焦。');
  }
}

/**
 * Renderer-local director: 消费产品层的稳定 DTO，并把它们映射到现有真实生物与栖息地。
 * 它没有相机写入入口，也不会自动选择热点或修改鲨鱼路线/比例。
 */
export function createLayeredEcologyDirector({
  speciesSystem,
  habitat,
  sceneContract,
  eventReporter,
  readObserverState
}) {
  let program = null;
  let activeVisit = null;
  let pendingPresentation = null;
  let presentationCount = 0;
  let activityReportedForVisit = '';
  let lastDirectiveId = '';
  const appliedDirectives = [];
  const guards = {
    cameraWriteCount: 0,
    automaticSelectionCount: 0,
    heroRouteWriteCount: 0
  };

  function objectFor(targetObjectId) {
    return sceneContract.objects.find((sceneObject) => sceneObject.id === targetObjectId) ?? null;
  }

  function publish(type, payload) {
    eventReporter({
      version: ECOLOGY_VERSION,
      type,
      eventId: `${sceneContract.id}.ecology.${type}.${Date.now()}.${presentationCount + 1}`,
      sceneId: sceneContract.id,
      programId: program?.id ?? '',
      ...payload
    });
  }

  function apply(directive) {
    validateDirective(directive, program, sceneContract);
    activeVisit = { id: directive.visitId, ordinal: directive.visitOrdinal };
    const variantId = routeVariantId(sceneContract.id, directive);
    let appliedEntityCount = 0;
    if (directive.kind === 'shift-light') {
      habitat.applyEcologyDirective({
        kind: directive.kind,
        strength: directive.strength,
        variantSeed: directive.variantSeed,
        directiveId: directive.id
      });
    } else {
      const sceneObject = objectFor(directive.targetObjectId);
      if (!sceneObject?.speciesId) throw new Error('生态对象未映射到当前离线物种目录。');
      const result = speciesSystem.applyEcologyDirective({
        kind: directive.kind,
        speciesId: sceneObject.speciesId,
        strength: directive.strength,
        variantSeed: directive.variantSeed,
        directiveId: directive.id
      });
      appliedEntityCount = result.appliedEntityCount;
      guards.heroRouteWriteCount += result.heroRouteWriteCount;
    }
    lastDirectiveId = directive.id;
    appliedDirectives.push({
      id: directive.id,
      kind: directive.kind,
      targetObjectId: directive.targetObjectId,
      visitOrdinal: directive.visitOrdinal,
      routeVariantId: variantId,
      appliedEntityCount
    });
    if (appliedDirectives.length > 12) appliedDirectives.shift();
    if (directive.kind === 'present-nearby-life') {
      const target = objectFor(directive.targetObjectId);
      const observer = readObserverState();
      pendingPresentation = {
        directiveId: directive.id,
        targetObjectId: directive.targetObjectId,
        speciesId: target?.speciesId ?? '',
        routeVariantId: variantId,
        startedAt: null,
        visibleFrameCount: 0,
        userViewRevision: observer.userViewRevision,
        selectionCount: observer.selectionCount
      };
    }
    return {
      routeVariantId: directive.kind === 'vary-routes' ? variantId : '',
      visibleFrameCount: 0,
      cameraWriteCount: guards.cameraWriteCount,
      automaticSelectionCount: guards.automaticSelectionCount,
      heroRouteWriteCount: guards.heroRouteWriteCount
    };
  }

  return {
    configure(nextProgram) {
      validateProgram(nextProgram, sceneContract);
      program = nextProgram;
      return { layerKinds: LAYER_KINDS };
    },
    apply,
    recordUserViewActivity(userViewRevision) {
      if (!program || !activeVisit || activityReportedForVisit === activeVisit.id ||
          !Number.isInteger(userViewRevision) || userViewRevision < 1) {
        return null;
      }
      activityReportedForVisit = activeVisit.id;
      return {
        version: ECOLOGY_VERSION,
        type: 'ecology-view-revised',
        eventId: `${sceneContract.id}.ecology.view.${activeVisit.ordinal}.${userViewRevision}`,
        sceneId: sceneContract.id,
        programId: program.id,
        visitId: activeVisit.id,
        visitOrdinal: activeVisit.ordinal,
        userViewRevision
      };
    },
    update(time) {
      if (!pendingPresentation || !activeVisit) return;
      const presentation = pendingPresentation;
      if (presentation.startedAt === null) presentation.startedAt = time;
      const observer = readObserverState();
      if (observer.userViewRevision !== presentation.userViewRevision || observer.selectionCount !== presentation.selectionCount) {
        presentation.userViewRevision = observer.userViewRevision;
        presentation.selectionCount = observer.selectionCount;
        presentation.visibleFrameCount = 0;
        presentation.startedAt = time;
        return;
      }
      const visibleEntities = speciesSystem.visibleCountForSpecies(presentation.speciesId);
      presentation.visibleFrameCount = visibleEntities > 0 ? presentation.visibleFrameCount + 1 : 0;
      if (presentation.visibleFrameCount < MINIMUM_VISIBLE_FRAMES || time - presentation.startedAt < MINIMUM_PRESENTATION_SECONDS) {
        return;
      }
      presentationCount += 1;
      publish('ecology-presentation-offered', {
        visitId: activeVisit.id,
        visitOrdinal: activeVisit.ordinal,
        directiveId: presentation.directiveId,
        targetObjectId: presentation.targetObjectId,
        routeVariantId: presentation.routeVariantId,
        actualVisibility: true,
        visibleFrameCount: presentation.visibleFrameCount,
        userViewRevisionBefore: presentation.userViewRevision,
        userViewRevisionAfter: observer.userViewRevision,
        selectionCountBefore: presentation.selectionCount,
        selectionCountAfter: observer.selectionCount,
        cameraWriteCount: guards.cameraWriteCount,
        automaticSelectionCount: guards.automaticSelectionCount,
        heroRouteWriteCount: guards.heroRouteWriteCount,
        layerKinds: LAYER_KINDS
      });
      pendingPresentation = null;
    },
    report() {
      return {
        configured: program !== null,
        programId: program?.id ?? '',
        layerKinds: program ? LAYER_KINDS : [],
        visitId: activeVisit?.id ?? '',
        visitOrdinal: activeVisit?.ordinal ?? 0,
        pendingPresentation: pendingPresentation !== null,
        presentationCount,
        lastDirectiveId,
        appliedDirectives: [...appliedDirectives],
        cameraWriteCount: guards.cameraWriteCount,
        automaticSelectionCount: guards.automaticSelectionCount,
        heroRouteWriteCount: guards.heroRouteWriteCount,
        observerControlled: true,
        heroFramingPreserved: true
      };
    }
  };
}
