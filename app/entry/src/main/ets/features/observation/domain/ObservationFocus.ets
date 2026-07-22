/**
 * 观察聚焦的引擎无关规则。
 *
 * 这里仅描述用户已主动点选后如何自然归属目标，以及一个可取消、短时的
 * 聚焦意图；不认识 ArkUI、ArkWeb、Three.js、相机实例或手势事件。
 */
export const OBSERVATION_FOCUS_VERSION: number = 1;

export type ObservationTargetKind = 'hero' | 'group' | 'phenomenon';

export interface ObservationTarget {
  id: string;
  kind: ObservationTargetKind;
}

export interface ObservationCatalog {
  version: number;
  sceneId: string;
  targets: ObservationTarget[];
}

/** 渲染器只上报已经落在点击邻域内的候选；proximity 越小越接近点击点。 */
export interface ObservationCandidate {
  targetId: string;
  proximity: number;
}

export interface ObservationSelection {
  version: number;
  type: 'object-hit';
  requestId: string;
  sceneId: string;
  candidates: ObservationCandidate[];
}

/**
 * 交给呈现端的短时意图。preservesUserPose 表示渲染器不得改写 F-012 的
 * 用户姿态；用户拖动可随时取消，而双指缩放只在该意图存活时生效。
 */
export interface ObservationFocusPlan {
  version: number;
  requestId: string;
  sceneId: string;
  targetId: string;
  targetKind: ObservationTargetKind;
  scanDurationMs: number;
  followDurationMs: number;
  maximumZoomDelta: number;
  preservesUserPose: boolean;
  allowsPinchZoom: boolean;
  allowsSelectionMenu: boolean;
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;
const MIN_SCAN_DURATION_MS: number = 300;
const MAX_SCAN_DURATION_MS: number = 1000;
const MIN_FOLLOW_DURATION_MS: number = 1200;
const MAX_FOLLOW_DURATION_MS: number = 4000;
const DEFAULT_SCAN_DURATION_MS: number = 640;
// 仍是一次短暂确认，但要给用户自然完成一次双指靠近的时间，而不是把
// 刚开始的手势截断为下一次点选。
const DEFAULT_FOLLOW_DURATION_MS: number = 3400;
const DEFAULT_MAXIMUM_ZOOM_DELTA: number = 0.58;

function isStableId(value: string): boolean {
  return typeof value === 'string' && STABLE_ID.test(value);
}

export function isObservationTargetKind(value: string): boolean {
  return value === 'hero' || value === 'group' || value === 'phenomenon';
}

function targetPriority(kind: ObservationTargetKind): number {
  if (kind === 'hero') return 0;
  if (kind === 'group') return 1;
  return 2;
}

export function validateObservationCatalog(catalog: ObservationCatalog): void {
  if (catalog.version !== OBSERVATION_FOCUS_VERSION || !isStableId(catalog.sceneId) ||
      !Array.isArray(catalog.targets) || catalog.targets.length === 0) {
    throw new Error('观察目标目录缺少受支持版本、稳定场景 ID 或目标。');
  }
  const ids: Set<string> = new Set<string>();
  catalog.targets.forEach((target: ObservationTarget): void => {
    if (!isStableId(target.id) || !isObservationTargetKind(target.kind)) {
      throw new Error(`观察目标无效：${target.id}`);
    }
    if (ids.has(target.id)) throw new Error(`观察目标重复：${target.id}`);
    ids.add(target.id);
  });
}

export function validateObservationSelection(selection: ObservationSelection): void {
  if (selection.version !== OBSERVATION_FOCUS_VERSION || selection.type !== 'object-hit' ||
      !isStableId(selection.requestId) || !isStableId(selection.sceneId) ||
      !Array.isArray(selection.candidates) || selection.candidates.length === 0) {
    throw new Error('观察点选缺少版本化请求、场景或候选对象。');
  }
  const ids: Set<string> = new Set<string>();
  selection.candidates.forEach((candidate: ObservationCandidate): void => {
    if (!isStableId(candidate.targetId) || !Number.isFinite(candidate.proximity) ||
        candidate.proximity < 0 || candidate.proximity > 1) {
      throw new Error(`观察候选无效：${candidate.targetId}`);
    }
    if (ids.has(candidate.targetId)) throw new Error(`观察候选重复：${candidate.targetId}`);
    ids.add(candidate.targetId);
  });
}

/**
 * 归属策略只在渲染器确认的点击邻域内排序：附近主角优先，其次群体，再次
 * 环境现象；同类以距离和稳定 ID 打破平局。它从不要求用户二次选择。
 */
export function createObservationFocusPlan(
  catalog: ObservationCatalog,
  selection: ObservationSelection
): ObservationFocusPlan {
  validateObservationCatalog(catalog);
  validateObservationSelection(selection);
  if (catalog.sceneId !== selection.sceneId) throw new Error('观察点选不属于当前场景。');

  const targetById: Map<string, ObservationTarget> = new Map<string, ObservationTarget>();
  catalog.targets.forEach((target: ObservationTarget): void => {
    targetById.set(target.id, target);
  });
  const candidates: ObservationCandidate[] = selection.candidates.filter(
    (candidate: ObservationCandidate): boolean => targetById.has(candidate.targetId)
  );
  if (candidates.length === 0) throw new Error('点击邻域没有可观察目标。');

  candidates.sort((left: ObservationCandidate, right: ObservationCandidate): number => {
    const leftTarget: ObservationTarget = targetById.get(left.targetId) as ObservationTarget;
    const rightTarget: ObservationTarget = targetById.get(right.targetId) as ObservationTarget;
    const priorityDifference: number = targetPriority(leftTarget.kind) - targetPriority(rightTarget.kind);
    if (priorityDifference !== 0) return priorityDifference;
    const proximityDifference: number = left.proximity - right.proximity;
    if (proximityDifference !== 0) return proximityDifference;
    return left.targetId.localeCompare(right.targetId);
  });

  const selected: ObservationCandidate = candidates[0];
  const target: ObservationTarget = targetById.get(selected.targetId) as ObservationTarget;
  const plan: ObservationFocusPlan = {
    version: OBSERVATION_FOCUS_VERSION,
    requestId: selection.requestId,
    sceneId: selection.sceneId,
    targetId: target.id,
    targetKind: target.kind,
    scanDurationMs: DEFAULT_SCAN_DURATION_MS,
    followDurationMs: DEFAULT_FOLLOW_DURATION_MS,
    maximumZoomDelta: DEFAULT_MAXIMUM_ZOOM_DELTA,
    preservesUserPose: true,
    allowsPinchZoom: true,
    allowsSelectionMenu: false
  };
  validateObservationFocusPlan(plan);
  return plan;
}

export function validateObservationFocusPlan(plan: ObservationFocusPlan): void {
  if (plan.version !== OBSERVATION_FOCUS_VERSION || !isStableId(plan.requestId) ||
      !isStableId(plan.sceneId) || !isStableId(plan.targetId) ||
      !isObservationTargetKind(plan.targetKind) ||
      !Number.isInteger(plan.scanDurationMs) || plan.scanDurationMs < MIN_SCAN_DURATION_MS ||
      plan.scanDurationMs > MAX_SCAN_DURATION_MS || !Number.isInteger(plan.followDurationMs) ||
      plan.followDurationMs < MIN_FOLLOW_DURATION_MS || plan.followDurationMs > MAX_FOLLOW_DURATION_MS ||
      !Number.isFinite(plan.maximumZoomDelta) || plan.maximumZoomDelta <= 0 ||
      plan.maximumZoomDelta > 0.8 || !plan.preservesUserPose || !plan.allowsPinchZoom ||
      plan.allowsSelectionMenu) {
    throw new Error('观察聚焦计划越出产品边界。');
  }
}
