import { FirstDescentGesture } from '../../domain/FirstDescentGuide';

export const FIRST_DESCENT_RENDERER_PROTOCOL_VERSION: number = 1;

/** 端口：引导的持久进度由 ArkData 或测试 fake 实现，不能依赖渲染器的页面生命周期。 */
export interface FirstDescentGuideProgress {
  hasCompleted(): Promise<boolean>;
  markCompleted(): Promise<void>;
}

/** 端口：渲染器只呈现或收起引导，不拥有“什么算完成”的业务规则。 */
export interface FirstDescentGuidePresentation {
  showGuide(): Promise<void>;
  hideGuide(): Promise<void>;
}

interface FirstDescentRendererPayload {
  version: number;
  type: string;
  requestId: string;
  verticalDistancePx?: number;
  horizontalDistancePx?: number;
}

export function decodeFirstDescentGesture(payload: string): FirstDescentGesture | null {
  try {
    let decoded: Object = JSON.parse(payload) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: FirstDescentRendererPayload = decoded as FirstDescentRendererPayload;
    if (event.version !== FIRST_DESCENT_RENDERER_PROTOCOL_VERSION ||
        event.type !== 'first-descent-completed' ||
        typeof event.requestId !== 'string' || event.requestId.trim().length === 0 ||
        typeof event.verticalDistancePx !== 'number' || typeof event.horizontalDistancePx !== 'number') {
      return null;
    }
    return {
      verticalDistancePx: event.verticalDistancePx,
      horizontalDistancePx: event.horizontalDistancePx
    };
  } catch (_error) {
    return null;
  }
}
