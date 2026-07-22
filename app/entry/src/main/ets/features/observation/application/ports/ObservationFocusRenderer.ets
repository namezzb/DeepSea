import {
  ObservationCandidate,
  ObservationFocusPlan,
  ObservationSelection,
  ObservationTargetKind,
  OBSERVATION_FOCUS_VERSION,
  isObservationTargetKind,
  validateObservationFocusPlan
} from '../../domain/ObservationFocus';

export const OBSERVATION_FOCUS_RENDERER_PROTOCOL_VERSION: number = 1;

export interface ObservationFocusStarted {
  version: number;
  type: 'observation-focus-started';
  requestId: string;
  sceneId: string;
  targetId: string;
  targetKind: ObservationTargetKind;
}

export interface ObservationFocusCompletedEvent {
  version: number;
  type: 'observation-focus-completed';
  requestId: string;
  sceneId: string;
  targetId: string;
  targetKind: ObservationTargetKind;
  zoomGestureCount: number;
  automaticPoseWrites: number;
  returnedControl: boolean;
  cardRequested: boolean;
  completionReason: string;
}

interface RendererObjectHitPayload {
  version?: number;
  type?: string;
  requestId?: string;
  sceneId?: string;
  objectId?: string;
  candidates?: ObservationCandidate[];
}

/** 呈现端口：业务层只发出已经验证的聚焦计划。 */
export interface ObservationFocusRenderer {
  begin(plan: ObservationFocusPlan): Promise<ObservationFocusStarted>;
}

function parsePayload(payload: string): Object | null {
  try {
    let decoded: Object = JSON.parse(payload) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    return decoded;
  } catch (_error) {
    return null;
  }
}

function candidateArray(value: ObservationCandidate[] | undefined, fallbackId: string): ObservationCandidate[] {
  if (Array.isArray(value) && value.length > 0) return value;
  if (typeof fallbackId === 'string' && fallbackId.trim().length > 0) {
    return [{ targetId: fallbackId, proximity: 0 }];
  }
  return [];
}

/**
 * object-hit 是 F-005 已稳定的 renderer → ArkTS envelope；F-040 只读取
 * 其可选的候选邻域字段，旧 renderer 则以 objectId 作为唯一候选兼容。
 */
export function decodeObservationSelection(payload: string): ObservationSelection | null {
  const decoded: Object | null = parsePayload(payload);
  if (decoded === null) return null;
  const event: RendererObjectHitPayload = decoded as RendererObjectHitPayload;
  if (event.version !== OBSERVATION_FOCUS_RENDERER_PROTOCOL_VERSION || event.type !== 'object-hit' ||
      typeof event.requestId !== 'string' || typeof event.sceneId !== 'string') {
    return null;
  }
  const candidates: ObservationCandidate[] = candidateArray(event.candidates, event.objectId ?? '');
  if (candidates.length === 0) return null;
  return {
    version: OBSERVATION_FOCUS_VERSION,
    type: 'object-hit',
    requestId: event.requestId,
    sceneId: event.sceneId,
    candidates
  };
}

export function validateObservationFocusStarted(
  started: ObservationFocusStarted,
  plan: ObservationFocusPlan
): void {
  validateObservationFocusPlan(plan);
  if (started.version !== OBSERVATION_FOCUS_RENDERER_PROTOCOL_VERSION ||
      started.type !== 'observation-focus-started' || started.requestId !== plan.requestId ||
      started.sceneId !== plan.sceneId || started.targetId !== plan.targetId ||
      started.targetKind !== plan.targetKind) {
    throw new Error('渲染器没有确认当前观察聚焦计划。');
  }
}

/** 只解码 F-040 的完成事实；其他 feature 事件原样交回页面路由。 */
export function decodeObservationFocusCompletedEvent(payload: string): ObservationFocusCompletedEvent | null {
  const decoded: Object | null = parsePayload(payload);
  if (decoded === null) return null;
  const event: ObservationFocusCompletedEvent = decoded as ObservationFocusCompletedEvent;
  if (event.version !== OBSERVATION_FOCUS_RENDERER_PROTOCOL_VERSION ||
      event.type !== 'observation-focus-completed' || typeof event.requestId !== 'string' ||
      event.requestId.trim().length === 0 || typeof event.sceneId !== 'string' ||
      event.sceneId.trim().length === 0 || typeof event.targetId !== 'string' ||
      event.targetId.trim().length === 0 || !isObservationTargetKind(event.targetKind) ||
      !Number.isInteger(event.zoomGestureCount) || event.zoomGestureCount < 0 ||
      !Number.isInteger(event.automaticPoseWrites) || event.automaticPoseWrites !== 0 ||
      event.returnedControl !== true || event.cardRequested !== false ||
      typeof event.completionReason !== 'string' || event.completionReason.trim().length === 0) {
    return null;
  }
  return event;
}
