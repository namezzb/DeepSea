import {
  ScienceSheet,
  ScienceSheetDismissal,
  ScienceSourceLinkRequest,
  validateScienceSheet
} from '../../domain/ScienceSheet';

export const SCIENCE_SHEET_RENDERER_PROTOCOL_VERSION: number = 1;

export interface ScienceSheetPresented {
  version: number;
  type: 'science-sheet-presented';
  sheetId: string;
  cardId: string;
  requestId: string;
  sceneId: string;
  targetId: string;
  scientificNameVisible: boolean;
  typicalDepthVisible: boolean;
  sourceNameVisible: boolean;
  sourceLinkVisible: boolean;
  updatedAtVisible: boolean;
  reviewStatusVisible: boolean;
  editorialContextVisible: boolean;
  cardVisible: boolean;
  sheetVisible: boolean;
  userViewRevision: number;
}

export type ScienceSheetRuntimeEvent = ScienceSheetDismissal | ScienceSourceLinkRequest;

/** 呈现端口：知识领域只交付随包的可追溯资料，不知道 ArkWeb DOM。 */
export interface ScienceSheetRenderer {
  present(sheet: ScienceSheet): Promise<ScienceSheetPresented>;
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

export function validateScienceSheetPresented(sheet: ScienceSheet, presented: ScienceSheetPresented): void {
  validateScienceSheet(sheet);
  if (presented.version !== SCIENCE_SHEET_RENDERER_PROTOCOL_VERSION ||
      presented.type !== 'science-sheet-presented' || presented.sheetId !== sheet.sheetId ||
      presented.cardId !== sheet.cardId || presented.requestId !== sheet.requestId ||
      presented.sceneId !== sheet.sceneId || presented.targetId !== sheet.targetId ||
      presented.scientificNameVisible !== true || presented.typicalDepthVisible !== true ||
      presented.sourceNameVisible !== true || presented.sourceLinkVisible !== true ||
      presented.updatedAtVisible !== true || presented.reviewStatusVisible !== true ||
      presented.editorialContextVisible !== true || presented.cardVisible !== true ||
      presented.sheetVisible !== true || !Number.isInteger(presented.userViewRevision) ||
      presented.userViewRevision < 0) {
    throw new Error('渲染器没有确认科学资料、出处与原卡同时可回到。');
  }
}

/** 只领取 F-042 主动事件；组合根以 active sheet 做完整身份校验。 */
export function decodeScienceSheetRuntimeEvent(payload: string): ScienceSheetRuntimeEvent | null {
  const decoded: Object | null = parsePayload(payload);
  if (decoded === null) return null;
  const event: ScienceSheetRuntimeEvent = decoded as ScienceSheetRuntimeEvent;
  if (event.version !== SCIENCE_SHEET_RENDERER_PROTOCOL_VERSION ||
      (event.type !== 'science-sheet-dismissed' && event.type !== 'science-source-link-requested')) {
    return null;
  }
  if (!hasStableId(event.sheetId) || !hasStableId(event.cardId) || !hasStableId(event.requestId) ||
      !hasStableId(event.sceneId) || !hasStableId(event.targetId)) {
    throw new Error('科学展开层主动事件缺少稳定身份。');
  }
  if (event.type === 'science-sheet-dismissed') {
    if (!Number.isInteger(event.userViewRevisionBefore) || !Number.isInteger(event.userViewRevisionAfter) ||
        event.userViewRevisionBefore < 0 || typeof event.cardVisible !== 'boolean' ||
        typeof event.sheetVisible !== 'boolean') {
      throw new Error('科学展开层关闭事件缺少原处返回证据。');
    }
    return event;
  }
  if (!hasStableId(event.sourceId) || typeof event.sourceUrl !== 'string' || !/^https:\/\/[^\s]+$/i.test(event.sourceUrl)) {
    throw new Error('科学出处链接事件无效。');
  }
  return event;
}
