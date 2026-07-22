import { webview } from '@kit.ArkWeb';
import { LIGHT_SHALLOWS_SCIENCE_RECORDS } from '../../features/knowledge/application/contracts/LightShallowsScienceRecords';
import {
  decodeScienceSheetRuntimeEvent,
  ScienceSheetRuntimeEvent
} from '../../features/knowledge/application/ports/ScienceSheetRenderer';
import {
  OpenScienceSheet,
  ScienceSheetPresentation
} from '../../features/knowledge/application/usecases/ScienceSheetUseCases';
import {
  ScienceSheet,
  ScienceSheetDismissal,
  ScienceSourceLinkRequest,
  validateScienceSheetDismissal,
  validateScienceSourceLinkRequest
} from '../../features/knowledge/domain/ScienceSheet';
import { ArkWebScienceSheetRenderer } from '../../features/knowledge/infrastructure/rendering/arkweb/ArkWebScienceSheetRenderer';
import { ObservationCardScienceEntryIntent } from '../../features/observation/application/contracts/ObservationCardScienceEntry';

/** F-042 组合根：知识 feature 只接收 observation 的公开资料入口。 */
export class LightShallowsScienceSheetSession {
  private readonly openScienceSheet: OpenScienceSheet;
  private activeSheet: ScienceSheet | null = null;

  constructor(controller: webview.WebviewController) {
    this.openScienceSheet = new OpenScienceSheet(new ArkWebScienceSheetRenderer(controller));
  }

  async openFrom(intent: ObservationCardScienceEntryIntent): Promise<ScienceSheetPresentation | null> {
    if (this.activeSheet !== null) throw new Error('上一份科学资料尚未返回观察卡。');
    const presentation: ScienceSheetPresentation | null = await this.openScienceSheet.execute(
      LIGHT_SHALLOWS_SCIENCE_RECORDS,
      intent
    );
    if (presentation !== null) this.activeSheet = presentation.sheet;
    return presentation;
  }

  receiveRuntimeEvent(payload: string): ScienceSheetRuntimeEvent | null {
    const event: ScienceSheetRuntimeEvent | null = decodeScienceSheetRuntimeEvent(payload);
    if (event === null) return null;
    if (this.activeSheet === null) throw new Error('科学展开层主动事件不属于当前会话。');
    const sheet: ScienceSheet = this.activeSheet;
    if (event.type === 'science-sheet-dismissed') {
      validateScienceSheetDismissal(sheet, event as ScienceSheetDismissal);
      this.activeSheet = null;
      return event;
    }
    validateScienceSourceLinkRequest(sheet, event as ScienceSourceLinkRequest);
    return event;
  }

  getActiveSheet(): ScienceSheet | null {
    return this.activeSheet;
  }
}
