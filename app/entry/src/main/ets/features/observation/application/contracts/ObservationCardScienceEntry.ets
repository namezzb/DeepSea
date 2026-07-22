import {
  ObservationCard,
  ObservationCardActionRequest,
  validateObservationCard,
  validateObservationCardActionRequest
} from '../../domain/ObservationCard';

/**
 * 观察 feature 对 knowledge feature 公开的唯一资料入口。
 *
 * knowledge 只接收这份已归属到当前卡片的意图，不能导入 ObservationCard
 * 的内部 session 或渲染器，从而保持跨 feature 只走 application contract。
 */
export const OBSERVATION_CARD_SCIENCE_ENTRY_VERSION: number = 1;

export interface ObservationCardScienceEntryIntent {
  version: number;
  entryId: string;
  cardId: string;
  requestId: string;
  sceneId: string;
  targetId: string;
  targetName: string;
  actionId: string;
}

function hasStableId(value: string): boolean {
  return /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(value);
}

function hasText(value: string, maximumLength: number): boolean {
  return typeof value === 'string' && value.trim().length > 0 && value.trim().length <= maximumLength;
}

export function validateObservationCardScienceEntryIntent(intent: ObservationCardScienceEntryIntent): void {
  if (intent.version !== OBSERVATION_CARD_SCIENCE_ENTRY_VERSION || !hasStableId(intent.entryId) ||
      !hasStableId(intent.cardId) || !hasStableId(intent.requestId) || !hasStableId(intent.sceneId) ||
      !hasStableId(intent.targetId) || !hasText(intent.targetName, 36) || !hasStableId(intent.actionId) ||
      intent.entryId !== `science-entry.${intent.cardId}`) {
    throw new Error('科学资料入口没有保持观察卡的稳定归属。');
  }
}

export function createObservationCardScienceEntryIntent(
  card: ObservationCard,
  request: ObservationCardActionRequest
): ObservationCardScienceEntryIntent {
  validateObservationCard(card);
  validateObservationCardActionRequest(card, request);
  if (request.action !== 'science') throw new Error('只有科学资料入口可以进入科学展开层。');
  const intent: ObservationCardScienceEntryIntent = {
    version: OBSERVATION_CARD_SCIENCE_ENTRY_VERSION,
    entryId: `science-entry.${card.cardId}`,
    cardId: card.cardId,
    requestId: card.requestId,
    sceneId: card.sceneId,
    targetId: card.targetId,
    targetName: card.name,
    actionId: request.actionId
  };
  validateObservationCardScienceEntryIntent(intent);
  return intent;
}
