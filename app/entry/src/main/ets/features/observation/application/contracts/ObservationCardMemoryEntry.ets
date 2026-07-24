import {
  ObservationCard,
  ObservationCardActionRequest,
  validateObservationCard,
  validateObservationCardActionRequest
} from '../../domain/ObservationCard';

/**
 * 观察 feature 对 voyage feature 公开的唯一“留住此刻”入口。
 *
 * voyage 只接收这份已归属到当前卡片的轻量意图，不能反向导入 observation
 * 的 session 或渲染器内部状态，从而保持跨 feature 只走 application contract。
 */
export const OBSERVATION_CARD_MEMORY_ENTRY_VERSION: number = 1;

export interface ObservationCardMemoryEntryIntent {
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

export function validateObservationCardMemoryEntryIntent(intent: ObservationCardMemoryEntryIntent): void {
  if (intent.version !== OBSERVATION_CARD_MEMORY_ENTRY_VERSION || !hasStableId(intent.entryId) ||
      !hasStableId(intent.cardId) || !hasStableId(intent.requestId) || !hasStableId(intent.sceneId) ||
      !hasStableId(intent.targetId) || !hasText(intent.targetName, 36) || !hasStableId(intent.actionId) ||
      intent.entryId !== `memory-entry.${intent.cardId}`) {
    throw new Error('留住此刻入口没有保持观察卡的稳定归属。');
  }
}

export function createObservationCardMemoryEntryIntent(
  card: ObservationCard,
  request: ObservationCardActionRequest
): ObservationCardMemoryEntryIntent {
  validateObservationCard(card);
  validateObservationCardActionRequest(card, request);
  if (request.action !== 'memory') throw new Error('只有留住此刻入口可以进入航迹保存。');
  const intent: ObservationCardMemoryEntryIntent = {
    version: OBSERVATION_CARD_MEMORY_ENTRY_VERSION,
    entryId: `memory-entry.${card.cardId}`,
    cardId: card.cardId,
    requestId: card.requestId,
    sceneId: card.sceneId,
    targetId: card.targetId,
    targetName: card.name,
    actionId: request.actionId
  };
  validateObservationCardMemoryEntryIntent(intent);
  return intent;
}
