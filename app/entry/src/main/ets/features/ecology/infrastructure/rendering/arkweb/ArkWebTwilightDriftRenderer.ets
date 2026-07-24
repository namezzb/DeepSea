import { webview } from '@kit.ArkWeb';
import { TwilightDriftProgram, validateTwilightDriftProgram } from '../../../domain/TwilightDrift';
import {
  TwilightDriftRenderer,
  TwilightDriftRendererEvent,
  TWILIGHT_DRIFT_RENDERER_PROTOCOL_VERSION,
  validateTwilightDriftRendererEvent
} from '../../../application/ports/TwilightDriftRenderer';

interface TwilightDriftCommand {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  objectId: string;
  program: TwilightDriftProgram;
}

/** ArkWeb adapter 只传递版本化暮光合同，绝不把 Three.js 对象送回业务层。 */
export class ArkWebTwilightDriftRenderer implements TwilightDriftRenderer {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async configure(program: TwilightDriftProgram): Promise<TwilightDriftRendererEvent> {
    validateTwilightDriftProgram(program);
    return this.dispatch('configure-twilight-drift', program);
  }

  async begin(program: TwilightDriftProgram): Promise<TwilightDriftRendererEvent> {
    validateTwilightDriftProgram(program);
    return this.dispatch('begin-twilight-drift', program);
  }

  private async dispatch(type: string, program: TwilightDriftProgram): Promise<TwilightDriftRendererEvent> {
    const command: TwilightDriftCommand = {
      version: TWILIGHT_DRIFT_RENDERER_PROTOCOL_VERSION,
      type,
      requestId: `twilight-${type}-${this.nextRequestSequence()}`,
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
      throw new Error(`暮光漂流 ArkWeb 命令执行失败：${message}`);
    }
    if (rawResponse === 'gate-not-ready') throw new Error('暮光漂流渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawResponse) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: TwilightDriftRendererEvent = decoded as TwilightDriftRendererEvent;
    validateTwilightDriftRendererEvent(event);
    if (event.requestId !== command.requestId) throw new Error('暮光漂流渲染器返回了未知请求。');
    return event;
  }

  private nextRequestSequence(): number {
    this.requestSequence += 1;
    return this.requestSequence;
  }
}
