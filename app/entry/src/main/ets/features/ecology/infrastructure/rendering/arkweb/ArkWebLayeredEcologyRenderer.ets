import { webview } from '@kit.ArkWeb';
import { EcologyDirective, LayeredEcologyProgram, validateLayeredEcologyProgram } from '../../../domain/LayeredEcology';
import {
  LayeredEcologyRenderer,
  LayeredEcologyRendererEvent,
  LAYERED_ECOLOGY_RENDERER_PROTOCOL_VERSION,
  validateLayeredEcologyRendererEvent
} from '../../../application/ports/LayeredEcologyRenderer';

interface LayeredEcologyCommand {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  objectId: string;
  program: LayeredEcologyProgram | null;
  directive: EcologyDirective | null;
}

/** ArkWeb adapter：把已验证的生态程序和有限指令传给当前可替换渲染器。 */
export class ArkWebLayeredEcologyRenderer implements LayeredEcologyRenderer {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async configure(program: LayeredEcologyProgram): Promise<LayeredEcologyRendererEvent> {
    validateLayeredEcologyProgram(program);
    return this.dispatch({
      version: LAYERED_ECOLOGY_RENDERER_PROTOCOL_VERSION,
      type: 'configure-layered-ecology',
      requestId: this.nextRequestId('configure'),
      sceneId: program.sceneId,
      objectId: '',
      program,
      directive: null
    });
  }

  async apply(directive: EcologyDirective): Promise<LayeredEcologyRendererEvent> {
    return this.dispatch({
      version: LAYERED_ECOLOGY_RENDERER_PROTOCOL_VERSION,
      type: 'apply-ecology-directive',
      requestId: this.nextRequestId('apply'),
      sceneId: directive.sceneId,
      objectId: directive.targetObjectId,
      program: null,
      directive
    });
  }

  private nextRequestId(operation: string): string {
    this.requestSequence += 1;
    return `ecology-${operation}-${this.requestSequence}`;
  }

  private async dispatch(command: LayeredEcologyCommand): Promise<LayeredEcologyRendererEvent> {
    const serialized: string = JSON.stringify(command);
    let rawResponse: string = '';
    try {
      rawResponse = await this.controller.runJavaScript(
        `window.deepSeaGate ? window.deepSeaGate.receiveCommand(${JSON.stringify(serialized)}) : 'gate-not-ready'`
      );
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`生态 ArkWeb 渲染器命令执行失败：${message}`);
    }
    if (rawResponse === 'gate-not-ready') throw new Error('生态渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawResponse) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: LayeredEcologyRendererEvent = decoded as LayeredEcologyRendererEvent;
    validateLayeredEcologyRendererEvent(event);
    if (event.requestId !== command.requestId) throw new Error('生态渲染器返回了未知请求。');
    return event;
  }
}
