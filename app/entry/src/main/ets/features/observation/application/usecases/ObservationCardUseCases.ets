import { ObservationFocusCompletion, isEligibleForObservationCard } from '../contracts/ObservationFocusCompletion';
import {
  createObservationCard,
  ObservationCard,
  ObservationCardCatalog
} from '../../domain/ObservationCard';
import {
  ObservationCardRenderer,
  validateObservationCardPresented
} from '../ports/ObservationCardRenderer';

/** 将一次自然完成的观察聚焦编排成一张轻量卡；用户拖动接管则不打断观看。 */
export class PresentObservationCard {
  private readonly renderer: ObservationCardRenderer;

  constructor(renderer: ObservationCardRenderer) {
    this.renderer = renderer;
  }

  async execute(
    catalog: ObservationCardCatalog,
    completion: ObservationFocusCompletion
  ): Promise<ObservationCard | null> {
    if (!isEligibleForObservationCard(completion)) return null;
    const card: ObservationCard | null = createObservationCard(catalog, {
      requestId: completion.requestId,
      sceneId: completion.sceneId,
      targetId: completion.targetId,
      targetKind: completion.targetKind,
      completionReason: completion.completionReason
    });
    if (card === null) return null;
    const presented = await this.renderer.present(card);
    validateObservationCardPresented(card, presented);
    return card;
  }
}
