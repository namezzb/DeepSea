/**
 * 首次下潜的产品规则。这里不认识 ArkUI、ArkWeb 或本地存储，只判断一段手势是否足以表达
 * “向下进入海洋”的明确意图。
 */
export const FIRST_DESCENT_MINIMUM_VERTICAL_DISTANCE_PX: number = 96;
export const FIRST_DESCENT_MAXIMUM_HORIZONTAL_RATIO: number = 0.45;

export interface FirstDescentGesture {
  verticalDistancePx: number;
  horizontalDistancePx: number;
}

export function isValidFirstDescentGesture(gesture: FirstDescentGesture): boolean {
  if (!Number.isFinite(gesture.verticalDistancePx) || !Number.isFinite(gesture.horizontalDistancePx)) {
    return false;
  }
  if (gesture.verticalDistancePx < FIRST_DESCENT_MINIMUM_VERTICAL_DISTANCE_PX) return false;
  if (gesture.horizontalDistancePx < 0) return false;
  return gesture.horizontalDistancePx <= gesture.verticalDistancePx * FIRST_DESCENT_MAXIMUM_HORIZONTAL_RATIO;
}
