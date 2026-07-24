import { webview } from '@kit.ArkWeb';
import { VoyageTrailSnapshot } from '../../../application/contracts/VoyageTrail';
import {
  VOYAGE_TRAIL_RENDERER_PROTOCOL_VERSION,
  VoyageTrailPresentation,
  validateVoyageTrailPresentation
} from '../../../application/ports/VoyageTrailRenderer';

interface VoyageTrailCommand {
  version: number;
  type: 'sync-voyage-trail';
  requestId: string;
  snapshot: VoyageTrailSnapshot;
}

interface VoyageTrailReply {
  version: number;
  type: string;
  requestId: string;
}

/** ArkWeb adapter：只把航迹投影到深度仪，不让渲染层拥有存档或记录规则。 */
export class ArkWebVoyageTrailRenderer implements VoyageTrailPresentation {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async synchronize(snapshot: VoyageTrailSnapshot): Promise<void> {
    validateVoyageTrailPresentation(snapshot);
    const command: VoyageTrailCommand = {
      version: VOYAGE_TRAIL_RENDERER_PROTOCOL_VERSION,
      type: 'sync-voyage-trail',
      requestId: `voyage-trail.sync.${this.nextRequestSequence()}`,
      snapshot
    };
    let rawResponse: string = '';
    try {
      rawResponse = await this.controller.runJavaScript(
        `window.deepSeaGate && window.deepSeaGate.receiveVoyageTrailCommand ? window.deepSeaGate.receiveVoyageTrailCommand(${JSON.stringify(JSON.stringify(command))}) : 'voyage-trail-not-ready'`
      );
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`深境航迹 ArkWeb 投影命令执行失败：${message}`);
    }
    if (rawResponse === 'voyage-trail-not-ready') throw new Error('深境航迹渲染端口尚未建立。');
    let decoded: Object = JSON.parse(rawResponse) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const reply: VoyageTrailReply = decoded as VoyageTrailReply;
    if (reply.version !== VOYAGE_TRAIL_RENDERER_PROTOCOL_VERSION || reply.requestId !== command.requestId ||
        reply.type !== 'voyage-trail-synchronized') {
      throw new Error('深境航迹渲染器返回了无效响应。');
    }
  }

  private nextRequestSequence(): number {
    this.requestSequence += 1;
    return this.requestSequence;
  }
}
