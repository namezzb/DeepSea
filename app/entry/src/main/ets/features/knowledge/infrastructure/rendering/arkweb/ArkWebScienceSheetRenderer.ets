import { webview } from '@kit.ArkWeb';
import { ScienceSheet, validateScienceSheet } from '../../../domain/ScienceSheet';
import {
  ScienceSheetPresented,
  ScienceSheetRenderer,
  SCIENCE_SHEET_RENDERER_PROTOCOL_VERSION,
  validateScienceSheetPresented
} from '../../../application/ports/ScienceSheetRenderer';

interface ScienceSheetCommand {
  version: number;
  type: 'present-science-sheet';
  requestId: string;
  sceneId: string;
  objectId: string;
  sheet: ScienceSheet;
}

/** ArkWeb adapter：唯一知道如何把可追溯科学资料投递给当前 Web renderer 的地方。 */
export class ArkWebScienceSheetRenderer implements ScienceSheetRenderer {
  private readonly controller: webview.WebviewController;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async present(sheet: ScienceSheet): Promise<ScienceSheetPresented> {
    validateScienceSheet(sheet);
    const command: ScienceSheetCommand = {
      version: SCIENCE_SHEET_RENDERER_PROTOCOL_VERSION,
      type: 'present-science-sheet',
      requestId: sheet.requestId,
      sceneId: sheet.sceneId,
      objectId: sheet.targetId,
      sheet
    };
    let rawReply: string = '';
    try {
      rawReply = await this.controller.runJavaScript(
        `window.deepSeaGate ? window.deepSeaGate.receiveCommand(${JSON.stringify(JSON.stringify(command))}) : 'gate-not-ready'`
      );
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`科学展开层渲染器命令执行失败：${message}`);
    }
    if (rawReply === 'gate-not-ready') throw new Error('科学展开层渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawReply) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const presented: ScienceSheetPresented = decoded as ScienceSheetPresented;
    validateScienceSheetPresented(sheet, presented);
    return presented;
  }
}
