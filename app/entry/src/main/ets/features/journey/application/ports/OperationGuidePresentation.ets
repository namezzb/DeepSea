import {
  isOperationGuideSceneId,
  OperationGuideRun,
  OperationGuideSceneId,
  OperationGuideStepId
} from '../../domain/OperationGuide';

export const OPERATION_GUIDE_RENDERER_PROTOCOL_VERSION: number = 1;

export type OperationGuideRendererEventType =
  'operation-guide-replay-requested' | 'operation-guide-action-performed' | 'operation-guide-dismiss-requested';

export interface OperationGuideRendererEvent {
  type: OperationGuideRendererEventType;
  requestId: string;
  sceneId: OperationGuideSceneId;
  runId: string;
  stepId: OperationGuideStepId | null;
}

/** 端口只显示或收起当前域内提示；渲染器不会拥有步骤顺序、航迹或深度规则。 */
export interface OperationGuidePresentation {
  show(run: OperationGuideRun, stepId: OperationGuideStepId): Promise<void>;
  hide(run: OperationGuideRun): Promise<void>;
}

interface OperationGuideRendererPayload {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  runId?: string;
  stepId?: string;
}

function isStableId(value: string): boolean {
  return /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(value);
}

function isOperationGuideStepId(value: string): boolean {
  return value === 'orbit' || value === 'descend' || value === 'focus';
}

export function decodeOperationGuideRendererEvent(payload: string): OperationGuideRendererEvent | null {
  try {
    let decoded: Object = JSON.parse(payload) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: OperationGuideRendererPayload = decoded as OperationGuideRendererPayload;
    if (event.version !== OPERATION_GUIDE_RENDERER_PROTOCOL_VERSION || !isOperationGuideSceneId(event.sceneId) ||
        !isStableId(event.requestId)) {
      return null;
    }
    if (event.type === 'operation-guide-replay-requested') {
      return {
        type: event.type,
        requestId: event.requestId,
        sceneId: event.sceneId as OperationGuideSceneId,
        runId: '',
        stepId: null
      };
    }
    if ((event.type === 'operation-guide-action-performed' || event.type === 'operation-guide-dismiss-requested') &&
        typeof event.runId === 'string' && isStableId(event.runId)) {
      if (event.type === 'operation-guide-action-performed' &&
          typeof event.stepId === 'string' && isOperationGuideStepId(event.stepId)) {
        return {
          type: event.type,
          requestId: event.requestId,
          sceneId: event.sceneId as OperationGuideSceneId,
          runId: event.runId,
          stepId: event.stepId as OperationGuideStepId
        };
      }
      if (event.type === 'operation-guide-dismiss-requested') {
        return {
          type: event.type,
          requestId: event.requestId,
          sceneId: event.sceneId as OperationGuideSceneId,
          runId: event.runId,
          stepId: null
        };
      }
    }
    return null;
  } catch (_error) {
    return null;
  }
}
