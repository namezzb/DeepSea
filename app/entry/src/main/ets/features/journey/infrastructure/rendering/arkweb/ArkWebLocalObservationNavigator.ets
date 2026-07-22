import { webview } from '@kit.ArkWeb';
import { LocalObservationSpace, validateLocalObservationSpace } from '../../../domain/LocalObservation';
import {
  LocalObservationActivation,
  LocalObservationNavigator,
  LOCAL_OBSERVATION_RENDERER_PROTOCOL_VERSION
} from '../../../application/ports/LocalObservationNavigator';

interface LocalObservationCommand {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  objectId: string;
  space: LocalObservationSpace;
}

/** ArkWeb adapter：仅将受限观察空间序列化为渲染命令。 */
export class ArkWebLocalObservationNavigator implements LocalObservationNavigator {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async activate(space: LocalObservationSpace): Promise<LocalObservationActivation> {
    validateLocalObservationSpace(space);
    const command: LocalObservationCommand = {
      version: LOCAL_OBSERVATION_RENDERER_PROTOCOL_VERSION,
      type: 'activate-local-observation',
      requestId: `journey-local-observation-${this.nextRequestSequence()}`,
      sceneId: space.sceneId,
      objectId: '',
      space
    };
    const rawCommand: string = JSON.stringify(command);
    let rawReply: string = '';
    try {
      rawReply = await this.controller.runJavaScript(
        `window.deepSeaGate ? window.deepSeaGate.receiveCommand(${JSON.stringify(rawCommand)}) : 'gate-not-ready'`
      );
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`局部观察渲染器命令执行失败：${message}`);
    }
    if (rawReply === 'gate-not-ready') throw new Error('局部观察渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawReply) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const activation: LocalObservationActivation = decoded as LocalObservationActivation;
    if (activation.version !== LOCAL_OBSERVATION_RENDERER_PROTOCOL_VERSION ||
        activation.type !== 'local-observation-ready' || activation.requestId !== command.requestId ||
        activation.sceneId !== space.sceneId) {
      throw new Error('局部观察渲染器返回了无效响应。');
    }
    return activation;
  }

  private nextRequestSequence(): number {
    this.requestSequence += 1;
    return this.requestSequence;
  }
}
