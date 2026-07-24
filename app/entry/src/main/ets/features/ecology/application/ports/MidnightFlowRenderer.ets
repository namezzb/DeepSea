import {
  MidnightFlowPhase,
  MidnightFlowProgram,
  MIDNIGHT_FLOW_VERSION
} from '../../domain/MidnightFlow';

export const MIDNIGHT_FLOW_RENDERER_PROTOCOL_VERSION: number = 1;

export interface MidnightFlowRendererEvent {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  programId: string;
  phase: MidnightFlowPhase;
  transitionDurationMs: number;
  visibleSpeciesCount: number;
  visibleIndividualCount: number;
  bioluminescentSubjectCount: number;
  cameraWriteCount: number;
  automaticSelectionCount: number;
  heroRouteWriteCount: number;
}

export interface MidnightFlowRenderer {
  configure(program: MidnightFlowProgram): Promise<MidnightFlowRendererEvent>;
  begin(program: MidnightFlowProgram): Promise<MidnightFlowRendererEvent>;
}

export interface MidnightFlowRuntimeEvent {
  version: number;
  type: 'midnight-flow-ready' | 'midnight-flow-descending' | 'midnight-flow-settled';
  eventId: string;
  sceneId: string;
  programId: string;
  phase: MidnightFlowPhase;
  elapsedMs: number;
  transitionDurationMs: number;
  visibleSpeciesCount: number;
  visibleIndividualCount: number;
  bioluminescentSubjectCount: number;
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

function validateMetrics(event: MidnightFlowRendererEvent | MidnightFlowRuntimeEvent): void {
  if (!hasNonNegativeInteger(event.transitionDurationMs) || !hasNonNegativeInteger(event.visibleSpeciesCount) ||
      !hasNonNegativeInteger(event.visibleIndividualCount) || !hasNonNegativeInteger(event.bioluminescentSubjectCount) ||
      event.cameraWriteCount !== 0 || event.automaticSelectionCount !== 0 || event.heroRouteWriteCount !== 0) {
    throw new Error('午夜流域渲染器没有证明真实分层发光，或尝试接管用户。');
  }
}

export function validateMidnightFlowRendererEvent(event: MidnightFlowRendererEvent): void {
  if (event.version !== MIDNIGHT_FLOW_RENDERER_PROTOCOL_VERSION || typeof event.type !== 'string' ||
      event.type.length === 0 || typeof event.requestId !== 'string' || event.requestId.length === 0 ||
      !hasStableId(event.sceneId) || !hasStableId(event.programId) ||
      (event.phase !== 'ready' && event.phase !== 'descending' && event.phase !== 'settled')) {
    throw new Error('午夜流域渲染器响应缺少版本化身份或阶段。');
  }
  validateMetrics(event);
}

export function validateMidnightFlowConfigured(
  program: MidnightFlowProgram,
  event: MidnightFlowRendererEvent
): void {
  validateMidnightFlowRendererEvent(event);
  if (program.version !== MIDNIGHT_FLOW_VERSION || event.type !== 'midnight-flow-configured' ||
      event.sceneId !== program.sceneId || event.programId !== program.id || event.phase !== 'ready' ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('渲染器没有确认午夜流域的真实三维水体与发光生命已就绪。');
  }
}

export function validateMidnightFlowDescending(
  program: MidnightFlowProgram,
  event: MidnightFlowRendererEvent
): void {
  validateMidnightFlowRendererEvent(event);
  if (event.type !== 'midnight-flow-descending' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'descending' ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('渲染器没有开始午夜流域的克制下潜。');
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

export function decodeMidnightFlowRuntimeEvent(payload: string): MidnightFlowRuntimeEvent | null {
  const decoded: Object | null = parseRuntimeEnvelope(payload);
  if (decoded === null) return null;
  const event: MidnightFlowRuntimeEvent = decoded as MidnightFlowRuntimeEvent;
  if (event.version !== MIDNIGHT_FLOW_RENDERER_PROTOCOL_VERSION ||
      (event.type !== 'midnight-flow-ready' && event.type !== 'midnight-flow-descending' &&
        event.type !== 'midnight-flow-settled')) {
    return null;
  }
  if (!hasStableId(event.eventId) || !hasStableId(event.sceneId) || !hasStableId(event.programId) ||
      !hasNonNegativeInteger(event.elapsedMs) ||
      (event.phase !== 'ready' && event.phase !== 'descending' && event.phase !== 'settled')) {
    throw new Error('午夜流域渲染器主动事件缺少稳定身份或阶段。');
  }
  validateMetrics(event);
  return event;
}

export function validateMidnightFlowRuntimeReady(
  program: MidnightFlowProgram,
  event: MidnightFlowRuntimeEvent
): void {
  if (event.type !== 'midnight-flow-ready' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'ready' || event.elapsedMs !== 0 ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('午夜流域没有在真实三维水体与发光对象就绪后报告 ready。');
  }
}

export function validateMidnightFlowRuntimeDescending(
  program: MidnightFlowProgram,
  event: MidnightFlowRuntimeEvent
): void {
  if (event.type !== 'midnight-flow-descending' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'descending' || event.elapsedMs !== 0 ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('午夜流域没有在用户主动下潜后开始。');
  }
}

export function validateMidnightFlowSettled(
  program: MidnightFlowProgram,
  event: MidnightFlowRuntimeEvent
): void {
  if (event.type !== 'midnight-flow-settled' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'settled' ||
      event.transitionDurationMs !== program.transitionDurationMs || event.elapsedMs < program.transitionDurationMs ||
      event.visibleSpeciesCount < program.minimumSettledVisibleSpecies ||
      event.visibleIndividualCount < program.minimumSettledVisibleIndividuals ||
      event.bioluminescentSubjectCount < program.minimumSettledBioluminescentSubjects) {
    throw new Error('午夜流域没有证明近黑水体、分层发光与可观察对象已完整进入。');
  }
}
