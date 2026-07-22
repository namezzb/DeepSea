import {
  LocalObservationBoundary,
  LocalObservationPose,
  LocalObservationSpace,
  LOCAL_OBSERVATION_VERSION
} from '../../domain/LocalObservation';

export const LOCAL_OBSERVATION_RENDERER_PROTOCOL_VERSION: number = 1;

export interface LocalObservationActivation {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
}

export interface LocalObservationBoundaryEvent {
  version: number;
  type: 'local-observation-boundary-reached';
  requestId: string;
  sceneId: string;
  pose: LocalObservationPose;
  boundaries: LocalObservationBoundary[];
}

/** 呈现端口：业务层只交付经过验证的局部空间，不知道具体渲染引擎。 */
export interface LocalObservationNavigator {
  activate(space: LocalObservationSpace): Promise<LocalObservationActivation>;
}

function isBoundary(value: string): boolean {
  return value === 'yaw-left' || value === 'yaw-right' || value === 'near' || value === 'far';
}

/** 只消费 F-012 自己的版本化渲染事件；其他 feature 的事件原样放行。 */
export function decodeLocalObservationBoundaryEvent(payload: string): LocalObservationBoundaryEvent | null {
  try {
    let decoded: Object = JSON.parse(payload) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: LocalObservationBoundaryEvent = decoded as LocalObservationBoundaryEvent;
    if (event.version !== LOCAL_OBSERVATION_RENDERER_PROTOCOL_VERSION ||
        event.type !== 'local-observation-boundary-reached' ||
        typeof event.requestId !== 'string' || event.requestId.trim().length === 0 ||
        typeof event.sceneId !== 'string' || event.sceneId.trim().length === 0 ||
        !event.pose || !Number.isFinite(event.pose.yawDegrees) || !Number.isFinite(event.pose.distance) ||
        !Array.isArray(event.boundaries) || event.boundaries.length === 0 ||
        !event.boundaries.every((boundary: LocalObservationBoundary): boolean => isBoundary(boundary))) {
      return null;
    }
    return event;
  } catch (_error) {
    return null;
  }
}

export function validateLocalObservationActivation(
  activation: LocalObservationActivation,
  space: LocalObservationSpace
): void {
  if (activation.version !== LOCAL_OBSERVATION_RENDERER_PROTOCOL_VERSION ||
      activation.type !== 'local-observation-ready' || activation.sceneId !== space.sceneId ||
      activation.requestId.trim().length === 0 || space.version !== LOCAL_OBSERVATION_VERSION) {
    throw new Error('渲染器未确认局部观察空间。');
  }
}
