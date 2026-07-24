import {
  TwilightDriftPhase,
  TwilightDriftProgram,
  TWILIGHT_DRIFT_VERSION
} from '../../domain/TwilightDrift';

export const TWILIGHT_DRIFT_RENDERER_PROTOCOL_VERSION: number = 1;

export interface TwilightDriftRendererEvent {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  programId: string;
  phase: TwilightDriftPhase;
  transitionDurationMs: number;
  visibleSpeciesCount: number;
  visibleIndividualCount: number;
  lifeStreamSubjectCount: number;
  cameraWriteCount: number;
  automaticSelectionCount: number;
  heroRouteWriteCount: number;
}

export interface TwilightDriftRenderer {
  configure(program: TwilightDriftProgram): Promise<TwilightDriftRendererEvent>;
  begin(program: TwilightDriftProgram): Promise<TwilightDriftRendererEvent>;
}

export interface TwilightDriftRuntimeEvent {
  version: number;
  type: 'twilight-drift-ready' | 'twilight-drift-transition-started' | 'twilight-drift-settled';
  eventId: string;
  sceneId: string;
  programId: string;
  phase: TwilightDriftPhase;
  elapsedMs: number;
  transitionDurationMs: number;
  visibleSpeciesCount: number;
  visibleIndividualCount: number;
  lifeStreamSubjectCount: number;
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

function validateMetrics(event: TwilightDriftRendererEvent | TwilightDriftRuntimeEvent): void {
  if (!hasNonNegativeInteger(event.transitionDurationMs) || !hasNonNegativeInteger(event.visibleSpeciesCount) ||
      !hasNonNegativeInteger(event.visibleIndividualCount) || !hasNonNegativeInteger(event.lifeStreamSubjectCount) ||
      event.cameraWriteCount !== 0 || event.automaticSelectionCount !== 0 || event.heroRouteWriteCount !== 0) {
    throw new Error('暮光漂流渲染器没有证明真实生命流或尝试接管用户。');
  }
}

export function validateTwilightDriftRendererEvent(event: TwilightDriftRendererEvent): void {
  if (event.version !== TWILIGHT_DRIFT_RENDERER_PROTOCOL_VERSION || typeof event.type !== 'string' ||
      event.type.length === 0 || typeof event.requestId !== 'string' || event.requestId.length === 0 ||
      !hasStableId(event.sceneId) || !hasStableId(event.programId) ||
      (event.phase !== 'ready' && event.phase !== 'transitioning' && event.phase !== 'settled')) {
    throw new Error('暮光漂流渲染器响应缺少版本化身份或阶段。');
  }
  validateMetrics(event);
}

export function validateTwilightDriftConfigured(
  program: TwilightDriftProgram,
  event: TwilightDriftRendererEvent
): void {
  validateTwilightDriftRendererEvent(event);
  if (program.version !== TWILIGHT_DRIFT_VERSION || event.type !== 'twilight-drift-configured' ||
      event.sceneId !== program.sceneId || event.programId !== program.id || event.phase !== 'ready' ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('渲染器没有确认暮光漂流的真实三维转场已就绪。');
  }
}

export function validateTwilightDriftTransitionStarted(
  program: TwilightDriftProgram,
  event: TwilightDriftRendererEvent
): void {
  validateTwilightDriftRendererEvent(event);
  if (event.type !== 'twilight-drift-transition-started' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'transitioning' ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('渲染器没有开始暮光漂流的生态转折。');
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

export function decodeTwilightDriftRuntimeEvent(payload: string): TwilightDriftRuntimeEvent | null {
  const decoded: Object | null = parseRuntimeEnvelope(payload);
  if (decoded === null) return null;
  const event: TwilightDriftRuntimeEvent = decoded as TwilightDriftRuntimeEvent;
  if (event.version !== TWILIGHT_DRIFT_RENDERER_PROTOCOL_VERSION ||
      (event.type !== 'twilight-drift-ready' && event.type !== 'twilight-drift-transition-started' &&
        event.type !== 'twilight-drift-settled')) {
    return null;
  }
  if (!hasStableId(event.eventId) || !hasStableId(event.sceneId) || !hasStableId(event.programId) ||
      !hasNonNegativeInteger(event.elapsedMs) ||
      (event.phase !== 'ready' && event.phase !== 'transitioning' && event.phase !== 'settled')) {
    throw new Error('暮光漂流渲染器主动事件缺少稳定身份或阶段。');
  }
  validateMetrics(event);
  return event;
}

export function validateTwilightDriftRuntimeReady(
  program: TwilightDriftProgram,
  event: TwilightDriftRuntimeEvent
): void {
  if (event.type !== 'twilight-drift-ready' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'ready' || event.elapsedMs !== 0 ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('暮光漂流没有在真实三维生命流就绪后报告 ready。');
  }
}

export function validateTwilightDriftRuntimeStarted(
  program: TwilightDriftProgram,
  event: TwilightDriftRuntimeEvent
): void {
  if (event.type !== 'twilight-drift-transition-started' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'transitioning' || event.elapsedMs !== 0 ||
      event.transitionDurationMs !== program.transitionDurationMs) {
    throw new Error('暮光漂流没有在用户主动下潜后开始。');
  }
}

export function validateTwilightDriftSettled(
  program: TwilightDriftProgram,
  event: TwilightDriftRuntimeEvent
): void {
  if (event.type !== 'twilight-drift-settled' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'settled' ||
      event.transitionDurationMs !== program.transitionDurationMs || event.elapsedMs < program.transitionDurationMs ||
      event.visibleSpeciesCount < program.minimumSettledVisibleSpecies ||
      event.visibleIndividualCount < program.minimumSettledVisibleIndividuals ||
      event.lifeStreamSubjectCount < program.minimumSettledLifeStreamSubjects) {
    throw new Error('暮光漂流没有证明余光、半透明生命流与可观察对象已完整进入。');
  }
}
