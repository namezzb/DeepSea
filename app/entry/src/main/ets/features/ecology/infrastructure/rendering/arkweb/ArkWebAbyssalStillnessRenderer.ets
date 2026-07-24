import { webview } from '@kit.ArkWeb';
import { AbyssalStillnessProgram, validateAbyssalStillnessProgram } from '../../../domain/AbyssalStillness';
import {
  AbyssalStillnessRenderer,
  AbyssalStillnessRendererEvent,
  ABYSSAL_STILLNESS_RENDERER_PROTOCOL_VERSION,
  validateAbyssalStillnessRendererEvent
} from '../../../application/ports/AbyssalStillnessRenderer';

interface AbyssalStillnessCommand {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  objectId: string;
  program: AbyssalStillnessProgram;
}

/** ArkWeb adapter 只传递版本化深渊合同，绝不把 Three.js 对象送回业务层。 */
export class ArkWebAbyssalStillnessRenderer implements AbyssalStillnessRenderer {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async configure(program: AbyssalStillnessProgram): Promise<AbyssalStillnessRendererEvent> {
    validateAbyssalStillnessProgram(program);
    return this.dispatch('configure-abyssal-stillness', program);
  }

  async begin(program: AbyssalStillnessProgram): Promise<AbyssalStillnessRendererEvent> {
    validateAbyssalStillnessProgram(program);
    return this.dispatch('begin-abyssal-stillness', program);
  }

  private async dispatch(type: string, program: AbyssalStillnessProgram): Promise<AbyssalStillnessRendererEvent> {
    const command: AbyssalStillnessCommand = {
      version: ABYSSAL_STILLNESS_RENDERER_PROTOCOL_VERSION,
      type,
      requestId: `abyssal-${type}-${this.nextRequestSequence()}`,
      sceneId: program.sceneId,
      objectId: '',
      program
    };
    let rawResponse: string = '';
    try {
      rawResponse = await this.controller.runJavaScript(
        `window.deepSeaGate ? window.deepSeaGate.receiveCommand(${JSON.stringify(JSON.stringify(command))}) : 'gate-not-ready'`
      );
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`深渊静域 ArkWeb 命令执行失败：${message}`);
    }
    if (rawResponse === 'gate-not-ready') throw new Error('深渊静域渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawResponse) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: AbyssalStillnessRendererEvent = decoded as AbyssalStillnessRendererEvent;
    validateAbyssalStillnessRendererEvent(event);
    if (event.requestId !== command.requestId) throw new Error('深渊静域渲染器返回了未知请求。');
    return event;
  }

  private nextRequestSequence(): number {
    this.requestSequence += 1;
    return this.requestSequence;
  }
}
