import {
  ObservationCardScienceEntryIntent,
  validateObservationCardScienceEntryIntent
} from '../../../observation/application/contracts/ObservationCardScienceEntry';
import {
  createScienceSheet,
  SCIENCE_SHEET_VERSION,
  ScienceRecordCatalog,
  ScienceSheet,
  ScienceSheetRequest
} from '../../domain/ScienceSheet';
import {
  ScienceSheetRenderer,
  validateScienceSheetPresented
} from '../ports/ScienceSheetRenderer';

/** 应用层把 renderer 的原处观察版本显式交给组合根用于审计日志。 */
export interface ScienceSheetPresentation {
  sheet: ScienceSheet;
  userViewRevision: number;
}

/** 把观察卡公开入口翻译为知识领域请求，再交给渲染端口。 */
export class OpenScienceSheet {
  private readonly renderer: ScienceSheetRenderer;

  constructor(renderer: ScienceSheetRenderer) {
    this.renderer = renderer;
  }

  async execute(
    catalog: ScienceRecordCatalog,
    intent: ObservationCardScienceEntryIntent
  ): Promise<ScienceSheetPresentation | null> {
    validateObservationCardScienceEntryIntent(intent);
    const request: ScienceSheetRequest = {
      version: SCIENCE_SHEET_VERSION,
      entryId: intent.entryId,
      cardId: intent.cardId,
      requestId: intent.requestId,
      sceneId: intent.sceneId,
      targetId: intent.targetId,
      targetName: intent.targetName,
      actionId: intent.actionId
    };
    const sheet: ScienceSheet | null = createScienceSheet(catalog, request);
    if (sheet === null) return null;
    const presented = await this.renderer.present(sheet);
    validateScienceSheetPresented(sheet, presented);
    return { sheet, userViewRevision: presented.userViewRevision };
  }
}
