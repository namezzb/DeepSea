import {
  AbyssalStillnessPhase,
  AbyssalStillnessProgram,
  ABYSSAL_STILLNESS_VERSION
} from '../../domain/AbyssalStillness';

export const ABYSSAL_STILLNESS_RENDERER_PROTOCOL_VERSION: number = 1;

export interface AbyssalStillnessRendererEvent {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  programId: string;
  phase: AbyssalStillnessPhase;
  transitionDurationMs: number;
  visibleSpeciesCount: number;
  visibleIndividualCount: number;
  terrainSubjectCount: number;
  cameraWriteCount: number;
  automaticSelectionCount: number;
  heroRouteWriteCount: number;
}

export interface AbyssalStillnessRenderer {
  configure(program: AbyssalStillnessProgram): Promise<AbyssalStillnessRendererEvent>;
  begin(program: AbyssalStillnessProgram): Promise<AbyssalStillnessRendererEvent>;
}

export interface AbyssalStillnessRuntimeEvent {
  version: number;
  type: 'abyssal-stillness-ready' | 'abyssal-stillness-descending' | 'abyssal-stillness-settled';
  eventId: string;
  sceneId: string;
  programId: string;
  phase: AbyssalStillnessPhase;
  elapsedMs: number;
  transitionDurationMs: number;
  visibleSpeciesCount: number;
  visibleIndividualCount: number;
  terrainSubjectCount: number;
  cameraWriteCount: number;
  automaticSelectionCount: number;
  heroRouteWriteCount: number;
}

function hasStableId(value: string): boolean {
  return /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(value);
}

function hasNonNegativeInteger(value: number): boolean {
  return Number.isInteger(value) && value >= 0;
}

function validateMetrics(event: AbyssalStillnessRendererEvent | AbyssalStillnessRuntimeEvent): void {
  if (!hasNonNegativeInteger(event.transitionDurationMs) || !hasNonNegativeInteger(event.visibleSpeciesCount) ||
      !hasNonNegativeInteger(event.visibleIndividualCount) || !hasNonNegativeInteger(event.terrainSubjectCount) ||
      event.cameraWriteCount !== 0 || event.automaticSelectionCount !== 0 || event.heroRouteWriteCount !== 0) {
    throw new Error('深渊静域渲染器没有证明稀疏生命与辽阔地形，或尝试接管用户。');
  }
}

export function validateAbyssalStillnessRendererEvent(event: AbyssalStillnessRendererEvent): void {
  if (event.version !== ABYSSAL_STILLNESS_RENDERER_PROTOCOL_VERSION || typeof event.type !== 'string' ||
      event.type.length === 0 || typeof event.requestId !== 'string' || event.requestId.length === 0 ||
      !hasStableId(event.sceneId) || !hasStableId(event.programId) ||
      (event.phase !== 'ready' && event.phase !== 'descending' && event.phase !== 'settled')) {
    throw new Error('深渊静域渲染器响应缺少版本化身份或阶段。');
  }
  validateMetrics(event);
}

export function validateAbyssalStillnessConfigured(
  program: AbyssalStillnessProgram,
  event: AbyssalStillnessRendererEvent
): void {
  validateAbyssalStillnessRendererEvent(event);
  if (program.version !== ABYSSAL_STILLNESS_VERSION || event.type !== 'abyssal-stillness-configured' ||
      event.sceneId !== program.sceneId || event.programId !== program.id || event.phase !== 'ready' ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('渲染器没有确认深渊静域的真实三维地形与稀疏生命已就绪。');
  }
}

export function validateAbyssalStillnessDescending(
  program: AbyssalStillnessProgram,
  event: AbyssalStillnessRendererEvent
): void {
  validateAbyssalStillnessRendererEvent(event);
  if (event.type !== 'abyssal-stillness-descending' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'descending' ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('渲染器没有开始深渊静域的克制抵达。');
  }
}

function parseRuntimeEnvelope(payload: string): Object | null {
  try {
    let decoded: Object = JSON.parse(payload) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    return decoded;
  } catch (_error) {
    return null;
  }
}

export function decodeAbyssalStillnessRuntimeEvent(payload: string): AbyssalStillnessRuntimeEvent | null {
  const decoded: Object | null = parseRuntimeEnvelope(payload);
  if (decoded === null) return null;
  const event: AbyssalStillnessRuntimeEvent = decoded as AbyssalStillnessRuntimeEvent;
  if (event.version !== ABYSSAL_STILLNESS_RENDERER_PROTOCOL_VERSION ||
      (event.type !== 'abyssal-stillness-ready' && event.type !== 'abyssal-stillness-descending' &&
        event.type !== 'abyssal-stillness-settled')) {
    return null;
  }
  if (!hasStableId(event.eventId) || !hasStableId(event.sceneId) || !hasStableId(event.programId) ||
      !hasNonNegativeInteger(event.elapsedMs) ||
      (event.phase !== 'ready' && event.phase !== 'descending' && event.phase !== 'settled')) {
    throw new Error('深渊静域渲染器主动事件缺少稳定身份或阶段。');
  }
  validateMetrics(event);
  return event;
}

export function validateAbyssalStillnessRuntimeReady(
  program: AbyssalStillnessProgram,
  event: AbyssalStillnessRuntimeEvent
): void {
  if (event.type !== 'abyssal-stillness-ready' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'ready' || event.elapsedMs !== 0 ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('深渊静域没有在真实三维地形和稀疏生命就绪后报告 ready。');
  }
}

export function validateAbyssalStillnessRuntimeDescending(
  program: AbyssalStillnessProgram,
  event: AbyssalStillnessRuntimeEvent
): void {
  if (event.type !== 'abyssal-stillness-descending' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'descending' || event.elapsedMs !== 0 ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('深渊静域没有在用户主动下潜后开始。');
  }
}

export function validateAbyssalStillnessSettled(
  program: AbyssalStillnessProgram,
  event: AbyssalStillnessRuntimeEvent
): void {
  if (event.type !== 'abyssal-stillness-settled' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'settled' ||
      event.transitionDurationMs !== program.transitionDurationMs || event.elapsedMs < program.transitionDurationMs ||
      event.visibleSpeciesCount < program.minimumSettledVisibleSpecies ||
      event.visibleIndividualCount < program.minimumSettledVisibleIndividuals ||
      event.terrainSubjectCount < program.minimumSettledTerrainSubjects) {
    throw new Error('深渊静域没有证明辽阔地形、极慢粒子与少量生命已完整进入。');
  }
}
