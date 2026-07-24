import {
  createDepthNavigationState,
  DepthNavigationState,
  DepthRevisitDecision,
  DepthRevisitPlan,
  dismissDepthNavigation,
  MainEcologyBandId,
  openDepthNavigation,
  recordSettledMainEcologyBand,
  requestDepthRevisit,
  settleDepthRevisit
} from '../../domain/DepthNavigation';

/** 用例保持深度仪为连续位置语义；不读取 ArkData、不创建航迹节点。 */
export class CreateDepthNavigation {
  execute(currentBandId: MainEcologyBandId): DepthNavigationState {
    return createDepthNavigationState(currentBandId);
  }
}

export class RecordSettledDepthBand {
  execute(state: DepthNavigationState, bandId: MainEcologyBandId): DepthNavigationState {
    return recordSettledMainEcologyBand(state, bandId);
  }
}

export class OpenDepthNavigation {
  execute(state: DepthNavigationState, currentBandId: MainEcologyBandId): DepthNavigationState {
    return openDepthNavigation(state, currentBandId);
  }
}

export class DismissDepthNavigation {
  execute(state: DepthNavigationState): DepthNavigationState {
    return dismissDepthNavigation(state);
  }
}

export class RequestDepthRevisit {
  execute(
    state: DepthNavigationState,
    sourceBandId: MainEcologyBandId,
    targetBandId: MainEcologyBandId
  ): DepthRevisitDecision {
    return requestDepthRevisit(state, sourceBandId, targetBandId);
  }
}

export class SettleDepthRevisit {
  execute(state: DepthNavigationState, plan: DepthRevisitPlan): DepthNavigationState {
    return settleDepthRevisit(state, plan);
  }
}
