import { webview } from '@kit.ArkWeb';
import { ObservationFocusPlan, validateObservationFocusPlan } from '../../../domain/ObservationFocus';
import {
  ObservationFocusRenderer,
  ObservationFocusStarted,
  OBSERVATION_FOCUS_RENDERER_PROTOCOL_VERSION,
  validateObservationFocusStarted
} from '../../../application/ports/ObservationFocusRenderer';

interface ObservationFocusCommand {
  version: number;
  type: 'begin-observation-focus';
  requestId: string;
  sceneId: string;
  objectId: string;
  plan: ObservationFocusPlan;
}

/** ArkWeb adapter：唯一知道 WebviewController 和 JavaScript bridge 字符串的观察基础设施。 */
export class ArkWebObservationFocusRenderer implements ObservationFocusRenderer {
  private readonly controller: webview.WebviewController;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async begin(plan: ObservationFocusPlan): Promise<ObservationFocusStarted> {
    validateObservationFocusPlan(plan);
    const command: ObservationFocusCommand = {
      version: OBSERVATION_FOCUS_RENDERER_PROTOCOL_VERSION,
      type: 'begin-observation-focus',
      requestId: plan.requestId,
      sceneId: plan.sceneId,
      objectId: plan.targetId,
      plan
    };
    const serialized: string = JSON.stringify(command);
    let rawReply: string = '';
    try {
      rawReply = await this.controller.runJavaScript(
        `window.deepSeaGate ? window.deepSeaGate.receiveCommand(${JSON.stringify(serialized)}) : 'gate-not-ready'`
      );
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`观察聚焦渲染器命令执行失败：${message}`);
    }
    if (rawReply === 'gate-not-ready') throw new Error('观察聚焦渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawReply) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const started: ObservationFocusStarted = decoded as ObservationFocusStarted;
    validateObservationFocusStarted(started, plan);
    return started;
  }
}
