import { webview } from '@kit.ArkWeb';
import { MidnightFlowProgram, validateMidnightFlowProgram } from '../../../domain/MidnightFlow';
import {
  MidnightFlowRenderer,
  MidnightFlowRendererEvent,
  MIDNIGHT_FLOW_RENDERER_PROTOCOL_VERSION,
  validateMidnightFlowRendererEvent
} from '../../../application/ports/MidnightFlowRenderer';

interface MidnightFlowCommand {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  objectId: string;
  program: MidnightFlowProgram;
}

/** ArkWeb adapter 只传递版本化午夜合同，绝不把 Three.js 对象送回业务层。 */
export class ArkWebMidnightFlowRenderer implements MidnightFlowRenderer {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async configure(program: MidnightFlowProgram): Promise<MidnightFlowRendererEvent> {
    validateMidnightFlowProgram(program);
    return this.dispatch('configure-midnight-flow', program);
  }

  async begin(program: MidnightFlowProgram): Promise<MidnightFlowRendererEvent> {
    validateMidnightFlowProgram(program);
    return this.dispatch('begin-midnight-flow', program);
  }

  private async dispatch(type: string, program: MidnightFlowProgram): Promise<MidnightFlowRendererEvent> {
    const command: MidnightFlowCommand = {
      version: MIDNIGHT_FLOW_RENDERER_PROTOCOL_VERSION,
      type,
      requestId: `midnight-${type}-${this.nextRequestSequence()}`,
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
      throw new Error(`午夜流域 ArkWeb 命令执行失败：${message}`);
    }
    if (rawResponse === 'gate-not-ready') throw new Error('午夜流域渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawResponse) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: MidnightFlowRendererEvent = decoded as MidnightFlowRendererEvent;
    validateMidnightFlowRendererEvent(event);
    if (event.requestId !== command.requestId) throw new Error('午夜流域渲染器返回了未知请求。');
    return event;
  }

  private nextRequestSequence(): number {
    this.requestSequence += 1;
    return this.requestSequence;
  }
}
