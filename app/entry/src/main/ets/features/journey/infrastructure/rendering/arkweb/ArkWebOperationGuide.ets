import { webview } from '@kit.ArkWeb';
import {
  OPERATION_GUIDE_RENDERER_PROTOCOL_VERSION,
  OperationGuidePresentation
} from '../../../application/ports/OperationGuidePresentation';
import { OperationGuideRun, OperationGuideStepId } from '../../../domain/OperationGuide';

interface OperationGuideCommand {
  version: number;
  type: string;
  requestId: string;
  runId: string;
  sceneId: string;
  stepId: string;
}

interface OperationGuideReply {
  version: number;
  type: string;
  requestId: string;
}

/** ArkWeb adapter：只映射版本化提示命令，不能改变当前生态观察域或航迹。 */
export class ArkWebOperationGuide implements OperationGuidePresentation {
  private readonly controller: webview.WebviewController;
  private requestSequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  async show(run: OperationGuideRun, stepId: OperationGuideStepId): Promise<void> {
    const reply: OperationGuideReply = await this.dispatch('show-operation-guide', run, stepId);
    if (reply.type !== 'operation-guide-visible') throw new Error('当前观察域的操作提示未能显示。');
  }

  async hide(run: OperationGuideRun): Promise<void> {
    const reply: OperationGuideReply = await this.dispatch('hide-operation-guide', run, '');
    if (reply.type !== 'operation-guide-hidden') throw new Error('当前观察域的操作提示未能收起。');
  }

  private async dispatch(type: string, run: OperationGuideRun, stepId: string): Promise<OperationGuideReply> {
    const command: OperationGuideCommand = {
      version: OPERATION_GUIDE_RENDERER_PROTOCOL_VERSION,
      type,
      requestId: `operation-guide.${this.nextRequestSequence()}`,
      runId: run.id,
      sceneId: run.sceneId,
      stepId
    };
    const script: string = `window.deepSeaGate && window.deepSeaGate.receiveOperationGuideCommand ? window.deepSeaGate.receiveOperationGuideCommand(${JSON.stringify(JSON.stringify(command))}) : 'operation-guide-not-ready'`;
    let rawReply: string = '';
    try {
      rawReply = await this.controller.runJavaScript(script);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`操作提示渲染器命令执行失败：${message}`);
    }
    if (rawReply === 'operation-guide-not-ready') throw new Error('操作提示渲染器尚未建立命令端口。');
    let decoded: Object = JSON.parse(rawReply) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const reply: OperationGuideReply = decoded as OperationGuideReply;
    if (reply.version !== OPERATION_GUIDE_RENDERER_PROTOCOL_VERSION || reply.requestId !== command.requestId ||
        typeof reply.type !== 'string' || reply.type.length === 0) {
      throw new Error('操作提示渲染器返回了无效响应。');
    }
    return reply;
  }

  private nextRequestSequence(): number {
    this.requestSequence += 1;
    return this.requestSequence;
  }
}
