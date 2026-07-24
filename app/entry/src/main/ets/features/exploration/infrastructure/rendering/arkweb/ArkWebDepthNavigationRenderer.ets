import { webview } from '@kit.ArkWeb';
import {
  DEPTH_NAVIGATION_RENDERER_PROTOCOL_VERSION,
  DepthNavigationPresentation
} from '../../../application/ports/DepthNavigationRenderer';
import { DepthNavigationState, DepthRevisitPlan } from '../../../domain/DepthNavigation';

interface DepthNavigationCommand {
  version: number;
  type: string;
  requestId: string;
  state: DepthNavigationState;
  plan: DepthRevisitPlan | null;
}

interface DepthNavigationReply {
  version: number;
  type: string;
  requestId: string;
}

/** ArkWeb adapter：仅执行已批准带之间的可替换渲染切换，不拥有访问资格。 */
export class ArkWebDepthNavigationRenderer implements DepthNavigationPresentation {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async synchronize(state: DepthNavigationState): Promise<void> {
    const reply: DepthNavigationReply = await this.dispatch('sync-depth-navigation', state, null);
    if (reply.type !== 'depth-navigation-synchronized') throw new Error('连续深度仪未能同步当前观察域。');
  }

  async beginRevisit(plan: DepthRevisitPlan): Promise<void> {
    const state: DepthNavigationState = {
      currentBandId: plan.sourceBandId,
      visitedBandIds: [plan.sourceBandId, plan.targetBandId],
      panelOpen: false
    };
    const reply: DepthNavigationReply = await this.dispatch('begin-depth-revisit', state, plan);
    if (reply.type !== 'depth-navigation-transition-started') throw new Error('连续深度仪未能开始重访。');
  }

  async settleRevisit(plan: DepthRevisitPlan, state: DepthNavigationState): Promise<void> {
    const reply: DepthNavigationReply = await this.dispatch('settle-depth-revisit', state, plan);
    if (reply.type !== 'depth-navigation-revisit-settled') throw new Error('连续深度仪未能抵达目标观察域。');
  }

  async cancelRevisit(plan: DepthRevisitPlan, state: DepthNavigationState): Promise<void> {
    const reply: DepthNavigationReply = await this.dispatch('cancel-depth-revisit', state, plan);
    if (reply.type !== 'depth-navigation-transition-cancelled') throw new Error('连续深度仪未能恢复当前观察域。');
  }

  private async dispatch(
    type: string,
    state: DepthNavigationState,
    plan: DepthRevisitPlan | null
  ): Promise<DepthNavigationReply> {
    const command: DepthNavigationCommand = {
      version: DEPTH_NAVIGATION_RENDERER_PROTOCOL_VERSION,
      type,
      requestId: `depth-navigation.${this.nextRequestSequence()}`,
      state,
      plan
    };
    const script: string = `window.deepSeaGate && window.deepSeaGate.receiveDepthNavigationCommand ? window.deepSeaGate.receiveDepthNavigationCommand(${JSON.stringify(JSON.stringify(command))}) : 'depth-navigation-not-ready'`;
    let rawReply: string = '';
    try {
      rawReply = await this.controller.runJavaScript(script);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`连续深度仪渲染命令执行失败：${message}`);
    }
    if (rawReply === 'depth-navigation-not-ready') throw new Error('连续深度仪渲染端口尚未建立。');
    let decoded: Object = JSON.parse(rawReply) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const reply: DepthNavigationReply = decoded as DepthNavigationReply;
    if (reply.version !== DEPTH_NAVIGATION_RENDERER_PROTOCOL_VERSION || reply.requestId !== command.requestId ||
        typeof reply.type !== 'string' || reply.type.length === 0) {
      throw new Error('连续深度仪渲染器返回了无效响应。');
    }
    return reply;
  }

  private nextRequestSequence(): number {
    this.requestSequence += 1;
    return this.requestSequence;
  }
}
