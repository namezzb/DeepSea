/** F-042 的纯领域模型：可追溯事实、呈现回执和原处返回证明。 */
export const SCIENCE_SHEET_VERSION: number = 1;

export type ScienceSheetReviewStatus = 'approved-for-release' | 'internal-only';

export interface ScienceRecord {
  version: number;
  recordId: string;
  actionId: string;
  sceneId: string;
  targetId: string;
  contentId: string;
  scientificName: string;
  typicalDepth: string;
  sourceId: string;
  sourceName: string;
  sourceUrl: string;
  updatedAt: string;
  reviewStatus: ScienceSheetReviewStatus;
  editorialContext: string;
}

export interface ScienceRecordCatalog {
  version: number;
  sceneId: string;
  records: ScienceRecord[];
}

export interface ScienceSheetRequest {
  version: number;
  entryId: string;
  cardId: string;
  requestId: string;
  sceneId: string;
  targetId: string;
  targetName: string;
  actionId: string;
}

export interface ScienceSheet {
  version: number;
  sheetId: string;
  cardId: string;
  requestId: string;
  sceneId: string;
  targetId: string;
  targetName: string;
  actionId: string;
  recordId: string;
  contentId: string;
  scientificName: string;
  typicalDepth: string;
  sourceId: string;
  sourceName: string;
  sourceUrl: string;
  updatedAt: string;
  reviewStatus: ScienceSheetReviewStatus;
  editorialContext: string;
}

export interface ScienceSheetDismissal {
  version: number;
  type: 'science-sheet-dismissed';
  sheetId: string;
  cardId: string;
  requestId: string;
  sceneId: string;
  targetId: string;
  userViewRevisionBefore: number;
  userViewRevisionAfter: number;
  cardVisible: boolean;
  sheetVisible: boolean;
}

export interface ScienceSourceLinkRequest {
  version: number;
  type: 'science-source-link-requested';
  sheetId: string;
  cardId: string;
  requestId: string;
  sceneId: string;
  targetId: string;
  sourceId: string;
  sourceUrl: string;
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;
const DATE: RegExp = /^\d{4}-\d{2}-\d{2}$/;

function hasStableId(value: string): boolean {
  return typeof value === 'string' && STABLE_ID.test(value);
}

function hasText(value: string, maximumLength: number): boolean {
  return typeof value === 'string' && value.trim().length > 0 && value.trim().length <= maximumLength;
}

function hasHttpsUrl(value: string): boolean {
  return typeof value === 'string' && /^https:\/\/[^\s]+$/i.test(value);
}

function hasReviewStatus(value: ScienceSheetReviewStatus): boolean {
  return value === 'approved-for-release' || value === 'internal-only';
}

function hasEditorialBoundary(value: string): boolean {
  return hasText(value, 160) && value.includes('策展') && value.includes('不表示');
}

export function validateScienceRecord(record: ScienceRecord): void {
  if (record.version !== SCIENCE_SHEET_VERSION || !hasStableId(record.recordId) ||
      !hasStableId(record.actionId) || !hasStableId(record.sceneId) || !hasStableId(record.targetId) ||
      !hasStableId(record.contentId) || !hasText(record.scientificName, 96) ||
      !hasText(record.typicalDepth, 96) || !hasStableId(record.sourceId) ||
      !hasText(record.sourceName, 160) || !hasHttpsUrl(record.sourceUrl) || !DATE.test(record.updatedAt) ||
      !hasReviewStatus(record.reviewStatus) || !hasEditorialBoundary(record.editorialContext)) {
    throw new Error('科学记录缺少稳定身份、可追溯出处或策展边界。');
  }
}

export function validateScienceRecordCatalog(catalog: ScienceRecordCatalog): void {
  if (catalog.version !== SCIENCE_SHEET_VERSION || !hasStableId(catalog.sceneId) ||
      !Array.isArray(catalog.records) || catalog.records.length === 0) {
    throw new Error('科学资料目录缺少版本、场景或已审核记录。');
  }
  const recordIds: Set<string> = new Set<string>();
  const actionIds: Set<string> = new Set<string>();
  catalog.records.forEach((record: ScienceRecord): void => {
    validateScienceRecord(record);
    if (record.sceneId !== catalog.sceneId || recordIds.has(record.recordId) || actionIds.has(record.actionId)) {
      throw new Error('科学资料目录存在跨场景或重复入口记录。');
    }
    recordIds.add(record.recordId);
    actionIds.add(record.actionId);
  });
}

export function validateScienceSheetRequest(request: ScienceSheetRequest): void {
  if (request.version !== SCIENCE_SHEET_VERSION || !hasStableId(request.entryId) ||
      !hasStableId(request.cardId) || !hasStableId(request.requestId) || !hasStableId(request.sceneId) ||
      !hasStableId(request.targetId) || !hasText(request.targetName, 36) || !hasStableId(request.actionId) ||
      request.entryId !== `science-entry.${request.cardId}`) {
    throw new Error('科学资料请求没有保持观察卡身份。');
  }
}

export function createScienceSheet(catalog: ScienceRecordCatalog, request: ScienceSheetRequest): ScienceSheet | null {
  validateScienceRecordCatalog(catalog);
  validateScienceSheetRequest(request);
  if (catalog.sceneId !== request.sceneId) throw new Error('科学资料不能跨场景展开。');
  const record: ScienceRecord | undefined = catalog.records.find(
    (candidate: ScienceRecord): boolean => candidate.actionId === request.actionId
  );
  if (record === undefined || record.targetId !== request.targetId) return null;
  const sheet: ScienceSheet = {
    version: SCIENCE_SHEET_VERSION,
    sheetId: `science-sheet.${request.cardId}`,
    cardId: request.cardId,
    requestId: request.requestId,
    sceneId: request.sceneId,
    targetId: request.targetId,
    targetName: request.targetName,
    actionId: request.actionId,
    recordId: record.recordId,
    contentId: record.contentId,
    scientificName: record.scientificName,
    typicalDepth: record.typicalDepth,
    sourceId: record.sourceId,
    sourceName: record.sourceName,
    sourceUrl: record.sourceUrl,
    updatedAt: record.updatedAt,
    reviewStatus: record.reviewStatus,
    editorialContext: record.editorialContext
  };
  validateScienceSheet(sheet);
  return sheet;
}

export function validateScienceSheet(sheet: ScienceSheet): void {
  if (sheet.version !== SCIENCE_SHEET_VERSION || !hasStableId(sheet.sheetId) ||
      !hasStableId(sheet.cardId) || !hasStableId(sheet.requestId) || !hasStableId(sheet.sceneId) ||
      !hasStableId(sheet.targetId) || !hasText(sheet.targetName, 36) || !hasStableId(sheet.actionId) ||
      !hasStableId(sheet.recordId) || !hasStableId(sheet.contentId) || !hasText(sheet.scientificName, 96) ||
      !hasText(sheet.typicalDepth, 96) || !hasStableId(sheet.sourceId) || !hasText(sheet.sourceName, 160) ||
      !hasHttpsUrl(sheet.sourceUrl) || !DATE.test(sheet.updatedAt) || !hasReviewStatus(sheet.reviewStatus) ||
      !hasEditorialBoundary(sheet.editorialContext) || sheet.sheetId !== `science-sheet.${sheet.cardId}`) {
    throw new Error('科学展开层越出可追溯内容或观察卡边界。');
  }
}

/** 关闭资料层必须仍显示原卡，且不允许改写用户观察版本。 */
export function validateScienceSheetDismissal(sheet: ScienceSheet, dismissal: ScienceSheetDismissal): void {
  validateScienceSheet(sheet);
  if (dismissal.version !== SCIENCE_SHEET_VERSION || dismissal.type !== 'science-sheet-dismissed' ||
      dismissal.sheetId !== sheet.sheetId || dismissal.cardId !== sheet.cardId ||
      dismissal.requestId !== sheet.requestId || dismissal.sceneId !== sheet.sceneId ||
      dismissal.targetId !== sheet.targetId || !Number.isInteger(dismissal.userViewRevisionBefore) ||
      !Number.isInteger(dismissal.userViewRevisionAfter) || dismissal.userViewRevisionBefore < 0 ||
      dismissal.userViewRevisionAfter !== dismissal.userViewRevisionBefore || dismissal.cardVisible !== true ||
      dismissal.sheetVisible !== false) {
    throw new Error('科学展开层关闭没有证明返回原卡与原处观察。');
  }
}

export function validateScienceSourceLinkRequest(sheet: ScienceSheet, request: ScienceSourceLinkRequest): void {
  validateScienceSheet(sheet);
  if (request.version !== SCIENCE_SHEET_VERSION || request.type !== 'science-source-link-requested' ||
      request.sheetId !== sheet.sheetId || request.cardId !== sheet.cardId ||
      request.requestId !== sheet.requestId || request.sceneId !== sheet.sceneId ||
      request.targetId !== sheet.targetId || request.sourceId !== sheet.sourceId ||
      request.sourceUrl !== sheet.sourceUrl) {
    throw new Error('科学出处链接没有归属到当前审核记录。');
  }
}
