import { ObservationTargetKind, isObservationTargetKind } from './ObservationFocus';

/**
 * 观察卡的引擎无关规则。
 *
 * 这里仅拥有“哪一次自然聚焦可以形成哪一张卡，以及何时可原处收起”的
 * 语义；不持有 ArkWeb DOM、Three.js 位置或 ArkUI 状态。
 */
export const OBSERVATION_CARD_VERSION: number = 1;

export type ObservationCardDismissalKind = 'blank-tap' | 'swipe-down';
export type ObservationCardAction = 'science' | 'question' | 'memory';
export type ObservationCardFocusCompletionReason = 'elapsed' | 'user-drag';

export interface ObservationCardFocus {
  requestId: string;
  sceneId: string;
  targetId: string;
  targetKind: ObservationTargetKind;
  completionReason: ObservationCardFocusCompletionReason;
}

/** 卡片内容只含首次观赏需要的少量编辑信息，不代替 F-042 的科学资料层。 */
export interface ObservationCardContent {
  targetId: string;
  targetKind: ObservationTargetKind;
  name: string;
  environment: string;
  feature: string;
  questionPrompt: string;
  scienceActionId: string;
  questionActionId: string;
  memoryActionId: string;
}

export interface ObservationCardCatalog {
  version: number;
  sceneId: string;
  cards: ObservationCardContent[];
}

export interface ObservationCard {
  version: number;
  cardId: string;
  requestId: string;
  sceneId: string;
  targetId: string;
  targetKind: ObservationTargetKind;
  name: string;
  environment: string;
  feature: string;
  questionPrompt: string;
  scienceActionId: string;
  questionActionId: string;
  memoryActionId: string;
}

export interface ObservationCardDismissal {
  version: number;
  type: 'observation-card-dismissed';
  cardId: string;
  requestId: string;
  sceneId: string;
  targetId: string;
  dismissal: ObservationCardDismissalKind;
  userViewRevisionBefore: number;
  userViewRevisionAfter: number;
  cardVisible: boolean;
}

export interface ObservationCardActionRequest {
  version: number;
  type: 'observation-card-action-requested';
  cardId: string;
  requestId: string;
  sceneId: string;
  targetId: string;
  action: ObservationCardAction;
  actionId: string;
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;
const MAX_NAME_LENGTH: number = 36;
const MAX_ENVIRONMENT_LENGTH: number = 72;
const MAX_FEATURE_LENGTH: number = 120;
const MAX_QUESTION_LENGTH: number = 120;

function hasStableId(value: string): boolean {
  return typeof value === 'string' && STABLE_ID.test(value);
}

function hasEditorialText(value: string, maximumLength: number): boolean {
  return typeof value === 'string' && value.trim().length > 0 && value.trim().length <= maximumLength;
}

function isDismissalKind(value: string): boolean {
  return value === 'blank-tap' || value === 'swipe-down';
}

function isCardAction(value: string): boolean {
  return value === 'science' || value === 'question' || value === 'memory';
}

function validateObservationCardFocus(focus: ObservationCardFocus): void {
  if (!hasStableId(focus.requestId) || !hasStableId(focus.sceneId) || !hasStableId(focus.targetId) ||
      !isObservationTargetKind(focus.targetKind) ||
      (focus.completionReason !== 'elapsed' && focus.completionReason !== 'user-drag')) {
    throw new Error('观察卡缺少有效的聚焦完成事实。');
  }
}

function validateObservationCardContent(content: ObservationCardContent): void {
  if (!hasStableId(content.targetId) || !isObservationTargetKind(content.targetKind) ||
      !hasEditorialText(content.name, MAX_NAME_LENGTH) ||
      !hasEditorialText(content.environment, MAX_ENVIRONMENT_LENGTH) ||
      !hasEditorialText(content.feature, MAX_FEATURE_LENGTH) ||
      !hasEditorialText(content.questionPrompt, MAX_QUESTION_LENGTH) ||
      !hasStableId(content.scienceActionId) || !hasStableId(content.questionActionId) ||
      !hasStableId(content.memoryActionId)) {
    throw new Error(`观察卡内容无效：${content.targetId}`);
  }
}

export function validateObservationCardCatalog(catalog: ObservationCardCatalog): void {
  if (catalog.version !== OBSERVATION_CARD_VERSION || !hasStableId(catalog.sceneId) ||
      !Array.isArray(catalog.cards) || catalog.cards.length === 0) {
    throw new Error('观察卡目录缺少版本、场景或内容。');
  }
  const targetIds: Set<string> = new Set<string>();
  catalog.cards.forEach((content: ObservationCardContent): void => {
    validateObservationCardContent(content);
    if (targetIds.has(content.targetId)) throw new Error(`观察卡内容重复：${content.targetId}`);
    targetIds.add(content.targetId);
  });
}

/** 用户手动接管观察时，不应把一张信息层强加回画面。 */
export function createObservationCard(
  catalog: ObservationCardCatalog,
  focus: ObservationCardFocus
): ObservationCard | null {
  validateObservationCardCatalog(catalog);
  validateObservationCardFocus(focus);
  if (focus.completionReason !== 'elapsed') return null;
  if (catalog.sceneId !== focus.sceneId) throw new Error('观察卡不能跨场景承接聚焦。');
  const content: ObservationCardContent | undefined = catalog.cards.find(
    (candidate: ObservationCardContent): boolean => candidate.targetId === focus.targetId
  );
  if (!content || content.targetKind !== focus.targetKind) {
    throw new Error('观察卡目录没有当前自然归属对象。');
  }
  const card: ObservationCard = {
    version: OBSERVATION_CARD_VERSION,
    cardId: `observation-card.${focus.requestId}`,
    requestId: focus.requestId,
    sceneId: focus.sceneId,
    targetId: focus.targetId,
    targetKind: focus.targetKind,
    name: content.name,
    environment: content.environment,
    feature: content.feature,
    questionPrompt: content.questionPrompt,
    scienceActionId: content.scienceActionId,
    questionActionId: content.questionActionId,
    memoryActionId: content.memoryActionId
  };
  validateObservationCard(card);
  return card;
}

export function validateObservationCard(card: ObservationCard): void {
  if (card.version !== OBSERVATION_CARD_VERSION || !hasStableId(card.cardId) ||
      !hasStableId(card.requestId) || !hasStableId(card.sceneId) || !hasStableId(card.targetId) ||
      !isObservationTargetKind(card.targetKind) || !hasEditorialText(card.name, MAX_NAME_LENGTH) ||
      !hasEditorialText(card.environment, MAX_ENVIRONMENT_LENGTH) ||
      !hasEditorialText(card.feature, MAX_FEATURE_LENGTH) ||
      !hasEditorialText(card.questionPrompt, MAX_QUESTION_LENGTH) ||
      !hasStableId(card.scienceActionId) || !hasStableId(card.questionActionId) ||
      !hasStableId(card.memoryActionId) ||
      card.cardId !== `observation-card.${card.requestId}`) {
    throw new Error('观察卡越出稳定身份或轻量信息边界。');
  }
}

/** 原处收起只接受同一张卡、同一对象且未改写用户视角版本的完成事件。 */
export function validateObservationCardDismissal(
  card: ObservationCard,
  dismissal: ObservationCardDismissal
): void {
  validateObservationCard(card);
  if (dismissal.version !== OBSERVATION_CARD_VERSION || dismissal.type !== 'observation-card-dismissed' ||
      dismissal.cardId !== card.cardId || dismissal.requestId !== card.requestId ||
      dismissal.sceneId !== card.sceneId || dismissal.targetId !== card.targetId ||
      !isDismissalKind(dismissal.dismissal) || !Number.isInteger(dismissal.userViewRevisionBefore) ||
      !Number.isInteger(dismissal.userViewRevisionAfter) || dismissal.userViewRevisionBefore < 0 ||
      dismissal.userViewRevisionAfter !== dismissal.userViewRevisionBefore || dismissal.cardVisible !== false) {
    throw new Error('观察卡收起没有证明回到原处。');
  }
}

/** 两个入口只表达用户意图；F-042/F-050 决定其后续具体呈现。 */
export function validateObservationCardActionRequest(
  card: ObservationCard,
  request: ObservationCardActionRequest
): void {
  validateObservationCard(card);
  if (request.version !== OBSERVATION_CARD_VERSION || request.type !== 'observation-card-action-requested' ||
      request.cardId !== card.cardId || request.requestId !== card.requestId ||
      request.sceneId !== card.sceneId || request.targetId !== card.targetId || !isCardAction(request.action) ||
      !hasStableId(request.actionId)) {
    throw new Error('观察卡入口请求没有归属到当前观察对象。');
  }
  const expectedActionId: string = request.action === 'science'
    ? card.scienceActionId
    : request.action === 'question'
      ? card.questionActionId
      : card.memoryActionId;
  if (request.actionId !== expectedActionId) throw new Error('观察卡入口请求引用了错误的稳定动作。');
}
