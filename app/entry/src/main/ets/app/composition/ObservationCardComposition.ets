import { webview } from '@kit.ArkWeb';
import { LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG } from '../../features/observation/application/contracts/LightShallowsObservationCards';
import { ObservationFocusCompletion } from '../../features/observation/application/contracts/ObservationFocusCompletion';
import {
  ObservationCard,
  ObservationCardActionRequest,
  ObservationCardDismissal,
  validateObservationCardActionRequest,
  validateObservationCardDismissal
} from '../../features/observation/domain/ObservationCard';
import {
  createObservationCardScienceEntryIntent,
  ObservationCardScienceEntryIntent
} from '../../features/observation/application/contracts/ObservationCardScienceEntry';
import {
  createObservationCardMemoryEntryIntent,
  ObservationCardMemoryEntryIntent
} from '../../features/observation/application/contracts/ObservationCardMemoryEntry';
import {
  decodeObservationCardRuntimeEvent,
  ObservationCardRuntimeEvent
} from '../../features/observation/application/ports/ObservationCardRenderer';
import { PresentObservationCard } from '../../features/observation/application/usecases/ObservationCardUseCases';
import { ArkWebObservationCardRenderer } from '../../features/observation/infrastructure/rendering/arkweb/ArkWebObservationCardRenderer';

/**
 * 组合根：F-041 的卡片会话只在这里装配 ArkWeb adapter，并保留当前卡片身份。
 * 后续 F-042/F-050 可订阅已验证的入口意图，而不触碰渲染器内部对象。
 */
export class LightShallowsObservationCardSession {
  private readonly presentObservationCard: PresentObservationCard;
  private activeCard: ObservationCard | null = null;

  constructor(controller: webview.WebviewController) {
    this.presentObservationCard = new PresentObservationCard(new ArkWebObservationCardRenderer(controller));
  }

  async presentAfter(completion: ObservationFocusCompletion): Promise<ObservationCard | null> {
    if (this.activeCard !== null) throw new Error('上一张观察卡尚未原处收起。');
    const card: ObservationCard | null = await this.presentObservationCard.execute(
      LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG,
      completion
    );
    if (card !== null) this.activeCard = card;
    return card;
  }

  receiveRuntimeEvent(payload: string): ObservationCardRuntimeEvent | null {
    const event: ObservationCardRuntimeEvent | null = decodeObservationCardRuntimeEvent(payload);
    if (event === null) return null;
    if (this.activeCard === null) throw new Error('观察卡主动事件不属于当前会话。');
    const card: ObservationCard = this.activeCard;
    if (event.type === 'observation-card-dismissed') {
      validateObservationCardDismissal(card, event as ObservationCardDismissal);
      this.activeCard = null;
      return event;
    }
    validateObservationCardActionRequest(card, event as ObservationCardActionRequest);
    return event;
  }

  /** 只把已校验的科学入口公开给 knowledge，不泄漏当前卡片实体。 */
  createScienceEntryIntent(request: ObservationCardActionRequest): ObservationCardScienceEntryIntent {
    if (this.activeCard === null) throw new Error('科学资料入口不属于当前观察卡。');
    return createObservationCardScienceEntryIntent(this.activeCard, request);
  }

  /** “留住此刻”只把已校验的轻量意图交给 voyage，不泄漏当前卡片实体。 */
  createMemoryEntryIntent(request: ObservationCardActionRequest): ObservationCardMemoryEntryIntent {
    if (this.activeCard === null) throw new Error('留住此刻入口不属于当前观察卡。');
    return createObservationCardMemoryEntryIntent(this.activeCard, request);
  }

  getActiveCard(): ObservationCard | null {
    return this.activeCard;
  }
}
