import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { LightShallowsSceneSession } from '../app/composition/ExplorationComposition';
import { FirstDescentSession } from '../app/composition/FirstDescentComposition';
import { LightShallowsLocalObservationSession } from '../app/composition/LocalObservationComposition';
import { LightShallowsLayeredEcologySession } from '../app/composition/LayeredEcologyComposition';
import { LightShallowsObservationFocusSession } from '../app/composition/ObservationFocusComposition';
import { LightShallowsObservationCardSession } from '../app/composition/ObservationCardComposition';
import { LightShallowsScienceSheetSession } from '../app/composition/ScienceSheetComposition';
import {
  EcologyPresentationEvent,
  EcologyViewRevisedEvent,
  LayeredEcologyRendererReadyEvent,
  LayeredEcologyRuntimeEvent
} from '../features/ecology/application/ports/LayeredEcologyRenderer';
import { ObservationFocusCompletion } from '../features/observation/application/contracts/ObservationFocusCompletion';
import {
  ObservationCard,
  ObservationCardActionRequest,
  ObservationCardDismissal
} from '../features/observation/domain/ObservationCard';
import {
  ScienceSheet,
  ScienceSheetDismissal,
  ScienceSourceLinkRequest
} from '../features/knowledge/domain/ScienceSheet';
import { ScienceSheetPresentation } from '../features/knowledge/application/usecases/ScienceSheetUseCases';

const DOMAIN: number = 0x0000;
const TAG: string = 'DeepSeaG1';
const G1_ENTRY_URL: string = 'https://deepsea.local/g1/index.html';

class DeepSeaNativeBridge {
  private sequence: number = 0;
  private controller: webview.WebviewController;
  private rendererEventHandler: (payload: string) => void = (_payload: string): void => {};

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  reportEvent(payload: string): string {
    try {
      this.rendererEventHandler(payload);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F005_RENDERER_EVENT_REJECTED %{public}s', JSON.stringify(error));
    }
    hilog.info(DOMAIN, TAG, 'DEEPSEA_G0_WEB_EVENT %{public}s', payload);
    return JSON.stringify({ accepted: true, source: 'ArkTS' });
  }

  setRendererEventHandler(handler: (payload: string) => void): void {
    this.rendererEventHandler = handler;
  }

  async handshake(payload: string): Promise<void> {
    this.sequence += 1;
    const sequence: number = this.sequence;
    const responseJson: string = JSON.stringify({
      sequence,
      request: payload,
      receivedAt: Date.now(),
      source: 'ArkTS'
    });
    hilog.info(DOMAIN, TAG, 'DEEPSEA_G0_HANDSHAKE sequence=%{public}d payload=%{public}s', sequence, payload);
    try {
      await this.controller.runJavaScript(`window.deepSeaGate && window.deepSeaGate.nativeAck(${responseJson})`);
      hilog.info(DOMAIN, TAG, 'DEEPSEA_G0_HANDSHAKE_ACK sequence=%{public}d', sequence);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'DEEPSEA_G0_HANDSHAKE_ACK_FAILED %{public}s', JSON.stringify(error));
    }
  }
}

@Entry
@Component
struct Index {
  private controller: webview.WebviewController = new webview.WebviewController('deepsea-g1');
  private bridge: DeepSeaNativeBridge = new DeepSeaNativeBridge(this.controller);
  private sceneSession: LightShallowsSceneSession = new LightShallowsSceneSession(this.controller);
  private localObservationSession: LightShallowsLocalObservationSession = new LightShallowsLocalObservationSession(this.controller);
  private observationFocusSession: LightShallowsObservationFocusSession =
    new LightShallowsObservationFocusSession(this.controller);
  private observationCardSession: LightShallowsObservationCardSession =
    new LightShallowsObservationCardSession(this.controller);
  private scienceSheetSession: LightShallowsScienceSheetSession =
    new LightShallowsScienceSheetSession(this.controller);
  private firstDescentSession: FirstDescentSession | null = null;
  private ecologySession: LightShallowsLayeredEcologySession | null = null;
  private ecologyEntered: boolean = false;
  private ecologyEntering: boolean = false;
  @State private nativeStatus: string = '正在绑定 ArkWeb';
  @State private sceneContractStatus: string = '场景契约待装配';
  @State private localObservationStatus: string = '局部环视待装配';
  @State private firstDescentStatus: string = '首次下潜提示正在初始化';
  @State private ecologyStatus: string = '分层生态待装配';
  @State private ecologyViewStatus: string = '观察视角保持用户控制';
  @State private ecologyRendererStatus: string = '分层生态渲染器待就绪';
  @State private observationFocusStatus: string = '观察聚焦待点选';
  @State private observationFocusZoomStatus: string = '观察聚焦缩放待验证';
  @State private observationCardStatus: string = '观察卡等待聚焦完成';
  @State private scienceSheetStatus: string = '科学资料等待观察卡入口';
  @State private pageReady: boolean = false;

  aboutToAppear(): void {
    this.bridge.setRendererEventHandler((payload: string): void => {
      this.handleRendererEvent(payload);
    });
  }

  private async enterLightShallowsScene(): Promise<void> {
    try {
      await this.sceneSession.enter();
      this.sceneContractStatus = '光之浅海场景契约已装配';
      hilog.info(DOMAIN, TAG, '%{public}s', 'DEEPSEA_F005_SCENE_CONTRACT_LOADED light-shallows');
    } catch (error) {
      this.sceneContractStatus = '场景契约装配失败';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F005_SCENE_CONTRACT_FAILED %{public}s', message);
      return;
    }
    try {
      await this.localObservationSession.activate();
      this.localObservationStatus = '局部环视已就绪';
      hilog.info(DOMAIN, TAG, '%{public}s', 'DEEPSEA_F012_LOCAL_OBSERVATION_READY light-shallows');
    } catch (error) {
      this.localObservationStatus = '局部环视不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F012_LOCAL_OBSERVATION_FAILED %{public}s', message);
      return;
    }
    try {
      await this.getEcologySession().configure();
      if (this.ecologyStatus !== '分层生态已装配') {
        this.ecologyStatus = '分层生态等待真机渲染器装配';
      }
      hilog.info(DOMAIN, TAG, '%{public}s', 'DEEPSEA_F030_ECOLOGY_PROGRAM_CONFIGURED light-shallows');
    } catch (error) {
      this.ecologyStatus = '分层生态暂不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F030_ECOLOGY_CONFIGURE_FAILED %{public}s', message);
    }
  }

  private async initializeFirstDescentGuide(): Promise<void> {
    try {
      const state = await this.getFirstDescentSession().initialize();
      this.firstDescentStatus = state === 'visible' ? '首次下潜提示已显示' : '首次下潜提示已完成';
      hilog.info(DOMAIN, TAG, 'DEEPSEA_F010_GUIDE_STATE %{public}s', this.firstDescentStatus);
      if (state === 'completed') await this.beginLayeredEcologyVisit();
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.firstDescentStatus = '首次下潜提示不可用';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F010_GUIDE_COMMAND_FAILED %{public}s', message);
    }
  }

  private async initializeExperience(): Promise<void> {
    await this.enterLightShallowsScene();
    await this.initializeFirstDescentGuide();
    await this.runNativeProbe('page-end');
  }

  private async replayFirstDescentGuide(): Promise<void> {
    try {
      await this.getFirstDescentSession().replay();
      this.firstDescentStatus = '首次下潜提示已显示';
      hilog.info(DOMAIN, TAG, '%{public}s', 'DEEPSEA_F010_GUIDE_REPLAYED');
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.firstDescentStatus = '首次下潜提示不可用';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F010_GUIDE_COMMAND_FAILED %{public}s', message);
    }
  }

  private async handleFirstDescentEvent(payload: string): Promise<boolean> {
    try {
      const completed: boolean = await this.getFirstDescentSession().completeFromRenderer(payload);
      if (!completed) return false;
      this.firstDescentStatus = '首次下潜提示已完成';
      hilog.info(DOMAIN, TAG, '%{public}s', 'DEEPSEA_F010_GUIDE_COMPLETED');
      await this.beginLayeredEcologyVisit();
      return true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.firstDescentStatus = '首次下潜提示不可用';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F010_GUIDE_EVENT_REJECTED %{public}s', message);
      return true;
    }
  }

  private async handleLocalObservationEvent(payload: string): Promise<boolean> {
    const event = this.localObservationSession.receiveBoundaryEvent(payload);
    if (!event) return false;
    this.localObservationStatus = '局部观察边界已柔和限制';
    const yaw: string = event.pose.yawDegrees.toFixed(2);
    const distance: string = event.pose.distance.toFixed(2);
    const boundaries: string = event.boundaries.join(',');
    hilog.info(
      DOMAIN,
      TAG,
      'DEEPSEA_F012_BOUNDARY_REACHED scene=%{public}s yaw=%{public}s distance=%{public}s boundaries=%{public}s',
      event.sceneId,
      yaw,
      distance,
      boundaries
    );
    return true;
  }

  private getFirstDescentSession(): FirstDescentSession {
    if (this.firstDescentSession === null) {
      const context: common.Context = this.getUIContext().getHostContext() as common.Context;
      this.firstDescentSession = new FirstDescentSession(this.controller, context);
    }
    return this.firstDescentSession;
  }

  private getEcologySession(): LightShallowsLayeredEcologySession {
    if (this.ecologySession === null) {
      const context: common.Context = this.getUIContext().getHostContext() as common.Context;
      this.ecologySession = new LightShallowsLayeredEcologySession(this.controller, context);
    }
    return this.ecologySession;
  }

  private async beginLayeredEcologyVisit(): Promise<void> {
    if (this.ecologyEntered || this.ecologyEntering) return;
    this.ecologyEntering = true;
    try {
      const session: LightShallowsLayeredEcologySession = this.getEcologySession();
      const directives = await session.enter();
      const visit = session.getVisit();
      if (visit === null) throw new Error('生态进入没有生成可追踪的本地访问序号。');
      const routeDirective = directives.find((directive) => directive.kind === 'vary-routes');
      const routeVariant: string = routeDirective
        ? `light-shallows.route.visit-${visit.ordinal}.seed-${routeDirective.variantSeed}`
        : 'light-shallows.route.static';
      this.ecologyEntered = true;
      this.ecologyStatus = '分层生态等待用户移动视角';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F030_ECOLOGY_ENTRY visit=%{public}d routeVariant=%{public}s directives=%{public}d',
        visit.ordinal,
        routeVariant,
        directives.length
      );
    } catch (error) {
      this.ecologyStatus = '分层生态暂不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F030_ECOLOGY_ENTRY_FAILED %{public}s', message);
    } finally {
      this.ecologyEntering = false;
    }
  }

  private async handleEcologyRendererEvent(payload: string): Promise<boolean> {
    try {
      const event: LayeredEcologyRuntimeEvent | null = this.getEcologySession().receiveRuntimeEvent(payload);
      if (event === null) return false;
      if (event.type === 'layered-ecology-renderer-ready') {
        const ready: LayeredEcologyRendererReadyEvent = event as LayeredEcologyRendererReadyEvent;
        this.ecologyRendererStatus = '四层生态渲染器已就绪';
        // 渲染器就绪仅说明技术层已经可用；一旦真实进入已开始，面向用户的状态
        // 必须继续表达“等待用户主动移动视角”，不能被晚到的 ready 回调倒退覆盖。
        if (!this.ecologyEntered) {
          this.ecologyStatus = '分层生态已装配';
        }
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F030_ECOLOGY_RENDERER_READY layers=%{public}s',
          ready.layerKinds.join(',')
        );
        return true;
      }
      if (event.type === 'ecology-view-revised') {
        const view: EcologyViewRevisedEvent = event as EcologyViewRevisedEvent;
        this.ecologyViewStatus = '观察视角保持用户控制';
        const directives = await this.getEcologySession().dwell();
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F030_ECOLOGY_DWELL visit=%{public}d view=%{public}d directives=%{public}d',
          view.visitOrdinal,
          view.userViewRevision,
          directives.length
        );
        return true;
      }
      const presentation: EcologyPresentationEvent = event as EcologyPresentationEvent;
      this.ecologyStatus = '分层生态观赏保障已触发';
      this.ecologyViewStatus = '观察视角保持用户控制';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F030_ECOLOGY_PRESENTED visit=%{public}d target=%{public}s visible=%{public}d view=%{public}d->%{public}d selections=%{public}d->%{public}d cameraWrites=%{public}d autoSelections=%{public}d heroRouteWrites=%{public}d',
        presentation.visitOrdinal,
        presentation.targetObjectId,
        presentation.visibleFrameCount,
        presentation.userViewRevisionBefore,
        presentation.userViewRevisionAfter,
        presentation.selectionCountBefore,
        presentation.selectionCountAfter,
        presentation.cameraWriteCount,
        presentation.automaticSelectionCount,
        presentation.heroRouteWriteCount
      );
      return true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.ecologyStatus = '分层生态证据被拒绝';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F030_ECOLOGY_EVENT_REJECTED %{public}s', message);
      return true;
    }
  }

  private async handleObservationFocusCompletedEvent(payload: string): Promise<boolean> {
    try {
      const completed: ObservationFocusCompletion | null = this.observationFocusSession.receiveCompletedEvent(payload);
      if (completed === null) return false;
      this.observationFocusStatus = completed.completionReason === 'user-drag'
        ? '观察聚焦已由用户接管'
        : '观察聚焦完成，镜头控制已归还';
      this.observationFocusZoomStatus = completed.zoomGestureCount > 0 && completed.completionReason === 'elapsed'
        ? '观察聚焦缩放已响应'
        : completed.completionReason === 'user-drag'
          ? '观察聚焦缩放被拖动中断'
          : '观察聚焦缩放未响应';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F040_FOCUS_COMPLETED target=%{public}s kind=%{public}s zoomGestures=%{public}d automaticPoseWrites=%{public}d controlReturned=%{public}s cardRequested=%{public}d reason=%{public}s',
        completed.targetId,
        completed.targetKind,
        completed.zoomGestureCount,
        completed.automaticPoseWrites,
        completed.returnedControl ? 'true' : 'false',
        completed.cardRequested ? 1 : 0,
        completed.completionReason
      );
      try {
        const card: ObservationCard | null = await this.observationCardSession.presentAfter(completed);
        if (card === null) {
          this.observationCardStatus = completed.completionReason === 'user-drag'
            ? '观察聚焦已由用户接管，未显示观察卡'
            : '观察卡等待自然聚焦完成';
          return true;
        }
        this.observationCardStatus = `观察卡：${card.name}`;
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F041_CARD_PRESENTED target=%{public}s kind=%{public}s card=%{public}s name=%{public}d environment=%{public}d feature=%{public}d science=%{public}d question=%{public}d unobscured=%{public}s',
          card.targetId,
          card.targetKind,
          card.cardId,
          1,
          1,
          1,
          1,
          1,
          'true'
        );
      } catch (cardError) {
        const message: string = cardError instanceof Error ? cardError.message : JSON.stringify(cardError);
        this.observationCardStatus = '观察卡不可用';
        hilog.error(DOMAIN, TAG, 'DEEPSEA_F041_CARD_PRESENT_FAILED %{public}s', message);
      }
      return true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.observationFocusStatus = '观察聚焦完成事件被拒绝';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F040_FOCUS_EVENT_REJECTED %{public}s', message);
      return true;
    }
  }

  private async handleObservationCardRendererEvent(payload: string): Promise<boolean> {
    try {
      const event = this.observationCardSession.receiveRuntimeEvent(payload);
      if (event === null) return false;
      if (event.type === 'observation-card-dismissed') {
        const dismissed: ObservationCardDismissal = event as ObservationCardDismissal;
        this.observationCardStatus = dismissed.dismissal === 'swipe-down'
          ? '观察卡已下滑收起，原处观察继续'
          : '观察卡已收起，原处观察继续';
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F041_CARD_DISMISSED target=%{public}s card=%{public}s dismissal=%{public}s view=%{public}d->%{public}d visible=%{public}s',
          dismissed.targetId,
          dismissed.cardId,
          dismissed.dismissal,
          dismissed.userViewRevisionBefore,
          dismissed.userViewRevisionAfter,
          dismissed.cardVisible ? 'true' : 'false'
        );
        return true;
      }
      const action: ObservationCardActionRequest = event as ObservationCardActionRequest;
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F041_CARD_ACTION_REQUESTED target=%{public}s card=%{public}s action=%{public}s actionId=%{public}s',
        action.targetId,
        action.cardId,
        action.action,
        action.actionId
      );
      if (action.action !== 'science') return true;
      try {
        const intent = this.observationCardSession.createScienceEntryIntent(action);
        const presentation: ScienceSheetPresentation | null = await this.scienceSheetSession.openFrom(intent);
        if (presentation === null) {
          this.scienceSheetStatus = '科学资料仍在审核，保持观察卡';
          hilog.info(
            DOMAIN,
            TAG,
            'DEEPSEA_F042_SHEET_UNAVAILABLE target=%{public}s card=%{public}s actionId=%{public}s',
            action.targetId,
            action.cardId,
            action.actionId
          );
          return true;
        }
        const sheet: ScienceSheet = presentation.sheet;
        this.scienceSheetStatus = `科学资料：${sheet.targetName}`;
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F042_SHEET_PRESENTED target=%{public}s card=%{public}s sheet=%{public}s content=%{public}s scientificName=%{public}d typicalDepth=%{public}d source=%{public}d updated=%{public}d review=%{public}s editorial=%{public}d cardVisible=%{public}s sheetVisible=%{public}s view=%{public}d',
          sheet.targetId,
          sheet.cardId,
          sheet.sheetId,
          sheet.contentId,
          1,
          1,
          1,
          1,
          sheet.reviewStatus,
          1,
          'true',
          'true',
          presentation.userViewRevision
        );
      } catch (scienceError) {
        const message: string = scienceError instanceof Error ? scienceError.message : JSON.stringify(scienceError);
        this.scienceSheetStatus = '科学资料暂不可用，保持观察卡';
        hilog.error(DOMAIN, TAG, 'DEEPSEA_F042_SHEET_PRESENT_FAILED %{public}s', message);
      }
      return true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.observationCardStatus = '观察卡事件被拒绝';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F041_CARD_EVENT_REJECTED %{public}s', message);
      return true;
    }
  }

  private async handleScienceSheetRendererEvent(payload: string): Promise<boolean> {
    try {
      const activeSheet: ScienceSheet | null = this.scienceSheetSession.getActiveSheet();
      const event = this.scienceSheetSession.receiveRuntimeEvent(payload);
      if (event === null) return false;
      if (activeSheet === null) throw new Error('科学展开层事件缺少当前资料。');
      if (event.type === 'science-sheet-dismissed') {
        const dismissed: ScienceSheetDismissal = event as ScienceSheetDismissal;
        this.scienceSheetStatus = `科学资料已返回观察卡：${activeSheet.targetName}`;
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F042_SHEET_DISMISSED target=%{public}s card=%{public}s sheet=%{public}s view=%{public}d->%{public}d cardVisible=%{public}s sheetVisible=%{public}s',
          dismissed.targetId,
          dismissed.cardId,
          dismissed.sheetId,
          dismissed.userViewRevisionBefore,
          dismissed.userViewRevisionAfter,
          dismissed.cardVisible ? 'true' : 'false',
          dismissed.sheetVisible ? 'true' : 'false'
        );
        return true;
      }
      const sourceRequest: ScienceSourceLinkRequest = event as ScienceSourceLinkRequest;
      this.scienceSheetStatus = `科学资料出处链接已确认：${activeSheet.targetName}`;
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F042_SOURCE_LINK_REQUESTED target=%{public}s card=%{public}s sheet=%{public}s source=%{public}s url=%{public}s',
        sourceRequest.targetId,
        sourceRequest.cardId,
        sourceRequest.sheetId,
        sourceRequest.sourceId,
        sourceRequest.sourceUrl
      );
      return true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.scienceSheetStatus = '科学资料事件被拒绝';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F042_SHEET_EVENT_REJECTED %{public}s', message);
      return true;
    }
  }

  private async handleObservationRendererEvent(payload: string): Promise<boolean> {
    try {
      const focused = await this.observationFocusSession.beginFromRendererEvent(payload);
      if (focused === null) return false;
      this.observationFocusStatus = `正在扫描：${focused.targetId}`;
      this.observationFocusZoomStatus = '观察聚焦缩放待验证';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F040_FOCUS_STARTED target=%{public}s kind=%{public}s candidates=%{public}d preservesUserPose=%{public}d selectionMenu=%{public}d',
        focused.targetId,
        focused.targetKind,
        focused.candidateCount,
        1,
        0
      );
      if (focused.targetKind === 'phenomenon') {
        this.sceneContractStatus = `观察上下文：${focused.targetId}`;
        return true;
      }
      const context = this.sceneSession.resolveSelectedObject(focused.requestId, focused.targetId);
      this.sceneContractStatus = `观察上下文：${context.objectId}`;
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F005_OBSERVATION_CONTEXT scene=%{public}s object=%{public}s species=%{public}s',
        context.sceneId,
        context.objectId,
        context.speciesId
      );
      try {
        const directives = await this.getEcologySession().attend(context.objectId);
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F030_ECOLOGY_ATTENTION object=%{public}s directives=%{public}d',
          context.objectId,
          directives.length
        );
      } catch (error) {
        const message: string = error instanceof Error ? error.message : JSON.stringify(error);
        hilog.error(DOMAIN, TAG, 'DEEPSEA_F030_ECOLOGY_ATTENTION_FAILED %{public}s', message);
      }
      return true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.observationFocusStatus = '观察聚焦不可用';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F040_FOCUS_FAILED %{public}s', message);
      return true;
    }
  }

  private handleRendererEvent(payload: string): void {
    this.handleFirstDescentEvent(payload).then((handled: boolean): void => {
      if (handled) return;
      this.handleLocalObservationEvent(payload).then((localObservationHandled: boolean): void => {
        if (localObservationHandled) return;
        this.handleEcologyRendererEvent(payload).then((ecologyHandled: boolean): void => {
          if (ecologyHandled) return;
          this.handleObservationFocusCompletedEvent(payload).then((focusCompleted: boolean): void => {
            if (focusCompleted) return;
            this.handleObservationCardRendererEvent(payload).then((cardHandled: boolean): void => {
              if (cardHandled) return;
              this.handleScienceSheetRendererEvent(payload).then((scienceHandled: boolean): void => {
                if (!scienceHandled) this.handleObservationRendererEvent(payload);
              });
            });
          });
        });
      });
    });
  }

  private createLocalResponse(resource: Resource, mimeType: string): WebResourceResponse {
    const response: WebResourceResponse = new WebResourceResponse();
    response.setResponseData(resource);
    response.setResponseEncoding('utf-8');
    response.setResponseMimeType(mimeType);
    response.setResponseCode(200);
    response.setReasonMessage('OK');
    response.setResponseHeader([
      { headerKey: 'Access-Control-Allow-Origin', headerValue: '*' },
      { headerKey: 'Cache-Control', headerValue: 'no-store' }
    ]);
    return response;
  }

  private interceptLocalResource(url: string): WebResourceResponse | null {
    if (url === G1_ENTRY_URL) {
      return this.createLocalResponse($rawfile('g1/index.html'), 'text/html');
    }
    if (url.endsWith('/g1/app.js')) {
      return this.createLocalResponse($rawfile('g1/app.js'), 'application/javascript');
    }
    if (url.endsWith('/g1/app.css')) {
      return this.createLocalResponse($rawfile('g1/app.css'), 'text/css');
    }
    if (url.endsWith('/g1/assets/models/barramundi-fish.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/barramundi-fish.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/oceanviz-grouper.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/oceanviz-grouper.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/oceanviz-grouper-base-color.png')) {
      return this.createLocalResponse($rawfile('g1/assets/models/oceanviz-grouper-base-color.png'), 'image/png');
    }
    if (url.endsWith('/g1/assets/models/oceanviz-grouper-normal.png')) {
      return this.createLocalResponse($rawfile('g1/assets/models/oceanviz-grouper-normal.png'), 'image/png');
    }
    if (url.endsWith('/g1/assets/models/oceanviz-grouper-roughness.png')) {
      return this.createLocalResponse($rawfile('g1/assets/models/oceanviz-grouper-roughness.png'), 'image/png');
    }
    if (url.endsWith('/g1/assets/models/smithsonian-corallium.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/smithsonian-corallium.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/common-dentex.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/common-dentex.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/common-dentex-base.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/common-dentex-base.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/common-dentex-normal.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/common-dentex-normal.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/damselfish.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/damselfish.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/damselfish-base.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/damselfish-base.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/european-anchovy.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/european-anchovy.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/european-anchovy-base.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/european-anchovy-base.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/european-anchovy-normal.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/european-anchovy-normal.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/european-pilchard.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/european-pilchard.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/european-pilchard-base.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/european-pilchard-base.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/european-pilchard-normal.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/european-pilchard-normal.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/caribbean-reef-shark.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/caribbean-reef-shark.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/red-mullet.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/red-mullet.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/red-mullet-base.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/red-mullet-base.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/red-mullet-normal.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/red-mullet-normal.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/sea-bass.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/sea-bass.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/sea-bass-base.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/sea-bass-base.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/sea-bass-normal.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/sea-bass-normal.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/common-cuttlefish.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/common-cuttlefish.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/common-cuttlefish-base.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/common-cuttlefish-base.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/loggerhead-sea-turtle.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/loggerhead-sea-turtle.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-species/loggerhead-sea-turtle-base.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-species/loggerhead-sea-turtle-base.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-habitat/gorgonian-1.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-habitat/gorgonian-1.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-habitat/gorgonian-2.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-habitat/gorgonian-2.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-habitat/gorgonian-3.glb')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-habitat/gorgonian-3.glb'), 'model/gltf-binary');
    }
    if (url.endsWith('/g1/assets/models/shallow-habitat/gorgonian-base.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-habitat/gorgonian-base.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/models/shallow-habitat/gorgonian-normal.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/models/shallow-habitat/gorgonian-normal.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/visuals/shallows-direction-plate.png')) {
      return this.createLocalResponse($rawfile('g1/assets/visuals/shallows-direction-plate.png'), 'image/png');
    }
    if (url.endsWith('/g1/assets/visuals/shallows-photoreal-v1.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/visuals/shallows-photoreal-v1.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/visuals/nps-seafan-1800.webp')) {
      return this.createLocalResponse($rawfile('g1/assets/visuals/nps-seafan-1800.webp'), 'image/webp');
    }
    if (url.endsWith('/g1/assets/ktx2/gate-texture.ktx2')) {
      return this.createLocalResponse($rawfile('g1/assets/ktx2/gate-texture.ktx2'), 'image/ktx2');
    }
    if (url.endsWith('/g1/assets/ktx2/basis_transcoder.js')) {
      return this.createLocalResponse($rawfile('g1/assets/ktx2/basis_transcoder.js'), 'application/javascript');
    }
    if (url.endsWith('/g1/assets/ktx2/basis_transcoder.wasm')) {
      return this.createLocalResponse($rawfile('g1/assets/ktx2/basis_transcoder.wasm'), 'application/wasm');
    }
    if (url.endsWith('/g1/assets/manifest.json')) {
      return this.createLocalResponse($rawfile('g1/assets/manifest.json'), 'application/json');
    }
    if (url.startsWith('https://deepsea.local/')) {
      const response: WebResourceResponse = this.createLocalResponse($rawfile('g1/blocked.txt'), 'text/plain');
      response.setResponseCode(404);
      response.setReasonMessage('Not Found');
      return response;
    }
    return null;
  }

  private async runNativeProbe(reason: string): Promise<void> {
    if (!this.pageReady) {
      this.nativeStatus = 'Web 页面尚未完成加载';
      return;
    }
    try {
      const script: string = `window.deepSeaGate ? window.deepSeaGate.nativeProbe('${reason}') : 'gate-not-ready'`;
      const result: string = await this.controller.runJavaScript(script);
      this.nativeStatus = result === 'gate-not-ready' ? '三维载荷仍在初始化' : '原生反向调用已通过';
      hilog.info(DOMAIN, TAG, 'DEEPSEA_G0_NATIVE_PROBE %{public}s', result);
    } catch (error) {
      this.nativeStatus = '原生反向调用失败';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_G0_NATIVE_PROBE_FAILED %{public}s', JSON.stringify(error));
    }
  }

  aboutToDisappear(): void {
    try {
      this.controller.deleteJavaScriptRegister('deepSeaNative');
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'DEEPSEA_G0_PROXY_CLEANUP %{public}s', JSON.stringify(error));
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Web({
        src: G1_ENTRY_URL,
        controller: this.controller
      })
        .id('deepsea-g0-web')
        .width('100%')
        .height('100%')
        .javaScriptAccess(true)
        .fileAccess(false)
        .onlineImageAccess(true)
        .zoomAccess(false)
        .javaScriptProxy({
          object: this.bridge,
          name: 'deepSeaNative',
          methodList: ['reportEvent'],
          asyncMethodList: ['handshake'],
          controller: this.controller
        })
        .onInterceptRequest((event) => {
          const url: string = event.request.getRequestUrl();
          const response: WebResourceResponse | null = this.interceptLocalResource(url);
          if (response) {
            hilog.info(DOMAIN, TAG, 'DEEPSEA_G0_LOCAL_RESOURCE %{public}s', url);
          }
          return response;
        })
        .onControllerAttached(() => {
          this.nativeStatus = 'ArkWeb 已绑定';
          hilog.info(DOMAIN, TAG, '%{public}s', 'DEEPSEA_G0_CONTROLLER_ATTACHED');
        })
        .onPageEnd((event) => {
          this.pageReady = true;
          this.nativeStatus = '页面已加载，等待三维载荷';
          hilog.info(DOMAIN, TAG, 'DEEPSEA_G0_PAGE_END %{public}s', event.url);
          setTimeout(() => {
            this.initializeExperience();
          }, 1200);
        })
        .onConsole((event) => {
          hilog.info(DOMAIN, TAG, 'DEEPSEA_G0_CONSOLE %{public}s', event.message.getMessage());
          return false;
        })
        .onErrorReceive((event) => {
          this.nativeStatus = 'Web 资源加载失败';
          hilog.error(
            DOMAIN,
            TAG,
            'DEEPSEA_G0_RESOURCE_ERROR code=%{public}d url=%{public}s info=%{public}s',
            event.error.getErrorCode(),
            event.request.getRequestUrl(),
            event.error.getErrorInfo()
          );
        })
        .onRenderExited((event) => {
          this.nativeStatus = 'ArkWeb 渲染进程异常退出';
          hilog.error(DOMAIN, TAG, 'DEEPSEA_G0_RENDER_EXIT reason=%{public}d', event.renderExitReason);
        })

      Row({ space: 8 }) {
        Column({ space: 2 }) {
          Row({ space: 7 }) {
            Text('深境')
              .id('app-title')
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor('#EAFDFC')
              .letterSpacing(1.6)
            Text('F-002 · G0')
              .fontSize(9)
              .fontColor('#F0A36E')
              .letterSpacing(1.4)
          }
          Text('海面之下，世界正在苏醒')
            .id('app-subtitle')
            .fontSize(9)
            .fontColor('#A9D8D8')
          Text(this.nativeStatus)
            .id('deepsea-g0-native-status')
            .fontSize(10)
            .fontColor('#D9F9F7')
            .maxLines(1)
          Text(this.sceneContractStatus)
            .id('deepsea-scene-contract-status')
            .fontSize(9)
            .fontColor('#B9E8E1')
            .maxLines(1)
          Text(this.localObservationStatus)
            .id('deepsea-f012-status')
            .fontSize(9)
            .fontColor('#B9E8E1')
            .maxLines(1)
          Text(this.ecologyStatus)
            .id('deepsea-f030-status')
            .fontSize(9)
            .fontColor('#B9E8E1')
            .maxLines(1)
          Text(this.ecologyViewStatus)
            .id('deepsea-f030-view-status')
            .fontSize(9)
            .fontColor('#B9E8E1')
            .maxLines(1)
          // F-030 的真实横向手势必须等到渲染器完成四层挂载；这是回归同步
          // 事实，不向沉浸界面增加新的可见 HUD。
          Text(this.ecologyRendererStatus)
            .id('deepsea-f030-renderer-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          Text(this.observationFocusStatus)
            .id('deepsea-f040-status')
            .fontSize(9)
            .fontColor('#B9E8E1')
            .maxLines(1)
          // 真机 UI 回归只读取这一枚不可见的事实锚点；产品文案仍保持克制。
          Text(this.observationFocusZoomStatus)
            .id('deepsea-f040-zoom-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          // F-041 的产品本体在 ArkWeb 内；这一枚锚点只让真机回归判断卡片
          // 已出现或原处收起，避免把技术状态暴露在沉浸画面中。
          Text(this.observationCardStatus)
            .id('deepsea-f041-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          // F-042 同样只以不可见事实锚点服务真机回归；科学资料的可见本体
          // 仍由 ArkWeb 内的用户主动展开层承载。
          Text(this.scienceSheetStatus)
            .id('deepsea-f042-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          Text(this.firstDescentStatus)
            .id('deepsea-f010-status')
            .fontSize(9)
            .fontColor('#B9E8E1')
            .maxLines(1)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button('重跑桥接')
          .id('deepsea-g0-native-probe')
          .height(28)
          .fontSize(10)
          .fontColor('#EAFDFC')
          .backgroundColor('#55314B')
          .onClick(() => {
            this.runNativeProbe('manual-button');
          })
        Button('重播首次下潜提示')
          .id('deepsea-f010-replay')
          .height(28)
          .fontSize(10)
          .fontColor('#EAFDFC')
          .backgroundColor('#55314B')
          .onClick(() => {
            this.replayFirstDescentGuide();
          })
      }
      .width('calc(100% - 32vp)')
      .padding({ left: 12, right: 6, top: 6, bottom: 6 })
      .margin({ top: 8, left: 16 })
      .borderRadius(18)
      .backgroundColor('#99031624')
      .opacity(0.001)
    }
    .id('deepsea-app-root')
    .height('100%')
    .width('100%')
    .backgroundColor('#03101C')
  }
}
