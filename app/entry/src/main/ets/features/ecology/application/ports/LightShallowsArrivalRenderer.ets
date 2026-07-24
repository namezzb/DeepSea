import {
  LightShallowsArrivalPhase,
  LightShallowsArrivalProgram,
  LIGHT_SHALLOWS_ARRIVAL_VERSION
} from '../../domain/LightShallowsArrival';

export const LIGHT_SHALLOWS_ARRIVAL_RENDERER_PROTOCOL_VERSION: number = 1;

export interface LightShallowsArrivalRendererEvent {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  programId: string;
  phase: LightShallowsArrivalPhase;
  bloomDurationMs: number;
  quietVisibleSpeciesCount: number;
  visibleSpeciesCount: number;
  visibleIndividualCount: number;
  habitatSubjectCount: number;
  cameraWriteCount: number;
  automaticSelectionCount: number;
  heroRouteWriteCount: number;
}

export interface LightShallowsArrivalRenderer {
  configure(program: LightShallowsArrivalProgram): Promise<LightShallowsArrivalRendererEvent>;
  beginBloom(program: LightShallowsArrivalProgram): Promise<LightShallowsArrivalRendererEvent>;
}

export interface LightShallowsArrivalRuntimeEvent {
  version: number;
  type: 'light-shallows-arrival-ready' | 'light-shallows-arrival-bloom-started' | 'light-shallows-arrival-settled';
  eventId: string;
  sceneId: string;
  programId: string;
  phase: LightShallowsArrivalPhase;
  elapsedMs: number;
  bloomDurationMs: number;
  quietVisibleSpeciesCount: number;
  visibleSpeciesCount: number;
  visibleIndividualCount: number;
  habitatSubjectCount: number;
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

function validateMetrics(
  event: LightShallowsArrivalRendererEvent | LightShallowsArrivalRuntimeEvent
): void {
  if (!hasNonNegativeInteger(event.bloomDurationMs) || !hasNonNegativeInteger(event.quietVisibleSpeciesCount) ||
      !hasNonNegativeInteger(event.visibleSpeciesCount) || !hasNonNegativeInteger(event.visibleIndividualCount) ||
      !hasNonNegativeInteger(event.habitatSubjectCount) || event.cameraWriteCount !== 0 ||
      event.automaticSelectionCount !== 0 || event.heroRouteWriteCount !== 0) {
    throw new Error('光之浅海到达渲染器没有证明真实可见性或尝试接管用户。');
  }
}

export function validateLightShallowsArrivalRendererEvent(event: LightShallowsArrivalRendererEvent): void {
  if (event.version !== LIGHT_SHALLOWS_ARRIVAL_RENDERER_PROTOCOL_VERSION ||
      typeof event.type !== 'string' || event.type.length === 0 || typeof event.requestId !== 'string' ||
      event.requestId.length === 0 || !hasStableId(event.sceneId) || !hasStableId(event.programId) ||
      (event.phase !== 'quiet' && event.phase !== 'bloom' && event.phase !== 'settled')) {
    throw new Error('光之浅海到达渲染器响应缺少版本化身份或阶段。');
  }
  validateMetrics(event);
}

export function validateLightShallowsArrivalConfigured(
  program: LightShallowsArrivalProgram,
  event: LightShallowsArrivalRendererEvent
): void {
  validateLightShallowsArrivalRendererEvent(event);
  if (program.version !== LIGHT_SHALLOWS_ARRIVAL_VERSION || event.type !== 'light-shallows-arrival-configured' ||
      event.sceneId !== program.sceneId || event.programId !== program.id || event.phase !== 'quiet' ||
      event.bloomDurationMs !== program.bloomDurationMs ||
      event.quietVisibleSpeciesCount > program.maximumQuietVisibleSpecies) {
    throw new Error('渲染器没有确认光之浅海的初始留白。');
  }
}

export function validateLightShallowsArrivalBloomStarted(
  program: LightShallowsArrivalProgram,
  event: LightShallowsArrivalRendererEvent
): void {
  validateLightShallowsArrivalRendererEvent(event);
  if (event.type !== 'light-shallows-arrival-bloom-started' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'bloom' || event.bloomDurationMs !== program.bloomDurationMs) {
    throw new Error('渲染器没有开始光之浅海生态汇入。');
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

/** 只接收由真实 3D 渲染状态主动上报的到达事实；无关事件返回 null。 */
export function decodeLightShallowsArrivalRuntimeEvent(payload: string): LightShallowsArrivalRuntimeEvent | null {
  const decoded: Object | null = parseRuntimeEnvelope(payload);
  if (decoded === null) return null;
  const event: LightShallowsArrivalRuntimeEvent = decoded as LightShallowsArrivalRuntimeEvent;
  if (event.version !== LIGHT_SHALLOWS_ARRIVAL_RENDERER_PROTOCOL_VERSION ||
      (event.type !== 'light-shallows-arrival-ready' && event.type !== 'light-shallows-arrival-bloom-started' &&
        event.type !== 'light-shallows-arrival-settled')) {
    return null;
  }
  if (!hasStableId(event.eventId) || !hasStableId(event.sceneId) || !hasStableId(event.programId) ||
      !hasNonNegativeInteger(event.elapsedMs) ||
      (event.phase !== 'quiet' && event.phase !== 'bloom' && event.phase !== 'settled')) {
    throw new Error('光之浅海到达渲染器主动事件缺少稳定身份或阶段。');
  }
  validateMetrics(event);
  return event;
}

/** 只有真实 3D 资产已挂载、并开始改变可见性时才会出现该事件。 */
export function validateLightShallowsArrivalBloomRuntimeStarted(
  program: LightShallowsArrivalProgram,
  event: LightShallowsArrivalRuntimeEvent
): void {
  if (event.type !== 'light-shallows-arrival-bloom-started' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'bloom' || event.elapsedMs !== 0 ||
      event.bloomDurationMs !== program.bloomDurationMs ||
      event.quietVisibleSpeciesCount > program.maximumQuietVisibleSpecies) {
    throw new Error('光之浅海生态汇入没有在真实三维资产挂载后开始。');
  }
}

export function validateLightShallowsArrivalSettled(
  program: LightShallowsArrivalProgram,
  event: LightShallowsArrivalRuntimeEvent
): void {
  if (event.type !== 'light-shallows-arrival-settled' || event.sceneId !== program.sceneId ||
      event.programId !== program.id || event.phase !== 'settled' || event.bloomDurationMs !== program.bloomDurationMs ||
      event.elapsedMs < program.bloomDurationMs || event.visibleSpeciesCount < program.minimumSettledVisibleSpecies ||
      event.visibleIndividualCount < program.minimumSettledVisibleIndividuals ||
      event.habitatSubjectCount < program.minimumSettledHabitatSubjects) {
    throw new Error('光之浅海到达没有证明真实三维生态已经完成汇入。');
  }
}
