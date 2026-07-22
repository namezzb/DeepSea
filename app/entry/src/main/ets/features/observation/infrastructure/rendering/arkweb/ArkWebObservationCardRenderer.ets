import { webview } from '@kit.ArkWeb';
import { ObservationCard, validateObservationCard } from '../../../domain/ObservationCard';
import {
  ObservationCardPresented,
  ObservationCardRenderer,
  OBSERVATION_CARD_RENDERER_PROTOCOL_VERSION,
  validateObservationCardPresented
} from '../../../application/ports/ObservationCardRenderer';

interface ObservationCardCommand {
  version: number;
  type: 'present-observation-card';
  requestId: string;
  sceneId: string;
  objectId: string;
  card: ObservationCard;
}

/** ArkWeb adapter：唯一知道如何把观察卡意图投递给当前 Web renderer 的地方。 */
export class ArkWebObservationCardRenderer implements ObservationCardRenderer {
  private readonly controller: webview.WebviewController;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async present(card: ObservationCard): Promise<ObservationCardPresented> {
    validateObservationCard(card);
    const command: ObservationCardCommand = {
      version: OBSERVATION_CARD_RENDERER_PROTOCOL_VERSION,
      type: 'present-observation-card',
      requestId: card.requestId,
      sceneId: card.sceneId,
      objectId: card.targetId,
      card
    };
    let rawReply: string = '';
    try {
      rawReply = await this.controller.runJavaScript(
        `window.deepSeaGate ? window.deepSeaGate.receiveCommand(${JSON.stringify(JSON.stringify(command))}) : 'gate-not-ready'`
      );
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`观察卡渲染器命令执行失败：${message}`);
    }
    if (rawReply === 'gate-not-ready') throw new Error('观察卡渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawReply) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const presented: ObservationCardPresented = decoded as ObservationCardPresented;
    validateObservationCardPresented(card, presented);
    return presented;
  }
}
