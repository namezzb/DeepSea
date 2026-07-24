import {
  DepthNavigationState,
  DepthRevisitPlan,
  isMainEcologyBandId,
  MainEcologyBandId
} from '../../domain/DepthNavigation';

export const DEPTH_NAVIGATION_RENDERER_PROTOCOL_VERSION: number = 1;

export type DepthNavigationRendererEventType =
  'depth-navigation-open-requested' | 'depth-navigation-dismiss-requested' | 'depth-navigation-target-requested';

export interface DepthNavigationRendererEvent {
  type: DepthNavigationRendererEventType;
  requestId: string;
  currentBandId: MainEcologyBandId;
  targetBandId: MainEcologyBandId | null;
  source?: 'depth-band' | 'voyage-trail';
}

/** 渲染端口只同步连续轨道并执行已批准重访的画面切换；准入规则留在领域层。 */
export interface DepthNavigationPresentation {
  synchronize(state: DepthNavigationState): Promise<void>;
  beginRevisit(plan: DepthRevisitPlan): Promise<void>;
  settleRevisit(plan: DepthRevisitPlan, state: DepthNavigationState): Promise<void>;
  cancelRevisit(plan: DepthRevisitPlan, state: DepthNavigationState): Promise<void>;
}

interface DepthNavigationRendererPayload {
  version: number;
  type: string;
  requestId: string;
  currentBandId: string;
  targetBandId?: string;
  source?: string;
}

function hasStableId(value: string): boolean {
  return /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(value);
}

export function decodeDepthNavigationRendererEvent(payload: string): DepthNavigationRendererEvent | null {
  try {
    let decoded: Object = JSON.parse(payload) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: DepthNavigationRendererPayload = decoded as DepthNavigationRendererPayload;
    if (event.version !== DEPTH_NAVIGATION_RENDERER_PROTOCOL_VERSION || !hasStableId(event.requestId) ||
        !isMainEcologyBandId(event.currentBandId)) {
      return null;
    }
    if (event.type === 'depth-navigation-open-requested' || event.type === 'depth-navigation-dismiss-requested') {
      return {
        type: event.type,
        requestId: event.requestId,
        currentBandId: event.currentBandId as MainEcologyBandId,
        targetBandId: null,
        source: 'depth-band'
      };
    }
    if (event.type === 'depth-navigation-target-requested' && typeof event.targetBandId === 'string' &&
        isMainEcologyBandId(event.targetBandId)) {
      return {
        type: event.type,
        requestId: event.requestId,
        currentBandId: event.currentBandId as MainEcologyBandId,
        targetBandId: event.targetBandId as MainEcologyBandId,
        source: event.source === 'voyage-trail' ? 'voyage-trail' : 'depth-band'
      };
    }
    return null;
  } catch (_error) {
    return null;
  }
}
