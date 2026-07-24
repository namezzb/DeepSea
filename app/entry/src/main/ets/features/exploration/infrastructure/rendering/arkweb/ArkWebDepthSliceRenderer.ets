import { webview } from '@kit.ArkWeb';
import {
  DEPTH_SLICE_RENDERER_PROTOCOL_VERSION,
  DepthSlicePresentation,
  DepthSliceVisualReturnEvidence
} from '../../../application/ports/DepthSliceRenderer';
import { DepthSliceState } from '../../../domain/DepthSlice';

interface DepthSliceCommand {
  version: number;
  type: string;
  requestId: string;
  state: DepthSliceState;
  returnEvidence: DepthSliceVisualReturnEvidence | null;
}

interface DepthSliceReply {
  version: number;
  type: string;
  requestId: string;
  returnEvidence?: DepthSliceVisualReturnEvidence;
}

/** ArkWeb adapter 不保存观察姿态；它只要求浏览器返回原处未变的可审计回执。 */
export class ArkWebDepthSliceRenderer implements DepthSlicePresentation {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async synchronize(state: DepthSliceState): Promise<void> {
    const reply: DepthSliceReply = await this.dispatch('sync-depth-slice', state, null);
    if (reply.type !== 'depth-slice-synchronized') throw new Error('深度切片未能同步浏览位置。');
  }

  async open(state: DepthSliceState): Promise<void> {
    const reply: DepthSliceReply = await this.dispatch('open-depth-slice', state, null);
    if (reply.type !== 'depth-slice-opened') throw new Error('深度切片未能从当前深度展开。');
  }

  async dismiss(state: DepthSliceState, evidence: DepthSliceVisualReturnEvidence): Promise<DepthSliceVisualReturnEvidence> {
    const reply: DepthSliceReply = await this.dispatch('dismiss-depth-slice', state, evidence);
    if (reply.type !== 'depth-slice-dismissed' || reply.returnEvidence === undefined) {
      throw new Error('深度切片未能返回原处观察。');
    }
    return reply.returnEvidence;
  }

  private async dispatch(
    type: string,
    state: DepthSliceState,
    returnEvidence: DepthSliceVisualReturnEvidence | null
  ): Promise<DepthSliceReply> {
    const command: DepthSliceCommand = {
      version: DEPTH_SLICE_RENDERER_PROTOCOL_VERSION,
      type,
      requestId: `depth-slice.${this.nextRequestSequence()}`,
      state,
      returnEvidence
    };
    const script: string = `window.deepSeaGate && window.deepSeaGate.receiveDepthSliceCommand ? window.deepSeaGate.receiveDepthSliceCommand(${JSON.stringify(JSON.stringify(command))}) : 'depth-slice-not-ready'`;
    let rawReply: string = '';
    try {
      rawReply = await this.controller.runJavaScript(script);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`深度切片渲染命令执行失败：${message}`);
    }
    if (rawReply === 'depth-slice-not-ready') throw new Error('深度切片渲染端口尚未建立。');
    let decoded: Object = JSON.parse(rawReply) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const reply: DepthSliceReply = decoded as DepthSliceReply;
    if (reply.version !== DEPTH_SLICE_RENDERER_PROTOCOL_VERSION || reply.requestId !== command.requestId ||
        typeof reply.type !== 'string' || reply.type.length === 0) {
      throw new Error('深度切片渲染器返回了无效响应。');
    }
    return reply;
  }

  private nextRequestSequence(): number {
    this.requestSequence += 1;
    return this.requestSequence;
  }
}
