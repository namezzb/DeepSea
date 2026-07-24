import { webview } from '@kit.ArkWeb';
import { LightShallowsArrivalProgram, validateLightShallowsArrivalProgram } from '../../../domain/LightShallowsArrival';
import {
  LightShallowsArrivalRenderer,
  LightShallowsArrivalRendererEvent,
  LIGHT_SHALLOWS_ARRIVAL_RENDERER_PROTOCOL_VERSION,
  validateLightShallowsArrivalRendererEvent
} from '../../../application/ports/LightShallowsArrivalRenderer';

interface LightShallowsArrivalCommand {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  objectId: string;
  program: LightShallowsArrivalProgram;
}

/** ArkWeb adapter：只把产品到达节奏交给可替换渲染器，不泄漏 Three.js 对象到 ArkTS。 */
export class ArkWebLightShallowsArrivalRenderer implements LightShallowsArrivalRenderer {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async configure(program: LightShallowsArrivalProgram): Promise<LightShallowsArrivalRendererEvent> {
    validateLightShallowsArrivalProgram(program);
    return this.dispatch('configure-light-shallows-arrival', program);
  }

  async beginBloom(program: LightShallowsArrivalProgram): Promise<LightShallowsArrivalRendererEvent> {
    validateLightShallowsArrivalProgram(program);
    return this.dispatch('begin-light-shallows-arrival-bloom', program);
  }

  private async dispatch(type: string, program: LightShallowsArrivalProgram): Promise<LightShallowsArrivalRendererEvent> {
    const command: LightShallowsArrivalCommand = {
      version: LIGHT_SHALLOWS_ARRIVAL_RENDERER_PROTOCOL_VERSION,
      type,
      requestId: `arrival-${type}-${this.nextRequestSequence()}`,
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
      throw new Error(`光之浅海到达 ArkWeb 命令执行失败：${message}`);
    }
    if (rawResponse === 'gate-not-ready') throw new Error('光之浅海到达渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawResponse) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: LightShallowsArrivalRendererEvent = decoded as LightShallowsArrivalRendererEvent;
    validateLightShallowsArrivalRendererEvent(event);
    if (event.requestId !== command.requestId) throw new Error('光之浅海到达渲染器返回了未知请求。');
    return event;
  }

  private nextRequestSequence(): number {
    this.requestSequence += 1;
    return this.requestSequence;
  }
}
