/**
 * F-020 将四个主生态带组织为一条连续深度语义。它只保存本次进程内的
 * 当前带与真实抵达过的带，不认识 ArkWeb、Three.js、ArkData、航迹或续潜；
 * 因而不会越界实现 F-021 深度切片、F-060 航迹或 F-062 跨启动恢复。
 */
export const DEPTH_NAVIGATION_VERSION: number = 1;

export type MainEcologyBandId =
  'light-shallows' | 'twilight-drift' | 'midnight-flow' | 'abyssal-stillness';

export interface MainEcologyBand {
  id: MainEcologyBandId;
  name: string;
  depthStartMeters: number;
  depthEndMeters: number;
  anchorDepthMeters: number;
}

export interface DepthNavigationState {
  currentBandId: MainEcologyBandId;
  visitedBandIds: MainEcologyBandId[];
  panelOpen: boolean;
}

export interface DepthRevisitPlan {
  sourceBandId: MainEcologyBandId;
  targetBandId: MainEcologyBandId;
  targetDepthMeters: number;
}

export interface DepthRevisitDecision {
  state: DepthNavigationState;
  plan: DepthRevisitPlan;
}

export const MAIN_ECOLOGY_BANDS: MainEcologyBand[] = [
  {
    id: 'light-shallows',
    name: '光之浅海',
    depthStartMeters: 0,
    depthEndMeters: 200,
    anchorDepthMeters: 86
  },
  {
    id: 'twilight-drift',
    name: '暮光漂流',
    depthStartMeters: 200,
    depthEndMeters: 1000,
    anchorDepthMeters: 620
  },
  {
    id: 'midnight-flow',
    name: '午夜流域',
    depthStartMeters: 1000,
    depthEndMeters: 4000,
    anchorDepthMeters: 1680
  },
  {
    id: 'abyssal-stillness',
    name: '深渊静域',
    depthStartMeters: 4000,
    depthEndMeters: 6000,
    anchorDepthMeters: 4820
  }
];

export function isMainEcologyBandId(value: string): boolean {
  return value === 'light-shallows' || value === 'twilight-drift' || value === 'midnight-flow' ||
    value === 'abyssal-stillness';
}

export function mainEcologyBandFor(id: MainEcologyBandId): MainEcologyBand {
  for (let index = 0; index < MAIN_ECOLOGY_BANDS.length; index += 1) {
    const band: MainEcologyBand = MAIN_ECOLOGY_BANDS[index];
    if (band.id === id) return band;
  }
  throw new Error('深度仪引用了未知主生态带。');
}

export function createDepthNavigationState(currentBandId: MainEcologyBandId): DepthNavigationState {
  return {
    currentBandId,
    visitedBandIds: [],
    panelOpen: false
  };
}

/** 只有各带真实 settled 回调才能把它加入本次会话的可重访范围。 */
export function recordSettledMainEcologyBand(
  state: DepthNavigationState,
  bandId: MainEcologyBandId
): DepthNavigationState {
  validateDepthNavigationState(state);
  const alreadyVisited: boolean = state.visitedBandIds.indexOf(bandId) >= 0;
  const ids: MainEcologyBandId[] = alreadyVisited
    ? [...state.visitedBandIds]
    : [...state.visitedBandIds, bandId];
  return {
    currentBandId: bandId,
    visitedBandIds: orderVisitedBandIds(ids),
    panelOpen: false
  };
}

export function openDepthNavigation(state: DepthNavigationState, currentBandId: MainEcologyBandId): DepthNavigationState {
  validateDepthNavigationState(state);
  if (state.currentBandId !== currentBandId || state.visitedBandIds.indexOf(currentBandId) < 0) {
    throw new Error('深度仪只能从当前已稳定抵达的主生态带打开。');
  }
  return {
    currentBandId: state.currentBandId,
    visitedBandIds: [...state.visitedBandIds],
    panelOpen: true
  };
}

export function dismissDepthNavigation(state: DepthNavigationState): DepthNavigationState {
  validateDepthNavigationState(state);
  return {
    currentBandId: state.currentBandId,
    visitedBandIds: [...state.visitedBandIds],
    panelOpen: false
  };
}

/** 选择不是解锁或关卡跳转：仅允许本次真实抵达过的任一主生态带。 */
export function requestDepthRevisit(
  state: DepthNavigationState,
  sourceBandId: MainEcologyBandId,
  targetBandId: MainEcologyBandId
): DepthRevisitDecision {
  validateDepthNavigationState(state);
  if (!state.panelOpen || state.currentBandId !== sourceBandId) {
    throw new Error('深度仪重访必须从当前已打开的连续深度线发起。');
  }
  if (sourceBandId === targetBandId || state.visitedBandIds.indexOf(targetBandId) < 0) {
    throw new Error('深度仪只能前往另一个已抵达的主生态带。');
  }
  const target: MainEcologyBand = mainEcologyBandFor(targetBandId);
  return {
    state: {
      currentBandId: state.currentBandId,
      visitedBandIds: [...state.visitedBandIds],
      panelOpen: false
    },
    plan: {
      sourceBandId,
      targetBandId,
      targetDepthMeters: target.anchorDepthMeters
    }
  };
}

export function settleDepthRevisit(state: DepthNavigationState, plan: DepthRevisitPlan): DepthNavigationState {
  validateDepthNavigationState(state);
  if (state.currentBandId !== plan.sourceBandId || state.visitedBandIds.indexOf(plan.targetBandId) < 0) {
    throw new Error('深度仪重访结算不属于当前会话。');
  }
  if (mainEcologyBandFor(plan.targetBandId).anchorDepthMeters !== plan.targetDepthMeters) {
    throw new Error('深度仪重访引用了错误的连续深度锚点。');
  }
  return {
    currentBandId: plan.targetBandId,
    visitedBandIds: [...state.visitedBandIds],
    panelOpen: false
  };
}

function validateDepthNavigationState(state: DepthNavigationState): void {
  if (!isMainEcologyBandId(state.currentBandId) || !Array.isArray(state.visitedBandIds) ||
      typeof state.panelOpen !== 'boolean') {
    throw new Error('深度仪会话状态无效。');
  }
  for (let index = 0; index < state.visitedBandIds.length; index += 1) {
    const bandId: MainEcologyBandId = state.visitedBandIds[index];
    if (!isMainEcologyBandId(bandId) || state.visitedBandIds.indexOf(bandId) !== index) {
      throw new Error('深度仪已抵达带必须使用唯一稳定 ID。');
    }
  }
}

function orderVisitedBandIds(ids: MainEcologyBandId[]): MainEcologyBandId[] {
  const ordered: MainEcologyBandId[] = [];
  for (let index = 0; index < MAIN_ECOLOGY_BANDS.length; index += 1) {
    const bandId: MainEcologyBandId = MAIN_ECOLOGY_BANDS[index].id;
    if (ids.indexOf(bandId) >= 0) ordered.push(bandId);
  }
  return ordered;
}
