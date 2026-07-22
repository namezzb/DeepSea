import { webview } from '@kit.ArkWeb';
import { LIGHT_SHALLOWS_OBSERVATION_CATALOG } from '../../features/observation/application/contracts/LightShallowsObservation';
import {
  createObservationFocusCompletion,
  ObservationFocusCompletion
} from '../../features/observation/application/contracts/ObservationFocusCompletion';
import {
  decodeObservationFocusCompletedEvent,
  decodeObservationSelection
} from '../../features/observation/application/ports/ObservationFocusRenderer';
import { BeginObservationFocus } from '../../features/observation/application/usecases/ObservationFocusUseCases';
import { ObservationTargetKind } from '../../features/observation/domain/ObservationFocus';
import { ArkWebObservationFocusRenderer } from '../../features/observation/infrastructure/rendering/arkweb/ArkWebObservationFocusRenderer';

export interface FocusedObservation {
  requestId: string;
  sceneId: string;
  targetId: string;
  targetKind: ObservationTargetKind;
  candidateCount: number;
}

/** 组合根：F-040 的业务规则只通过该显式会话接入 ArkWeb renderer。 */
export class LightShallowsObservationFocusSession {
  private readonly beginObservationFocus: BeginObservationFocus;
  private activeRequestId: string = '';
  private activeSceneId: string = '';
  private activeTargetId: string = '';

  constructor(controller: webview.WebviewController) {
    this.beginObservationFocus = new BeginObservationFocus(new ArkWebObservationFocusRenderer(controller));
  }

  async beginFromRendererEvent(payload: string): Promise<FocusedObservation | null> {
    const selection = decodeObservationSelection(payload);
    if (selection === null) return null;
    const begun = await this.beginObservationFocus.execute(LIGHT_SHALLOWS_OBSERVATION_CATALOG, selection);
    this.activeRequestId = begun.plan.requestId;
    this.activeSceneId = begun.plan.sceneId;
    this.activeTargetId = begun.plan.targetId;
    return {
      requestId: begun.plan.requestId,
      sceneId: begun.plan.sceneId,
      targetId: begun.plan.targetId,
      targetKind: begun.plan.targetKind,
      candidateCount: selection.candidates.length
    };
  }

  receiveCompletedEvent(payload: string): ObservationFocusCompletion | null {
    const event = decodeObservationFocusCompletedEvent(payload);
    if (event === null) return null;
    if (event.requestId !== this.activeRequestId || event.sceneId !== this.activeSceneId ||
        event.targetId !== this.activeTargetId) {
      throw new Error('观察聚焦完成事件不属于当前用户点选。');
    }
    this.activeRequestId = '';
    this.activeSceneId = '';
    this.activeTargetId = '';
    return createObservationFocusCompletion(
      event.requestId,
      event.sceneId,
      event.targetId,
      event.targetKind,
      event.zoomGestureCount,
      event.automaticPoseWrites,
      event.returnedControl,
      event.cardRequested,
      event.completionReason
    );
  }
}
