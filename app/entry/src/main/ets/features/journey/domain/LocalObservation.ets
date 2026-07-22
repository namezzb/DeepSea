/** 生态观察域的引擎无关空间规则；不认识 ArkUI、ArkWeb 或 Three.js。 */
export const LOCAL_OBSERVATION_VERSION: number = 1;

export type LocalObservationBoundary = 'yaw-left' | 'yaw-right' | 'near' | 'far';

export interface LocalObservationSpace {
  version: number;
  sceneId: string;
  maximumOrbitDegrees: number;
  initialDistance: number;
  minimumDistance: number;
  maximumDistance: number;
  yawDegreesPerPixel: number;
  distancePerPixel: number;
}

export interface LocalObservationPose {
  yawDegrees: number;
  distance: number;
}

export interface LocalObservationGesture {
  horizontalDeltaPx: number;
  verticalDeltaPx: number;
}

export interface LocalObservationMove {
  pose: LocalObservationPose;
  boundaries: LocalObservationBoundary[];
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;

function clamp(value: number, minimum: number, maximum: number): number {
  return Math.max(minimum, Math.min(maximum, value));
}

function isFiniteNumber(value: number): boolean {
  return Number.isFinite(value);
}

/** 只允许可验证、对称且明显小于开放世界的局部观察空间。 */
export function validateLocalObservationSpace(space: LocalObservationSpace): void {
  if (space.version !== LOCAL_OBSERVATION_VERSION || !STABLE_ID.test(space.sceneId)) {
    throw new Error('局部观察空间缺少受支持版本或稳定场景 ID。');
  }
  if (!isFiniteNumber(space.maximumOrbitDegrees) || space.maximumOrbitDegrees <= 0 || space.maximumOrbitDegrees > 45) {
    throw new Error('局部观察环视边界必须在 0 到 45 度之间。');
  }
  if (!isFiniteNumber(space.minimumDistance) || !isFiniteNumber(space.initialDistance) ||
      !isFiniteNumber(space.maximumDistance) || space.minimumDistance <= 0 ||
      space.initialDistance < space.minimumDistance || space.initialDistance > space.maximumDistance ||
      space.maximumDistance - space.minimumDistance < 0.4) {
    throw new Error('局部观察靠近边界无效。');
  }
  if (!isFiniteNumber(space.yawDegreesPerPixel) || !isFiniteNumber(space.distancePerPixel) ||
      space.yawDegreesPerPixel <= 0 || space.yawDegreesPerPixel > 0.5 ||
      space.distancePerPixel <= 0 || space.distancePerPixel > 0.04) {
    throw new Error('局部观察手势灵敏度无效。');
  }
}

export function initialLocalObservationPose(space: LocalObservationSpace): LocalObservationPose {
  validateLocalObservationSpace(space);
  return { yawDegrees: 0, distance: space.initialDistance };
}

/**
 * 横向位移只改变有限环视；纵向位移只在本观察域内靠近或退回。
 * 返回被触及的边界，让呈现层做柔和反馈，而不是突然跳回或强制转向。
 */
export function moveWithinLocalObservation(
  space: LocalObservationSpace,
  pose: LocalObservationPose,
  gesture: LocalObservationGesture
): LocalObservationMove {
  validateLocalObservationSpace(space);
  if (!isFiniteNumber(pose.yawDegrees) || !isFiniteNumber(pose.distance) ||
      !isFiniteNumber(gesture.horizontalDeltaPx) || !isFiniteNumber(gesture.verticalDeltaPx)) {
    throw new Error('局部观察姿态或手势包含无效数值。');
  }

  const rawYaw: number = pose.yawDegrees + gesture.horizontalDeltaPx * space.yawDegreesPerPixel;
  const rawDistance: number = pose.distance + gesture.verticalDeltaPx * space.distancePerPixel;
  const nextYaw: number = clamp(rawYaw, -space.maximumOrbitDegrees, space.maximumOrbitDegrees);
  const nextDistance: number = clamp(rawDistance, space.minimumDistance, space.maximumDistance);
  const boundaries: LocalObservationBoundary[] = [];
  if (rawYaw < -space.maximumOrbitDegrees) boundaries.push('yaw-left');
  if (rawYaw > space.maximumOrbitDegrees) boundaries.push('yaw-right');
  if (rawDistance < space.minimumDistance) boundaries.push('near');
  if (rawDistance > space.maximumDistance) boundaries.push('far');
  return { pose: { yawDegrees: nextYaw, distance: nextDistance }, boundaries };
}
