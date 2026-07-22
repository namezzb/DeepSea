import { webview } from '@kit.ArkWeb';
import { SceneDocument, validateSceneDocument } from '../../../domain/SceneDocument';
import {
  OceanRenderer,
  RENDERER_PROTOCOL_VERSION,
  RendererEvent,
  validateRendererEvent
} from '../../../application/ports/OceanRenderer';

interface RendererCommand {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  objectId: string;
  scene: SceneDocument | null;
}

/** ArkWeb adapter：唯一知道 WebviewController 与 JavaScript 字符串的 exploration 基础设施。 */
export class ArkWebOceanRenderer implements OceanRenderer {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async loadScene(scene: SceneDocument): Promise<RendererEvent> {
    validateSceneDocument(scene);
    const requestId: string = this.nextRequestId('load-scene');
    return this.dispatch({
      version: RENDERER_PROTOCOL_VERSION,
      type: 'load-scene',
      requestId,
      sceneId: scene.id,
      objectId: '',
      scene
    });
  }

  async focusObject(sceneId: string, objectId: string): Promise<RendererEvent> {
    return this.dispatch({
      version: RENDERER_PROTOCOL_VERSION,
      type: 'focus-object',
      requestId: this.nextRequestId('focus-object'),
      sceneId,
      objectId,
      scene: null
    });
  }

  acceptRendererEvent(payload: string): RendererEvent {
    let decoded: Object = JSON.parse(payload) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: RendererEvent = decoded as RendererEvent;
    validateRendererEvent(event);
    return event;
  }

  private nextRequestId(type: string): string {
    this.requestSequence += 1;
    return `exploration-${type}-${this.requestSequence}`;
  }

  private async dispatch(command: RendererCommand): Promise<RendererEvent> {
    const serialized: string = JSON.stringify(command);
    const script: string = `window.deepSeaGate ? window.deepSeaGate.receiveCommand(${JSON.stringify(serialized)}) : 'gate-not-ready'`;
    let rawResponse: string = '';
    try {
      rawResponse = await this.controller.runJavaScript(script);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`ArkWeb 渲染器命令执行失败：${message}`);
    }
    if (rawResponse === 'gate-not-ready') throw new Error('渲染器尚未建立命令端口。');
    const event: RendererEvent = this.acceptRendererEvent(rawResponse);
    if (event.requestId !== command.requestId) throw new Error(`渲染器返回了未知请求：${event.requestId}`);
    if (event.type === 'renderer-error') throw new Error(`渲染器拒绝命令：${command.type}`);
    return event;
  }
}
