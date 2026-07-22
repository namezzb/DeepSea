import { webview } from '@kit.ArkWeb';
import {
  FIRST_DESCENT_RENDERER_PROTOCOL_VERSION,
  FirstDescentGuidePresentation
} from '../../../application/ports/FirstDescentGuide';

interface FirstDescentCommand {
  version: number;
  type: string;
  requestId: string;
}

interface FirstDescentReply {
  version: number;
  type: string;
  requestId: string;
  completed?: boolean;
}

/** ArkWeb adapter：只把版本化旅程呈现命令映射到离线 Web 渲染器。 */
export class ArkWebFirstDescentGuide implements FirstDescentGuidePresentation {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async showGuide(): Promise<void> {
    const reply: FirstDescentReply = await this.dispatch('show-first-descent-guide');
    if (reply.type !== 'first-descent-guide-visible') throw new Error('首次下潜提示未能显示。');
  }

  async hideGuide(): Promise<void> {
    const reply: FirstDescentReply = await this.dispatch('hide-first-descent-guide');
    if (reply.type !== 'first-descent-guide-hidden') throw new Error('首次下潜提示未能收起。');
  }

  private async dispatch(type: string): Promise<FirstDescentReply> {
    const command: FirstDescentCommand = {
      version: FIRST_DESCENT_RENDERER_PROTOCOL_VERSION,
      type,
      requestId: `journey-${type}-${this.nextRequestSequence()}`
    };
    const script: string = `window.deepSeaJourney ? window.deepSeaJourney.receiveCommand(${JSON.stringify(JSON.stringify(command))}) : 'journey-not-ready'`;
    let rawReply: string = '';
    try {
      rawReply = await this.controller.runJavaScript(script);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`首次下潜渲染器命令执行失败：${message}`);
    }
    if (rawReply === 'journey-not-ready') throw new Error('首次下潜渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawReply) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const reply: FirstDescentReply = decoded as FirstDescentReply;
    if (reply.version !== FIRST_DESCENT_RENDERER_PROTOCOL_VERSION || reply.requestId !== command.requestId ||
        typeof reply.type !== 'string' || reply.type.length === 0) {
      throw new Error('首次下潜渲染器返回了无效响应。');
    }
    return reply;
  }

  private nextRequestSequence(): number {
    this.requestSequence += 1;
    return this.requestSequence;
  }
}
