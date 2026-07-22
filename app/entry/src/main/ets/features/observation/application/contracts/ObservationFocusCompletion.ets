import { ObservationTargetKind, isObservationTargetKind } from '../../domain/ObservationFocus';

/**
 * F-040 完成后向同一观察边界公开的稳定事实。
 *
 * 它不是 ArkWeb 的原始事件：桥接字段等 adapter 细节已在 F-040 的 port 中
 * 校验完毕。完成契约只保留后续观察功能与可审计日志需要的产品边界事实，
 * 不泄漏 renderer 的实现对象或回调机制。
 */
export const OBSERVATION_FOCUS_COMPLETION_VERSION: number = 1;

export type ObservationFocusCompletionReason = 'elapsed' | 'user-drag';

export interface ObservationFocusCompletion {
  version: number;
  requestId: string;
  sceneId: string;
  targetId: string;
  targetKind: ObservationTargetKind;
  zoomGestureCount: number;
  automaticPoseWrites: number;
  returnedControl: boolean;
  cardRequested: boolean;
  completionReason: ObservationFocusCompletionReason;
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;

function isCompletionReason(value: string): boolean {
  return value === 'elapsed' || value === 'user-drag';
}

export function createObservationFocusCompletion(
  requestId: string,
  sceneId: string,
  targetId: string,
  targetKind: ObservationTargetKind,
  zoomGestureCount: number,
  automaticPoseWrites: number,
  returnedControl: boolean,
  cardRequested: boolean,
  completionReason: string
): ObservationFocusCompletion {
  if (!isCompletionReason(completionReason)) {
    throw new Error('观察聚焦完成原因不属于受支持的用户路径。');
  }
  const normalizedReason: ObservationFocusCompletionReason = completionReason as ObservationFocusCompletionReason;
  const completion: ObservationFocusCompletion = {
    version: OBSERVATION_FOCUS_COMPLETION_VERSION,
    requestId,
    sceneId,
    targetId,
    targetKind,
    zoomGestureCount,
    automaticPoseWrites,
    returnedControl,
    cardRequested,
    completionReason: normalizedReason
  };
  validateObservationFocusCompletion(completion);
  return completion;
}

export function validateObservationFocusCompletion(completion: ObservationFocusCompletion): void {
  if (completion.version !== OBSERVATION_FOCUS_COMPLETION_VERSION ||
      !STABLE_ID.test(completion.requestId) || !STABLE_ID.test(completion.sceneId) ||
      !STABLE_ID.test(completion.targetId) || !isObservationTargetKind(completion.targetKind) ||
      !Number.isInteger(completion.zoomGestureCount) || completion.zoomGestureCount < 0 ||
      !Number.isInteger(completion.automaticPoseWrites) || completion.automaticPoseWrites !== 0 ||
      completion.returnedControl !== true || completion.cardRequested !== false ||
      !isCompletionReason(completion.completionReason)) {
    throw new Error('观察聚焦完成事实缺少稳定身份或越出产品边界。');
  }
}

/** 只有自然结束的短时确认才能自动浮出观察卡；用户拖动接管时保持纯海洋。 */
export function isEligibleForObservationCard(completion: ObservationFocusCompletion): boolean {
  validateObservationFocusCompletion(completion);
  return completion.completionReason === 'elapsed';
}
