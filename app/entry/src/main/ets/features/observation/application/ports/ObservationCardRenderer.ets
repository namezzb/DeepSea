import {
  ObservationCard,
  ObservationCardActionRequest,
  ObservationCardDismissal,
  validateObservationCard
} from '../../domain/ObservationCard';

export const OBSERVATION_CARD_RENDERER_PROTOCOL_VERSION: number = 1;

export interface ObservationCardPresented {
  version: number;
  type: 'observation-card-presented';
  cardId: string;
  requestId: string;
  sceneId: string;
  targetId: string;
  nameVisible: boolean;
  environmentVisible: boolean;
  featureVisible: boolean;
  scienceEntryVisible: boolean;
  memoryEntryVisible: boolean;
  questionEntryVisible: boolean;
  primarySubjectClear: boolean;
  userViewRevision: number;
}

export type ObservationCardRuntimeEvent = ObservationCardDismissal | ObservationCardActionRequest;

/** 呈现端口：观察业务只交付已校验的轻量卡片，不知道 DOM 或 WebView。 */
export interface ObservationCardRenderer {
  present(card: ObservationCard): Promise<ObservationCardPresented>;
}

function hasStableId(value: string): boolean {
  return /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(value);
}

function parsePayload(payload: string): Object | null {
  try {
    let decoded: Object = JSON.parse(payload) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    return decoded;
  } catch (_error) {
    return null;
  }
}

export function validateObservationCardPresented(
  card: ObservationCard,
  presented: ObservationCardPresented
): void {
  validateObservationCard(card);
  if (presented.version !== OBSERVATION_CARD_RENDERER_PROTOCOL_VERSION ||
      presented.type !== 'observation-card-presented' || presented.cardId !== card.cardId ||
      presented.requestId !== card.requestId || presented.sceneId !== card.sceneId ||
      presented.targetId !== card.targetId || presented.nameVisible !== true ||
      presented.environmentVisible !== true || presented.featureVisible !== true ||
      presented.scienceEntryVisible !== true || presented.memoryEntryVisible !== true ||
      presented.questionEntryVisible !== true ||
      presented.primarySubjectClear !== true || !Number.isInteger(presented.userViewRevision) ||
      presented.userViewRevision < 0) {
    throw new Error('渲染器没有确认完整且不遮挡主体的观察卡。');
  }
}

/** 只领取 F-041 主动事件；是否属于当前卡由组合根再校验。 */
export function decodeObservationCardRuntimeEvent(payload: string): ObservationCardRuntimeEvent | null {
  const decoded: Object | null = parsePayload(payload);
  if (decoded === null) return null;
  const event: ObservationCardRuntimeEvent = decoded as ObservationCardRuntimeEvent;
  if (event.version !== OBSERVATION_CARD_RENDERER_PROTOCOL_VERSION ||
      (event.type !== 'observation-card-dismissed' && event.type !== 'observation-card-action-requested')) {
    return null;
  }
  if (!hasStableId(event.cardId) || !hasStableId(event.requestId) || !hasStableId(event.sceneId) ||
      !hasStableId(event.targetId)) {
    throw new Error('观察卡主动事件缺少稳定身份。');
  }
  if (event.type === 'observation-card-dismissed') {
    if ((event.dismissal !== 'blank-tap' && event.dismissal !== 'swipe-down') ||
        !Number.isInteger(event.userViewRevisionBefore) || !Number.isInteger(event.userViewRevisionAfter) ||
        event.userViewRevisionBefore < 0 || typeof event.cardVisible !== 'boolean') {
      throw new Error('观察卡收起事件缺少原处返回证据。');
    }
    return event;
  }
  if ((event.action !== 'science' && event.action !== 'question' && event.action !== 'memory') ||
      !hasStableId(event.actionId)) {
    throw new Error('观察卡入口事件无效。');
  }
  return event;
}
