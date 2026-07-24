import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { LightShallowsSceneSession } from '../app/composition/ExplorationComposition';
import { FirstDescentSession } from '../app/composition/FirstDescentComposition';
import {
  GuidedFirstDescentProgress,
  GuidedFirstDescentSession
} from '../app/composition/GuidedFirstDescentComposition';
import {
  OperationGuideProgress,
  OperationGuideSession
} from '../app/composition/OperationGuideComposition';
import {
  DepthNavigationProgress,
  DepthNavigationSession
} from '../app/composition/DepthNavigationComposition';
import {
  DepthSliceProgress,
  DepthSliceSession
} from '../app/composition/DepthSliceComposition';
import { LightShallowsArrivalSession } from '../app/composition/LightShallowsArrivalComposition';
import { LightShallowsLocalObservationSession } from '../app/composition/LocalObservationComposition';
import { LightShallowsLayeredEcologySession } from '../app/composition/LayeredEcologyComposition';
import { LightShallowsObservationFocusSession } from '../app/composition/ObservationFocusComposition';
import { LightShallowsObservationCardSession } from '../app/composition/ObservationCardComposition';
import { LightShallowsScienceSheetSession } from '../app/composition/ScienceSheetComposition';
import {
  TwilightDriftObservationCardSession,
  TwilightDriftObservationFocusSession,
  TwilightDriftSceneSession,
  TwilightDriftScienceSheetSession,
  TwilightDriftLayeredEcologySession,
  TwilightDriftLocalObservationSession,
  TwilightDriftTransitionSession
} from '../app/composition/TwilightDriftComposition';
import {
  MidnightFlowObservationCardSession,
  MidnightFlowObservationFocusSession,
  MidnightFlowSceneSession,
  MidnightFlowScienceSheetSession,
  MidnightFlowLayeredEcologySession,
  MidnightFlowLocalObservationSession,
  MidnightFlowTransitionSession
} from '../app/composition/MidnightFlowComposition';
import {
  AbyssalStillnessObservationCardSession,
  AbyssalStillnessObservationFocusSession,
  AbyssalStillnessSceneSession,
  AbyssalStillnessScienceSheetSession,
  AbyssalStillnessLayeredEcologySession,
  AbyssalStillnessLocalObservationSession,
  AbyssalStillnessTransitionSession
} from '../app/composition/AbyssalStillnessComposition';
import {
  EcologyPresentationEvent,
  EcologyViewRevisedEvent,
  LayeredEcologyRendererReadyEvent,
  LayeredEcologyRuntimeEvent
} from '../features/ecology/application/ports/LayeredEcologyRenderer';
import { LightShallowsArrivalRuntimeEvent } from '../features/ecology/application/ports/LightShallowsArrivalRenderer';
import { TwilightDriftRuntimeEvent } from '../features/ecology/application/ports/TwilightDriftRenderer';
import { MidnightFlowRuntimeEvent } from '../features/ecology/application/ports/MidnightFlowRenderer';
import { AbyssalStillnessRuntimeEvent } from '../features/ecology/application/ports/AbyssalStillnessRenderer';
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
import { GUIDED_FIRST_DESCENT } from '../features/journey/application/contracts/GuidedFirstDescent';
import { GuidedDescentZoneId } from '../features/journey/domain/GuidedFirstDescent';
import {
  decodeOperationGuideRendererEvent,
  OperationGuideRendererEvent
} from '../features/journey/application/ports/OperationGuidePresentation';
import { OperationGuideSceneId } from '../features/journey/domain/OperationGuide';
import {
  decodeDepthNavigationRendererEvent,
  DepthNavigationRendererEvent
} from '../features/exploration/application/ports/DepthNavigationRenderer';
import {
  decodeDepthSliceRendererEvent,
  DepthSliceRendererEvent,
  DepthSliceVisualReturnEvidence
} from '../features/exploration/application/ports/DepthSliceRenderer';
import {
  depthSliceBandAtDepth,
} from '../features/exploration/domain/DepthSlice';
import {
  DepthRevisitPlan,
  mainEcologyBandFor,
  MainEcologyBandId
} from '../features/exploration/domain/DepthNavigation';
import { VoyageTrailProgress, VoyageTrailSession } from '../app/composition/VoyageTrailComposition';
import {
  voyageTrailEnvironmentFor,
  voyageTrailTargetLabelFor
} from '../features/voyage/application/contracts/VoyageTrail';
import {
  AutomaticVoyageTrailInput,
  KeptMomentVoyageTrailInput,
  VoyageTrailNode
} from '../features/voyage/domain/VoyageTrail';
import { ObservationCardMemoryEntryIntent } from '../features/observation/application/contracts/ObservationCardMemoryEntry';

const DOMAIN: number = 0x0000;
const TAG: string = 'DeepSeaG1';
const G1_ENTRY_URL: string = 'https://deepsea.local/g1/index.html';

interface TwilightDriftEntryRequest {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  horizontalDistancePx: number;
  verticalDistancePx: number;
}

interface MidnightFlowEntryRequest {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  horizontalDistancePx: number;
  verticalDistancePx: number;
}

interface AbyssalStillnessEntryRequest {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  horizontalDistancePx: number;
  verticalDistancePx: number;
}

type EcologyZone = MainEcologyBandId;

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
  private twilightSceneSession: TwilightDriftSceneSession = new TwilightDriftSceneSession(this.controller);
  private twilightLocalObservationSession: TwilightDriftLocalObservationSession =
    new TwilightDriftLocalObservationSession(this.controller);
  private twilightObservationFocusSession: TwilightDriftObservationFocusSession =
    new TwilightDriftObservationFocusSession(this.controller);
  private twilightObservationCardSession: TwilightDriftObservationCardSession =
    new TwilightDriftObservationCardSession(this.controller);
  private twilightScienceSheetSession: TwilightDriftScienceSheetSession =
    new TwilightDriftScienceSheetSession(this.controller);
  private midnightSceneSession: MidnightFlowSceneSession = new MidnightFlowSceneSession(this.controller);
  private midnightLocalObservationSession: MidnightFlowLocalObservationSession =
    new MidnightFlowLocalObservationSession(this.controller);
  private midnightObservationFocusSession: MidnightFlowObservationFocusSession =
    new MidnightFlowObservationFocusSession(this.controller);
  private midnightObservationCardSession: MidnightFlowObservationCardSession =
    new MidnightFlowObservationCardSession(this.controller);
  private midnightScienceSheetSession: MidnightFlowScienceSheetSession =
    new MidnightFlowScienceSheetSession(this.controller);
  private abyssalSceneSession: AbyssalStillnessSceneSession = new AbyssalStillnessSceneSession(this.controller);
  private abyssalLocalObservationSession: AbyssalStillnessLocalObservationSession =
    new AbyssalStillnessLocalObservationSession(this.controller);
  private abyssalObservationFocusSession: AbyssalStillnessObservationFocusSession =
    new AbyssalStillnessObservationFocusSession(this.controller);
  private abyssalObservationCardSession: AbyssalStillnessObservationCardSession =
    new AbyssalStillnessObservationCardSession(this.controller);
  private abyssalScienceSheetSession: AbyssalStillnessScienceSheetSession =
    new AbyssalStillnessScienceSheetSession(this.controller);
  private firstDescentSession: FirstDescentSession | null = null;
  private guidedFirstDescentSession: GuidedFirstDescentSession = new GuidedFirstDescentSession();
  private operationGuideSession: OperationGuideSession | null = null;
  private depthNavigationSession: DepthNavigationSession | null = null;
  private depthSliceSession: DepthSliceSession | null = null;
  private voyageTrailSession: VoyageTrailSession | null = null;
  private lightShallowsArrivalSession: LightShallowsArrivalSession | null = null;
  private ecologySession: LightShallowsLayeredEcologySession | null = null;
  private twilightEcologySession: TwilightDriftLayeredEcologySession | null = null;
  private twilightTransitionSession: TwilightDriftTransitionSession | null = null;
  private midnightEcologySession: MidnightFlowLayeredEcologySession | null = null;
  private midnightTransitionSession: MidnightFlowTransitionSession | null = null;
  private abyssalEcologySession: AbyssalStillnessLayeredEcologySession | null = null;
  private abyssalTransitionSession: AbyssalStillnessTransitionSession | null = null;
  private arrivalBloomStarted: boolean = false;
  private ecologyEntered: boolean = false;
  private ecologyEntering: boolean = false;
  private twilightEcologyEntered: boolean = false;
  private twilightEcologyEntering: boolean = false;
  private twilightDriftEntering: boolean = false;
  private midnightEcologyEntered: boolean = false;
  private midnightEcologyEntering: boolean = false;
  private midnightFlowEntering: boolean = false;
  private abyssalEcologyEntered: boolean = false;
  private abyssalEcologyEntering: boolean = false;
  private abyssalStillnessEntering: boolean = false;
  private depthNavigationRevisiting: boolean = false;
  private depthNavigationPanelOpen: boolean = false;
  private activeEcologyZone: EcologyZone = 'light-shallows';
  @State private nativeStatus: string = '正在绑定 ArkWeb';
  @State private sceneContractStatus: string = '场景契约待装配';
  @State private localObservationStatus: string = '局部环视待装配';
  @State private firstDescentStatus: string = '首次下潜提示正在初始化';
  @State private guidedFirstDescentStatus: string = '首潜路线等待第一次主动下潜';
  @State private operationGuideStatus: string = '操作提示等待当前观察域就绪';
  @State private depthNavigationStatus: string = '连续深度仪等待真实抵达生态带';
  @State private depthSliceStatus: string = '深度切片等待当前生态观察域';
  @State private voyageTrailStatus: string = '深境航迹等待本地存档';
  @State private lightShallowsArrivalStatus: string = '光之浅海初始留白待装配';
  @State private twilightDriftStatus: string = '暮光漂流待用户继续下潜';
  @State private midnightFlowStatus: string = '午夜流域待用户继续下潜';
  @State private abyssalStillnessStatus: string = '深渊静域待用户继续下潜';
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
    try {
      this.lightShallowsArrivalStatus = '光之浅海初始留白准备中';
      await this.getLightShallowsArrivalSession().configure();
      hilog.info(DOMAIN, TAG, '%{public}s', 'DEEPSEA_F031_ARRIVAL_CONFIGURED light-shallows');
    } catch (error) {
      this.lightShallowsArrivalStatus = '光之浅海初始留白不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F031_ARRIVAL_CONFIGURE_FAILED %{public}s', message);
    }
  }

  private async initializeFirstDescentGuide(): Promise<void> {
    try {
      const state = await this.getFirstDescentSession().initialize();
      this.firstDescentStatus = state === 'visible' ? '首次下潜提示已显示' : '首次下潜提示已完成';
      hilog.info(DOMAIN, TAG, 'DEEPSEA_F010_GUIDE_STATE %{public}s', this.firstDescentStatus);
      if (state === 'completed') {
        await this.beginLightShallowsArrivalBloom('restored-progress');
        await this.beginLayeredEcologyVisit();
      }
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.firstDescentStatus = '首次下潜提示不可用';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F010_GUIDE_COMMAND_FAILED %{public}s', message);
    }
  }

  private async initializeExperience(): Promise<void> {
    await this.enterLightShallowsScene();
    await this.initializeFirstDescentGuide();
    await this.initializeVoyageTrail();
    await this.runNativeProbe('page-end');
  }

  private async initializeVoyageTrail(): Promise<void> {
    try {
      const progress: VoyageTrailProgress = await this.getVoyageTrailSession().initialize();
      this.voyageTrailStatus = `深境航迹已载入 ${progress.nodeCount} 个记忆节点`;
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F060_TRAIL_PRESENTED nodes=%{public}d persisted=%{public}d',
        progress.nodeCount,
        1
      );
    } catch (error) {
      this.voyageTrailStatus = '深境航迹暂不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F060_TRAIL_INITIALIZE_FAILED %{public}s', message);
    }
  }

  private async replayFirstDescentGuide(): Promise<void> {
    try {
      this.arrivalBloomStarted = false;
      this.lightShallowsArrivalStatus = '光之浅海初始留白准备中';
      await this.getLightShallowsArrivalSession().configure();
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
      if (this.activeEcologyZone === 'light-shallows') {
        this.startGuidedFirstDescent();
      }
      await this.beginLightShallowsArrivalBloom('first-descent');
      await this.beginLayeredEcologyVisit();
      return true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.firstDescentStatus = '首次下潜提示不可用';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F010_GUIDE_EVENT_REJECTED %{public}s', message);
      return true;
    }
  }

  /** F-013 与 F-010 完全隔离：此会话只保存当前域提示步骤，绝不接触首潜或生态进入状态。 */
  private getOperationGuideSession(): OperationGuideSession {
    if (this.operationGuideSession === null) {
      this.operationGuideSession = new OperationGuideSession(this.controller);
    }
    return this.operationGuideSession;
  }

  private operationGuideZoneName(sceneId: OperationGuideSceneId): string {
    switch (sceneId) {
      case 'twilight-drift':
        return '暮光漂流';
      case 'midnight-flow':
        return '午夜流域';
      case 'abyssal-stillness':
        return '深渊静域';
      default:
        return '光之浅海';
    }
  }

  /** 原生层也只接受已经由生态合同确认可观察的稳定域，不能相信转场起点的 activeEcologyZone。 */
  private isOperationGuideZoneStable(sceneId: OperationGuideSceneId): boolean {
    if (this.activeEcologyZone !== sceneId) return false;
    switch (sceneId) {
      case 'twilight-drift':
        return this.twilightDriftStatus === '暮光漂流生态已就绪';
      case 'midnight-flow':
        return this.midnightFlowStatus === '午夜流域生态已就绪';
      case 'abyssal-stillness':
        return this.abyssalStillnessStatus === '深渊静域生态已就绪';
      default:
        return this.lightShallowsArrivalStatus === '光之浅海生态已汇入';
    }
  }

  private updateOperationGuideStatus(progress: OperationGuideProgress): void {
    const zoneName: string = this.operationGuideZoneName(progress.sceneId);
    if (progress.state === 'completed') {
      this.operationGuideStatus = `操作提示已完成，仍在${zoneName}`;
      return;
    }
    if (progress.state === 'dismissed') {
      this.operationGuideStatus = `操作提示已结束，仍在${zoneName}`;
      return;
    }
    if (progress.nextStep === null) {
      this.operationGuideStatus = `操作提示等待${zoneName}下一步`;
      return;
    }
    this.operationGuideStatus = `操作提示：${zoneName} · ${progress.nextStep.instruction}`;
  }

  private async handleOperationGuideRendererEvent(payload: string): Promise<boolean> {
    const event: OperationGuideRendererEvent | null = decodeOperationGuideRendererEvent(payload);
    if (event === null) return false;
    try {
      if (!this.isOperationGuideZoneStable(event.sceneId)) {
        throw new Error('操作提示只能在当前已稳定的生态观察域重播。');
      }
      if (event.type === 'operation-guide-replay-requested') {
        const progress: OperationGuideProgress = await this.getOperationGuideSession().begin(event.sceneId);
        this.updateOperationGuideStatus(progress);
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F013_REPLAY_STARTED scene=%{public}s currentZone=%{public}s steps=%{public}d',
          event.sceneId,
          this.activeEcologyZone,
          progress.completedStepCount
        );
        return true;
      }
      if (event.type === 'operation-guide-action-performed') {
        if (event.stepId === null) throw new Error('操作提示动作缺少当前步骤。');
        const progress: OperationGuideProgress | null = await this.getOperationGuideSession().recordAction(
          event.runId,
          event.sceneId,
          event.stepId
        );
        if (progress === null) throw new Error('操作提示动作不属于当前会话。');
        this.updateOperationGuideStatus(progress);
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F013_STEP_COMPLETED scene=%{public}s step=%{public}s sequence=%{public}d',
          event.sceneId,
          event.stepId,
          progress.completedStepCount
        );
        if (progress.state === 'completed') {
          hilog.info(
            DOMAIN,
            TAG,
            'DEEPSEA_F013_REPLAY_COMPLETED scene=%{public}s steps=%{public}d currentZone=%{public}s',
            event.sceneId,
            progress.completedStepCount,
            this.activeEcologyZone
          );
        }
        return true;
      }
      const progress: OperationGuideProgress | null = await this.getOperationGuideSession().dismissGuide(
        event.runId,
        event.sceneId
      );
      if (progress === null) throw new Error('操作提示结束请求不属于当前会话。');
      this.updateOperationGuideStatus(progress);
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F013_REPLAY_EXITED scene=%{public}s completedSteps=%{public}d currentZone=%{public}s',
        event.sceneId,
        progress.completedStepCount,
        this.activeEcologyZone
      );
      return true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.operationGuideStatus = '操作提示不可用';
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F013_REPLAY_FAILED %{public}s', message);
      return true;
    }
  }

  private isDepthNavigationZoneStable(bandId: MainEcologyBandId): boolean {
    return this.isOperationGuideZoneStable(bandId);
  }

  private getDepthSliceSession(): DepthSliceSession {
    if (this.depthSliceSession === null) {
      this.depthSliceSession = new DepthSliceSession(this.controller, this.activeEcologyZone);
    }
    return this.depthSliceSession;
  }

  /** F-021 只能从 F-020 已展开的当前带进入，浏览焦点不能改变真实观察域。 */
  private async handleDepthSliceRendererEvent(payload: string): Promise<boolean> {
    const event: DepthSliceRendererEvent | null = decodeDepthSliceRendererEvent(payload);
    if (event === null) return false;
    try {
      if (event.currentBandId !== this.activeEcologyZone || this.depthNavigationRevisiting ||
          !this.isDepthNavigationZoneStable(event.currentBandId)) {
        throw new Error('深度切片请求不属于当前稳定观察域。');
      }
      if (event.type === 'depth-slice-open-requested') {
        if (!this.depthNavigationPanelOpen) {
          throw new Error('深度切片必须从已经展开的连续深度仪当前带进入。');
        }
        const navigationProgress: DepthNavigationProgress = await this.getDepthNavigationSession().dismissPanel();
        this.depthNavigationPanelOpen = false;
        this.updateDepthNavigationStatus(navigationProgress, '连续深度仪回到 ');
        const progress: DepthSliceProgress = await this.getDepthSliceSession().open(event.currentBandId);
        const origin = mainEcologyBandFor(progress.originBandId);
        this.depthSliceStatus = `深度切片已展开于 ${origin.name} ${origin.anchorDepthMeters}m · 典型关系非实时`;
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F021_SLICE_OPENED origin=%{public}s depth=%{public}d posePreserved=1',
          progress.originBandId,
          progress.originDepthMeters
        );
        return true;
      }
      if (event.type === 'depth-slice-browse-requested') {
        if (event.focusDepthMeters === null) throw new Error('深度切片浏览缺少目标深度。');
        const progress: DepthSliceProgress = await this.getDepthSliceSession().browse(
          event.currentBandId,
          event.focusDepthMeters
        );
        const focusBand = depthSliceBandAtDepth(progress.focusDepthMeters);
        this.depthSliceStatus = '深度切片已浏览完整剖面 · 当前典型关系已更新';
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F021_PROFILE_BROWSED origin=%{public}s focus=%{public}s depth=%{public}d sceneUnchanged=1',
          progress.originBandId,
          focusBand.id,
          progress.focusDepthMeters
        );
        return true;
      }
      if (event.returnEvidence === null) throw new Error('深度切片返回缺少观察姿态回执。');
      const progress: DepthSliceProgress = await this.getDepthSliceSession().dismiss(event.returnEvidence);
      const origin = mainEcologyBandFor(progress.originBandId);
      const evidence: DepthSliceVisualReturnEvidence = progress.returnEvidence as DepthSliceVisualReturnEvidence;
      this.depthSliceStatus = `深度切片已回到 ${origin.name} ${origin.anchorDepthMeters}m 的原处观察`;
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F021_RETURNED origin=%{public}s depth=%{public}d viewRevision=%{public}d->%{public}d yawCentidegrees=%{public}d->%{public}d distanceCentiunits=%{public}d->%{public}d',
        progress.originBandId,
        progress.originDepthMeters,
        evidence.originViewRevision,
        evidence.currentViewRevision,
        Math.round(evidence.originYawDegrees * 100),
        Math.round(evidence.currentYawDegrees * 100),
        Math.round(evidence.originDistance * 100),
        Math.round(evidence.currentDistance * 100)
      );
      return true;
    } catch (error) {
      this.depthSliceStatus = '深度切片暂不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F021_SLICE_FAILED %{public}s', message);
      return true;
    }
  }

  private resetRevisitedEcologyEntry(bandId: MainEcologyBandId): void {
    if (bandId === 'twilight-drift') {
      this.twilightEcologyEntered = false;
      this.twilightEcologyEntering = false;
      this.twilightDriftStatus = '暮光漂流生态正在重访';
      return;
    }
    if (bandId === 'midnight-flow') {
      this.midnightEcologyEntered = false;
      this.midnightEcologyEntering = false;
      this.midnightFlowStatus = '午夜流域生态正在重访';
      return;
    }
    if (bandId === 'abyssal-stillness') {
      this.abyssalEcologyEntered = false;
      this.abyssalEcologyEntering = false;
      this.abyssalStillnessStatus = '深渊静域生态正在重访';
      return;
    }
    this.ecologyEntered = false;
    this.ecologyEntering = false;
    // F-031 已经有真实 settled 事实；F-020 不重播首次生态汇入动画。
    this.lightShallowsArrivalStatus = '光之浅海生态已汇入';
  }

  private async loadDepthNavigationTargetScene(targetBandId: MainEcologyBandId): Promise<void> {
    const band = mainEcologyBandFor(targetBandId);
    this.depthNavigationStatus = `连续深度仪正在抵达${band.name} ${band.anchorDepthMeters}m`;
    if (targetBandId === 'twilight-drift') {
      await this.twilightSceneSession.enter();
      this.sceneContractStatus = '暮光漂流场景契约已装配';
      await this.twilightLocalObservationSession.activate();
      this.localObservationStatus = '暮光漂流局部环视已就绪';
      return;
    }
    if (targetBandId === 'midnight-flow') {
      await this.midnightSceneSession.enter();
      this.sceneContractStatus = '午夜流域场景契约已装配';
      await this.midnightLocalObservationSession.activate();
      this.localObservationStatus = '午夜流域局部环视已就绪';
      return;
    }
    if (targetBandId === 'abyssal-stillness') {
      await this.abyssalSceneSession.enter();
      this.sceneContractStatus = '深渊静域场景契约已装配';
      await this.abyssalLocalObservationSession.activate();
      this.localObservationStatus = '深渊静域局部环视已就绪';
      return;
    }
    await this.sceneSession.enter();
    this.sceneContractStatus = '光之浅海场景契约已装配';
    await this.localObservationSession.activate();
    this.localObservationStatus = '光之浅海局部环视已就绪';
  }

  private async revisitVisitedEcologyBand(plan: DepthRevisitPlan): Promise<void> {
    if (this.depthNavigationRevisiting) throw new Error('连续深度仪正在抵达另一个生态带。');
    const sourceBandId: MainEcologyBandId = this.activeEcologyZone;
    let visualSettled: boolean = false;
    this.depthNavigationRevisiting = true;
    try {
      await this.loadDepthNavigationTargetScene(plan.targetBandId);
      const progress: DepthNavigationProgress = await this.getDepthNavigationSession().settleRevisit(plan);
      visualSettled = true;
      // 只有 ArkWeb 已确认目标 3D 系统与场景契约一致，原生当前带才更新。
      this.activeEcologyZone = plan.targetBandId;
      this.resetRevisitedEcologyEntry(plan.targetBandId);
      await this.currentEcologySession().configure();
      this.ecologyStatus = '分层生态正在适配重访观察域';
      await this.beginLayeredEcologyVisit();
      this.updateDepthNavigationStatus(progress, '连续深度仪已抵达 ');
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F020_REVISIT_SETTLED source=%{public}s target=%{public}s depth=%{public}d visited=%{public}d cameraDirectives=%{public}d autoSelections=%{public}d',
        sourceBandId,
        plan.targetBandId,
        plan.targetDepthMeters,
        progress.visitedBandIds.length,
        0,
        0
      );
    } catch (error) {
      if (!visualSettled) {
        try {
          await this.getDepthNavigationSession().cancelRevisit(plan);
        } catch (cancelError) {
          hilog.error(DOMAIN, TAG, 'DEEPSEA_F020_REVISIT_CANCEL_FAILED %{public}s', JSON.stringify(cancelError));
        }
      }
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(message);
    } finally {
      this.depthNavigationRevisiting = false;
    }
  }

  /** F-020 接收的是连续深度选择；F-060 的航迹节点只提供入口，不改变记录规则。 */
  private async handleDepthNavigationRendererEvent(payload: string): Promise<boolean> {
    const event: DepthNavigationRendererEvent | null = decodeDepthNavigationRendererEvent(payload);
    if (event === null) return false;
    try {
      if (event.currentBandId !== this.activeEcologyZone || this.depthNavigationRevisiting) {
        throw new Error('连续深度仪请求不属于当前稳定观察域。');
      }
      if (event.type === 'depth-navigation-open-requested') {
        if (!this.isDepthNavigationZoneStable(event.currentBandId)) {
          throw new Error('连续深度仪只能在已经稳定的生态观察域打开。');
        }
        const progress: DepthNavigationProgress = await this.getDepthNavigationSession().openPanel(event.currentBandId);
        this.depthNavigationPanelOpen = true;
        this.updateDepthNavigationStatus(progress, '连续深度仪已展开于 ');
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F020_RAIL_OPENED current=%{public}s visited=%{public}d',
          event.currentBandId,
          progress.visitedBandIds.length
        );
        return true;
      }
      if (event.type === 'depth-navigation-dismiss-requested') {
        const progress: DepthNavigationProgress = await this.getDepthNavigationSession().dismissPanel();
        this.depthNavigationPanelOpen = false;
        this.updateDepthNavigationStatus(progress, '连续深度仪回到 ');
        hilog.info(DOMAIN, TAG, 'DEEPSEA_F020_RAIL_DISMISSED current=%{public}s', event.currentBandId);
        return true;
      }
      if (event.targetBandId === null) throw new Error('连续深度仪重访缺少目标生态带。');
      const plan: DepthRevisitPlan = await this.getDepthNavigationSession().beginRevisit(
        event.currentBandId,
        event.targetBandId
      );
      this.depthNavigationPanelOpen = false;
      if (event.source === 'voyage-trail') {
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F060_TRAIL_REVISIT_REQUESTED source=%{public}s target=%{public}s',
          event.source,
          event.targetBandId
        );
      }
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F020_REVISIT_REQUESTED source=%{public}s target=%{public}s depth=%{public}d',
        plan.sourceBandId,
        plan.targetBandId,
        plan.targetDepthMeters
      );
      await this.revisitVisitedEcologyBand(plan);
      return true;
    } catch (error) {
      this.depthNavigationStatus = '连续深度仪暂不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F020_REVISIT_FAILED %{public}s', message);
      return true;
    }
  }

  /** F-011 只在用户从浅海真正开始首潜后建立一次路线运行，不把重播提示伪造成重开旅程。 */
  private startGuidedFirstDescent(): void {
    const run = this.guidedFirstDescentSession.startFromFirstGesture(Date.now());
    const targetObservationMs: number = GUIDED_FIRST_DESCENT.stages[0].recommendedObservationWindowMs +
      GUIDED_FIRST_DESCENT.stages[1].recommendedObservationWindowMs +
      GUIDED_FIRST_DESCENT.stages[2].recommendedObservationWindowMs +
      GUIDED_FIRST_DESCENT.stages[3].recommendedObservationWindowMs;
    this.guidedFirstDescentStatus = '首潜正在光之浅海留出观察空间';
    hilog.info(
      DOMAIN,
      TAG,
      'DEEPSEA_F011_JOURNEY_STARTED program=%{public}s targetMinMs=%{public}d targetMaxMs=%{public}d targetMs=%{public}d cameraDirectives=%{public}d taskDirectives=%{public}d rewardDirectives=%{public}d',
      run.programId,
      GUIDED_FIRST_DESCENT.minimumDurationMs,
      GUIDED_FIRST_DESCENT.maximumDurationMs,
      targetObservationMs,
      0,
      0,
      0
    );
  }

  private getDepthNavigationSession(): DepthNavigationSession {
    if (this.depthNavigationSession === null) {
      this.depthNavigationSession = new DepthNavigationSession(this.controller, this.activeEcologyZone);
    }
    return this.depthNavigationSession;
  }

  private getVoyageTrailSession(): VoyageTrailSession {
    if (this.voyageTrailSession === null) {
      const context: common.Context = this.getUIContext().getHostContext() as common.Context;
      this.voyageTrailSession = new VoyageTrailSession(this.controller, context);
    }
    return this.voyageTrailSession;
  }

  private async recordAutomaticVoyageTrail(input: AutomaticVoyageTrailInput): Promise<void> {
    try {
      const progress: VoyageTrailProgress = await this.getVoyageTrailSession().recordAutomatic(input);
      this.voyageTrailStatus = `深境航迹已保留 ${progress.nodeCount} 个记忆节点`;
      if (progress.addedNode === null) {
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F060_TRAIL_NODE_ALREADY_PRESENT kind=%{public}s environment=%{public}s nodes=%{public}d',
          input.kind,
          input.environmentId,
          progress.nodeCount
        );
        return;
      }
      const node: VoyageTrailNode = progress.addedNode;
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F060_TRAIL_NODE_RECORDED kind=%{public}s node=%{public}s depth=%{public}d environment=%{public}s hero=%{public}s nodes=%{public}d',
        node.kind,
        node.id,
        node.depthMeters,
        node.environmentId,
        node.heroObjectId,
        progress.nodeCount
      );
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F060_TRAIL_PRESENTED nodes=%{public}d persisted=%{public}d',
        progress.nodeCount,
        1
      );
    } catch (error) {
      this.voyageTrailStatus = '深境航迹暂不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F060_TRAIL_RECORD_FAILED %{public}s', message);
    }
  }

  private async recordEcologyTurnInVoyageTrail(zoneId: GuidedDescentZoneId, settledEventId: string): Promise<void> {
    const environment = voyageTrailEnvironmentFor(zoneId);
    await this.recordAutomaticVoyageTrail({
      kind: 'ecology-turn',
      depthMeters: environment.depthMeters,
      environmentId: environment.id,
      environmentLabel: environment.label,
      heroObjectId: environment.heroObjectId,
      heroLabel: environment.heroLabel,
      emotionAnchor: environment.emotionAnchor,
      memoryAnchor: environment.arrivalMemoryAnchor,
      sourceVisitId: `${environment.id}.arrival`,
      sourceEventId: settledEventId,
      createdAtEpochMs: Date.now()
    });
  }

  private async recordKeyEncounterInVoyageTrail(
    environmentId: MainEcologyBandId,
    targetObjectId: string,
    visitId: string,
    eventId: string
  ): Promise<void> {
    const environment = voyageTrailEnvironmentFor(environmentId);
    const targetLabel: string = voyageTrailTargetLabelFor(targetObjectId);
    await this.recordAutomaticVoyageTrail({
      kind: 'key-encounter',
      depthMeters: environment.depthMeters,
      environmentId: environment.id,
      environmentLabel: environment.label,
      heroObjectId: targetObjectId,
      heroLabel: targetLabel,
      emotionAnchor: 'nearby-life',
      memoryAnchor: `${environment.label}里，${targetLabel}短暂进入记忆。`,
      sourceVisitId: visitId,
      sourceEventId: eventId,
      createdAtEpochMs: Date.now()
    });
  }

  private async recordKeptMomentInVoyageTrail(intent: ObservationCardMemoryEntryIntent): Promise<void> {
    const environment = voyageTrailEnvironmentFor(intent.sceneId);
    const progress: VoyageTrailProgress = await this.getVoyageTrailSession().recordKeptMoment({
      kind: 'kept-moment',
      depthMeters: environment.depthMeters,
      environmentId: environment.id,
      environmentLabel: environment.label,
      heroObjectId: intent.targetId,
      heroLabel: intent.targetName,
      emotionAnchor: environment.emotionAnchor,
      memoryAnchor: `留住此刻：${intent.targetName} 在 ${environment.label} 的这一刻。`,
      sourceVisitId: intent.requestId,
      sourceEventId: intent.entryId,
      createdAtEpochMs: Date.now()
    } as KeptMomentVoyageTrailInput);
    this.voyageTrailStatus = progress.addedNode === null
      ? `深境航迹已留住过这一刻 · ${progress.nodeCount} 个记忆节点`
      : `深境航迹已留住此刻 · ${progress.nodeCount} 个记忆节点`;
    if (progress.addedNode === null) {
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F061_MOMENT_ALREADY_PRESENT entry=%{public}s card=%{public}s target=%{public}s nodes=%{public}d',
        intent.entryId,
        intent.cardId,
        intent.targetId,
        progress.nodeCount
      );
      return;
    }
    const node: VoyageTrailNode = progress.addedNode;
    hilog.info(
      DOMAIN,
      TAG,
      'DEEPSEA_F061_MOMENT_RECORDED entry=%{public}s node=%{public}s depth=%{public}d environment=%{public}s target=%{public}s nodes=%{public}d',
      intent.entryId,
      node.id,
      node.depthMeters,
      node.environmentId,
      node.heroObjectId,
      progress.nodeCount
    );
  }

  private depthNavigationBandName(bandId: MainEcologyBandId): string {
    return mainEcologyBandFor(bandId).name;
  }

  private updateDepthNavigationStatus(progress: DepthNavigationProgress, prefix: string): void {
    const band = mainEcologyBandFor(progress.currentBandId);
    this.depthNavigationStatus = `${prefix}${band.name} ${band.anchorDepthMeters}m · 已抵达 ${progress.visitedBandIds.length}/4 带`;
  }

  /**
   * F-020 与 F-011 在同一真实 settled 回调处各自记账：前者只维护会话态连续
   * 深度，后者才维护首潜路线。任一方失败都不能撤销另一方已经确认的到达事实。
   */
  private async recordGuidedFirstDescentArrival(zoneId: GuidedDescentZoneId, settledEventId: string): Promise<void> {
    try {
      const depthProgress: DepthNavigationProgress = await this.getDepthNavigationSession().recordSettledBand(zoneId);
      this.updateDepthNavigationStatus(depthProgress, '连续深度仪已抵达 ');
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F020_BAND_SETTLED zone=%{public}s depth=%{public}d visited=%{public}d sessionOnly=%{public}d',
        zoneId,
        mainEcologyBandFor(zoneId).anchorDepthMeters,
        depthProgress.visitedBandIds.length,
        1
      );
    } catch (error) {
      this.depthNavigationStatus = '连续深度仪同步失败';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F020_BAND_SETTLE_FAILED %{public}s', message);
    }
    await this.recordEcologyTurnInVoyageTrail(zoneId, settledEventId);
    const progress: GuidedFirstDescentProgress | null =
      this.guidedFirstDescentSession.recordSettledZone(zoneId, Date.now());
    if (progress === null) return;
    const stage = progress.stage;
    const summary = progress.summary;
    hilog.info(
      DOMAIN,
      TAG,
      'DEEPSEA_F011_STAGE_ARRIVED sequence=%{public}d stage=%{public}s zone=%{public}s depth=%{public}d-%{public}d elapsedMs=%{public}d observationTargetMs=%{public}d',
      summary.completedStageCount,
      stage.id,
      stage.zoneId,
      stage.depthStartMeters,
      stage.depthEndMeters,
      summary.elapsedMs,
      stage.recommendedObservationWindowMs
    );
    if (summary.completedStageCount === GUIDED_FIRST_DESCENT.stages.length) {
      this.guidedFirstDescentStatus = '首潜四带路径已完成，可继续安静观察';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F011_JOURNEY_COMPLETED stages=%{public}d elapsedMs=%{public}d pace=%{public}s cameraDirectives=%{public}d taskDirectives=%{public}d rewardDirectives=%{public}d',
        summary.completedStageCount,
        summary.elapsedMs,
        summary.pace,
        summary.cameraDirectiveCount,
        summary.taskDirectiveCount,
        summary.rewardDirectiveCount
      );
      return;
    }
    if (stage.zoneId === 'light-shallows') {
      this.guidedFirstDescentStatus = '首潜正在光之浅海留出观察空间';
    } else if (stage.zoneId === 'twilight-drift') {
      this.guidedFirstDescentStatus = '首潜正在暮光漂流留出观察空间';
    } else {
      this.guidedFirstDescentStatus = '首潜正在午夜流域留出观察空间';
    }
  }

  private async handleLocalObservationEvent(payload: string): Promise<boolean> {
    const event = this.currentLocalObservationSession().receiveBoundaryEvent(payload);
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

  private getLightShallowsArrivalSession(): LightShallowsArrivalSession {
    if (this.lightShallowsArrivalSession === null) {
      this.lightShallowsArrivalSession = new LightShallowsArrivalSession(this.controller);
    }
    return this.lightShallowsArrivalSession;
  }

  /**
   * F-031 与 F-010 的边界：首潜只提供一次明确的用户意图；生态汇入由独立
   * 应用服务启动，既不移动相机，也不替用户点选对象。
   */
  private async beginLightShallowsArrivalBloom(reason: string): Promise<void> {
    if (this.arrivalBloomStarted) return;
    try {
      this.arrivalBloomStarted = true;
      this.lightShallowsArrivalStatus = '光之浅海生态正在汇入';
      await this.getLightShallowsArrivalSession().beginBloom();
      hilog.info(DOMAIN, TAG, 'DEEPSEA_F031_ARRIVAL_BLOOM_REQUESTED reason=%{public}s', reason);
    } catch (error) {
      this.arrivalBloomStarted = false;
      this.lightShallowsArrivalStatus = '光之浅海生态汇入不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F031_ARRIVAL_BLOOM_FAILED %{public}s', message);
    }
  }

  private getEcologySession(): LightShallowsLayeredEcologySession {
    if (this.ecologySession === null) {
      const context: common.Context = this.getUIContext().getHostContext() as common.Context;
      this.ecologySession = new LightShallowsLayeredEcologySession(this.controller, context);
    }
    return this.ecologySession;
  }

  private getTwilightEcologySession(): TwilightDriftLayeredEcologySession {
    if (this.twilightEcologySession === null) {
      const context: common.Context = this.getUIContext().getHostContext() as common.Context;
      this.twilightEcologySession = new TwilightDriftLayeredEcologySession(this.controller, context);
    }
    return this.twilightEcologySession;
  }

  private getTwilightTransitionSession(): TwilightDriftTransitionSession {
    if (this.twilightTransitionSession === null) {
      this.twilightTransitionSession = new TwilightDriftTransitionSession(this.controller);
    }
    return this.twilightTransitionSession;
  }

  private getMidnightEcologySession(): MidnightFlowLayeredEcologySession {
    if (this.midnightEcologySession === null) {
      const context: common.Context = this.getUIContext().getHostContext() as common.Context;
      this.midnightEcologySession = new MidnightFlowLayeredEcologySession(this.controller, context);
    }
    return this.midnightEcologySession;
  }

  private getMidnightTransitionSession(): MidnightFlowTransitionSession {
    if (this.midnightTransitionSession === null) {
      this.midnightTransitionSession = new MidnightFlowTransitionSession(this.controller);
    }
    return this.midnightTransitionSession;
  }

  private getAbyssalEcologySession(): AbyssalStillnessLayeredEcologySession {
    if (this.abyssalEcologySession === null) {
      const context: common.Context = this.getUIContext().getHostContext() as common.Context;
      this.abyssalEcologySession = new AbyssalStillnessLayeredEcologySession(this.controller, context);
    }
    return this.abyssalEcologySession;
  }

  private getAbyssalTransitionSession(): AbyssalStillnessTransitionSession {
    if (this.abyssalTransitionSession === null) {
      this.abyssalTransitionSession = new AbyssalStillnessTransitionSession(this.controller);
    }
    return this.abyssalTransitionSession;
  }

  private currentSceneSession():
    LightShallowsSceneSession | TwilightDriftSceneSession | MidnightFlowSceneSession | AbyssalStillnessSceneSession {
    switch (this.activeEcologyZone) {
      case 'twilight-drift':
        return this.twilightSceneSession;
      case 'midnight-flow':
        return this.midnightSceneSession;
      case 'abyssal-stillness':
        return this.abyssalSceneSession;
      default:
        return this.sceneSession;
    }
  }

  private currentLocalObservationSession():
    LightShallowsLocalObservationSession | TwilightDriftLocalObservationSession | MidnightFlowLocalObservationSession |
      AbyssalStillnessLocalObservationSession {
    switch (this.activeEcologyZone) {
      case 'twilight-drift':
        return this.twilightLocalObservationSession;
      case 'midnight-flow':
        return this.midnightLocalObservationSession;
      case 'abyssal-stillness':
        return this.abyssalLocalObservationSession;
      default:
        return this.localObservationSession;
    }
  }

  private currentEcologySession():
    LightShallowsLayeredEcologySession | TwilightDriftLayeredEcologySession | MidnightFlowLayeredEcologySession |
      AbyssalStillnessLayeredEcologySession {
    switch (this.activeEcologyZone) {
      case 'twilight-drift':
        return this.getTwilightEcologySession();
      case 'midnight-flow':
        return this.getMidnightEcologySession();
      case 'abyssal-stillness':
        return this.getAbyssalEcologySession();
      default:
        return this.getEcologySession();
    }
  }

  private currentObservationFocusSession():
    LightShallowsObservationFocusSession | TwilightDriftObservationFocusSession | MidnightFlowObservationFocusSession |
      AbyssalStillnessObservationFocusSession {
    switch (this.activeEcologyZone) {
      case 'twilight-drift':
        return this.twilightObservationFocusSession;
      case 'midnight-flow':
        return this.midnightObservationFocusSession;
      case 'abyssal-stillness':
        return this.abyssalObservationFocusSession;
      default:
        return this.observationFocusSession;
    }
  }

  private currentObservationCardSession():
    LightShallowsObservationCardSession | TwilightDriftObservationCardSession | MidnightFlowObservationCardSession |
      AbyssalStillnessObservationCardSession {
    switch (this.activeEcologyZone) {
      case 'twilight-drift':
        return this.twilightObservationCardSession;
      case 'midnight-flow':
        return this.midnightObservationCardSession;
      case 'abyssal-stillness':
        return this.abyssalObservationCardSession;
      default:
        return this.observationCardSession;
    }
  }

  private currentScienceSheetSession():
    LightShallowsScienceSheetSession | TwilightDriftScienceSheetSession | MidnightFlowScienceSheetSession |
      AbyssalStillnessScienceSheetSession {
    switch (this.activeEcologyZone) {
      case 'twilight-drift':
        return this.twilightScienceSheetSession;
      case 'midnight-flow':
        return this.midnightScienceSheetSession;
      case 'abyssal-stillness':
        return this.abyssalScienceSheetSession;
      default:
        return this.scienceSheetSession;
    }
  }

  private async beginLayeredEcologyVisit(): Promise<void> {
    const zone: EcologyZone = this.activeEcologyZone;
    const alreadyEntering: boolean = zone === 'twilight-drift'
      ? this.twilightEcologyEntered || this.twilightEcologyEntering
      : zone === 'midnight-flow'
        ? this.midnightEcologyEntered || this.midnightEcologyEntering
        : zone === 'abyssal-stillness'
          ? this.abyssalEcologyEntered || this.abyssalEcologyEntering
        : this.ecologyEntered || this.ecologyEntering;
    if (alreadyEntering) return;
    if (zone === 'twilight-drift') this.twilightEcologyEntering = true;
    if (zone === 'midnight-flow') this.midnightEcologyEntering = true;
    if (zone === 'abyssal-stillness') this.abyssalEcologyEntering = true;
    if (zone === 'light-shallows') this.ecologyEntering = true;
    try {
      const session = this.currentEcologySession();
      const directives = await session.enter();
      const visit = session.getVisit();
      if (visit === null) throw new Error('生态进入没有生成可追踪的本地访问序号。');
      const routeDirective = directives.find((directive) => directive.kind === 'vary-routes');
      const scenePrefix: string = zone;
      const routeVariant: string = routeDirective
        ? `${scenePrefix}.route.visit-${visit.ordinal}.seed-${routeDirective.variantSeed}`
        : `${scenePrefix}.route.static`;
      if (zone === 'twilight-drift') {
        this.twilightEcologyEntered = true;
        this.twilightDriftStatus = '暮光漂流生态已就绪';
      } else if (zone === 'midnight-flow') {
        this.midnightEcologyEntered = true;
        this.midnightFlowStatus = '午夜流域生态已就绪';
      } else if (zone === 'abyssal-stillness') {
        this.abyssalEcologyEntered = true;
        this.abyssalStillnessStatus = '深渊静域生态已就绪';
      } else {
        this.ecologyEntered = true;
      }
      this.ecologyStatus = '分层生态等待用户移动视角';
      if (zone === 'twilight-drift') {
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F032_ECOLOGY_ENTRY visit=%{public}d routeVariant=%{public}s directives=%{public}d',
          visit.ordinal,
          routeVariant,
          directives.length
        );
      } else if (zone === 'midnight-flow') {
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F033_ECOLOGY_ENTRY visit=%{public}d routeVariant=%{public}s directives=%{public}d',
          visit.ordinal,
          routeVariant,
          directives.length
        );
      } else if (zone === 'abyssal-stillness') {
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F034_ECOLOGY_ENTRY visit=%{public}d routeVariant=%{public}s directives=%{public}d',
          visit.ordinal,
          routeVariant,
          directives.length
        );
      } else {
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F030_ECOLOGY_ENTRY visit=%{public}d routeVariant=%{public}s directives=%{public}d',
          visit.ordinal,
          routeVariant,
          directives.length
        );
      }
    } catch (error) {
      this.ecologyStatus = zone === 'light-shallows' ? '分层生态暂不可用' : '深层生态暂不可用';
      if (zone === 'twilight-drift') this.twilightDriftStatus = '暮光漂流生态装配失败';
      if (zone === 'midnight-flow') this.midnightFlowStatus = '午夜流域生态装配失败';
      if (zone === 'abyssal-stillness') this.abyssalStillnessStatus = '深渊静域生态装配失败';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      const marker: string = zone === 'twilight-drift'
        ? 'DEEPSEA_F032_ECOLOGY_ENTRY_FAILED'
        : zone === 'midnight-flow'
          ? 'DEEPSEA_F033_ECOLOGY_ENTRY_FAILED'
          : zone === 'abyssal-stillness'
            ? 'DEEPSEA_F034_ECOLOGY_ENTRY_FAILED'
          : 'DEEPSEA_F030_ECOLOGY_ENTRY_FAILED';
      hilog.error(DOMAIN, TAG, '%{public}s %{public}s', marker, message);
    } finally {
      if (zone === 'twilight-drift') this.twilightEcologyEntering = false;
      if (zone === 'midnight-flow') this.midnightEcologyEntering = false;
      if (zone === 'abyssal-stillness') this.abyssalEcologyEntering = false;
      if (zone === 'light-shallows') this.ecologyEntering = false;
    }
  }

  /** F-032 只由用户第二次明确下潜启动；页面层只编排公开 application contract。 */
  private async beginTwilightDrift(): Promise<void> {
    if (this.twilightDriftEntering || this.activeEcologyZone === 'twilight-drift') return;
    this.twilightDriftEntering = true;
    try {
      this.twilightDriftStatus = '暮光漂流场景正在装配';
      this.activeEcologyZone = 'twilight-drift';
      this.twilightEcologyEntered = false;
      this.twilightEcologyEntering = false;
      await this.twilightSceneSession.enter();
      this.sceneContractStatus = '暮光漂流场景契约已装配';
      await this.twilightLocalObservationSession.activate();
      this.localObservationStatus = '暮光漂流局部环视已就绪';
      await this.getTwilightEcologySession().configure();
      this.ecologyStatus = '暮光四层生态等待真实渲染器装配';
      await this.getTwilightTransitionSession().configure();
      this.twilightDriftStatus = '暮光漂流真实三维生命流已就绪';
      await this.getTwilightTransitionSession().begin();
      hilog.info(DOMAIN, TAG, '%{public}s', 'DEEPSEA_F032_TWILIGHT_BEGIN_REQUESTED');
    } catch (error) {
      this.twilightDriftStatus = '暮光漂流暂不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F032_TWILIGHT_BEGIN_FAILED %{public}s', message);
    } finally {
      this.twilightDriftEntering = false;
    }
  }

  private async handleTwilightDriftEntryEvent(payload: string): Promise<boolean> {
    let candidate: TwilightDriftEntryRequest;
    try {
      candidate = JSON.parse(payload) as TwilightDriftEntryRequest;
    } catch (error) {
      return false;
    }
    if (candidate.type !== 'twilight-drift-entry-requested') return false;
    try {
      if (candidate.version !== 1 || candidate.sceneId !== 'light-shallows' ||
          typeof candidate.requestId !== 'string' || candidate.requestId.length === 0 ||
          !Number.isFinite(candidate.horizontalDistancePx) || !Number.isFinite(candidate.verticalDistancePx) ||
          candidate.verticalDistancePx < 96 || candidate.horizontalDistancePx < 0 ||
          candidate.horizontalDistancePx > candidate.verticalDistancePx * 0.45) {
        throw new Error('暮光漂流入口缺少一次明确、向下且近似垂直的用户手势。');
      }
      this.twilightDriftStatus = '暮光漂流入口已确认';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F032_TWILIGHT_ENTRY_REQUESTED vertical=%{public}d horizontal=%{public}d',
        Math.round(candidate.verticalDistancePx),
        Math.round(candidate.horizontalDistancePx)
      );
      await this.beginTwilightDrift();
      return true;
    } catch (error) {
      this.twilightDriftStatus = '暮光漂流入口被拒绝';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F032_TWILIGHT_ENTRY_REJECTED %{public}s', message);
      return true;
    }
  }

  private async handleTwilightDriftRuntimeEvent(payload: string): Promise<boolean> {
    if (this.activeEcologyZone !== 'twilight-drift') return false;
    try {
      const event: TwilightDriftRuntimeEvent | null = this.getTwilightTransitionSession().receiveRuntimeEvent(payload);
      if (event === null) return false;
      if (event.type === 'twilight-drift-ready') {
        this.twilightDriftStatus = '暮光漂流真实三维生命流已就绪';
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F032_TWILIGHT_READY duration=%{public}d cameraWrites=%{public}d autoSelections=%{public}d',
          event.transitionDurationMs,
          event.cameraWriteCount,
          event.automaticSelectionCount
        );
        return true;
      }
      if (event.type === 'twilight-drift-transition-started') {
        this.twilightDriftStatus = '暮光漂流正在显现透明生命';
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F032_TWILIGHT_STARTED duration=%{public}d cameraWrites=%{public}d autoSelections=%{public}d',
          event.transitionDurationMs,
          event.cameraWriteCount,
          event.automaticSelectionCount
        );
        return true;
      }
      this.twilightDriftStatus = '暮光漂流生命流已稳定';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F032_TWILIGHT_SETTLED elapsed=%{public}d species=%{public}d individuals=%{public}d lifeStream=%{public}d cameraWrites=%{public}d autoSelections=%{public}d heroRouteWrites=%{public}d',
        event.elapsedMs,
        event.visibleSpeciesCount,
        event.visibleIndividualCount,
        event.lifeStreamSubjectCount,
        event.cameraWriteCount,
        event.automaticSelectionCount,
        event.heroRouteWriteCount
      );
      await this.recordGuidedFirstDescentArrival('twilight-drift', event.eventId);
      await this.beginLayeredEcologyVisit();
      return true;
    } catch (error) {
      this.twilightDriftStatus = '暮光漂流事件被拒绝';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F032_TWILIGHT_EVENT_REJECTED %{public}s', message);
      return true;
    }
  }

  /** F-033 只由用户第三次明确下潜启动；页面层只编排公开 application contract。 */
  private async beginMidnightFlow(): Promise<void> {
    if (this.midnightFlowEntering || this.activeEcologyZone === 'midnight-flow') return;
    this.midnightFlowEntering = true;
    try {
      this.midnightFlowStatus = '午夜流域场景正在装配';
      this.activeEcologyZone = 'midnight-flow';
      this.midnightEcologyEntered = false;
      this.midnightEcologyEntering = false;
      await this.midnightSceneSession.enter();
      this.sceneContractStatus = '午夜流域场景契约已装配';
      await this.midnightLocalObservationSession.activate();
      this.localObservationStatus = '午夜流域局部环视已就绪';
      await this.getMidnightEcologySession().configure();
      this.ecologyStatus = '午夜四层生态等待真实渲染器装配';
      await this.getMidnightTransitionSession().configure();
      this.midnightFlowStatus = '午夜流域真实三维发光生命已就绪';
      await this.getMidnightTransitionSession().begin();
      hilog.info(DOMAIN, TAG, '%{public}s', 'DEEPSEA_F033_MIDNIGHT_BEGIN_REQUESTED');
    } catch (error) {
      this.midnightFlowStatus = '午夜流域暂不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F033_MIDNIGHT_BEGIN_FAILED %{public}s', message);
    } finally {
      this.midnightFlowEntering = false;
    }
  }

  private async handleMidnightFlowEntryEvent(payload: string): Promise<boolean> {
    let candidate: MidnightFlowEntryRequest;
    try {
      candidate = JSON.parse(payload) as MidnightFlowEntryRequest;
    } catch (error) {
      return false;
    }
    if (candidate.type !== 'midnight-flow-entry-requested') return false;
    try {
      if (candidate.version !== 1 || candidate.sceneId !== 'twilight-drift' ||
          typeof candidate.requestId !== 'string' || candidate.requestId.length === 0 ||
          !Number.isFinite(candidate.horizontalDistancePx) || !Number.isFinite(candidate.verticalDistancePx) ||
          candidate.verticalDistancePx < 96 || candidate.horizontalDistancePx < 0 ||
          candidate.horizontalDistancePx > candidate.verticalDistancePx * 0.45) {
        throw new Error('午夜流域入口缺少一次明确、向下且近似垂直的用户手势。');
      }
      this.midnightFlowStatus = '午夜流域入口已确认';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F033_MIDNIGHT_ENTRY_REQUESTED vertical=%{public}d horizontal=%{public}d',
        Math.round(candidate.verticalDistancePx),
        Math.round(candidate.horizontalDistancePx)
      );
      await this.beginMidnightFlow();
      return true;
    } catch (error) {
      this.midnightFlowStatus = '午夜流域入口被拒绝';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F033_MIDNIGHT_ENTRY_REJECTED %{public}s', message);
      return true;
    }
  }

  private async handleMidnightFlowRuntimeEvent(payload: string): Promise<boolean> {
    if (this.activeEcologyZone !== 'midnight-flow') return false;
    try {
      const event: MidnightFlowRuntimeEvent | null = this.getMidnightTransitionSession().receiveRuntimeEvent(payload);
      if (event === null) return false;
      if (event.type === 'midnight-flow-ready') {
        this.midnightFlowStatus = '午夜流域真实三维发光生命已就绪';
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F033_MIDNIGHT_READY duration=%{public}d cameraWrites=%{public}d autoSelections=%{public}d',
          event.transitionDurationMs,
          event.cameraWriteCount,
          event.automaticSelectionCount
        );
        return true;
      }
      if (event.type === 'midnight-flow-descending') {
        this.midnightFlowStatus = '午夜流域正在显现分层微光';
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F033_MIDNIGHT_DESCENDING duration=%{public}d cameraWrites=%{public}d autoSelections=%{public}d',
          event.transitionDurationMs,
          event.cameraWriteCount,
          event.automaticSelectionCount
        );
        return true;
      }
      this.midnightFlowStatus = '午夜流域发光生命已稳定';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F033_MIDNIGHT_SETTLED elapsed=%{public}d species=%{public}d individuals=%{public}d bioluminescent=%{public}d cameraWrites=%{public}d autoSelections=%{public}d heroRouteWrites=%{public}d',
        event.elapsedMs,
        event.visibleSpeciesCount,
        event.visibleIndividualCount,
        event.bioluminescentSubjectCount,
        event.cameraWriteCount,
        event.automaticSelectionCount,
        event.heroRouteWriteCount
      );
      await this.recordGuidedFirstDescentArrival('midnight-flow', event.eventId);
      await this.beginLayeredEcologyVisit();
      return true;
    } catch (error) {
      this.midnightFlowStatus = '午夜流域事件被拒绝';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F033_MIDNIGHT_EVENT_REJECTED %{public}s', message);
      return true;
    }
  }

  /** F-034 只由用户第四次明确下潜启动；页面层只编排公开 application contract。 */
  private async beginAbyssalStillness(): Promise<void> {
    if (this.abyssalStillnessEntering || this.activeEcologyZone === 'abyssal-stillness') return;
    this.abyssalStillnessEntering = true;
    try {
      this.abyssalStillnessStatus = '深渊静域场景正在装配';
      this.activeEcologyZone = 'abyssal-stillness';
      this.abyssalEcologyEntered = false;
      this.abyssalEcologyEntering = false;
      await this.abyssalSceneSession.enter();
      this.sceneContractStatus = '深渊静域场景契约已装配';
      await this.abyssalLocalObservationSession.activate();
      this.localObservationStatus = '深渊静域局部环视已就绪';
      await this.getAbyssalEcologySession().configure();
      this.ecologyStatus = '深渊四层生态等待真实渲染器装配';
      await this.getAbyssalTransitionSession().configure();
      this.abyssalStillnessStatus = '深渊静域真实三维地形与稀疏生命已就绪';
      await this.getAbyssalTransitionSession().begin();
      hilog.info(DOMAIN, TAG, '%{public}s', 'DEEPSEA_F034_ABYSSAL_BEGIN_REQUESTED');
    } catch (error) {
      this.abyssalStillnessStatus = '深渊静域暂不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F034_ABYSSAL_BEGIN_FAILED %{public}s', message);
    } finally {
      this.abyssalStillnessEntering = false;
    }
  }

  private async handleAbyssalStillnessEntryEvent(payload: string): Promise<boolean> {
    let candidate: AbyssalStillnessEntryRequest;
    try {
      candidate = JSON.parse(payload) as AbyssalStillnessEntryRequest;
    } catch (error) {
      return false;
    }
    if (candidate.type !== 'abyssal-stillness-entry-requested') return false;
    try {
      if (candidate.version !== 1 || candidate.sceneId !== 'midnight-flow' ||
          typeof candidate.requestId !== 'string' || candidate.requestId.length === 0 ||
          !Number.isFinite(candidate.horizontalDistancePx) || !Number.isFinite(candidate.verticalDistancePx) ||
          candidate.verticalDistancePx < 96 || candidate.horizontalDistancePx < 0 ||
          candidate.horizontalDistancePx > candidate.verticalDistancePx * 0.45) {
        throw new Error('深渊静域入口缺少一次明确、向下且近似垂直的用户手势。');
      }
      this.abyssalStillnessStatus = '深渊静域入口已确认';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F034_ABYSSAL_ENTRY_REQUESTED vertical=%{public}d horizontal=%{public}d',
        Math.round(candidate.verticalDistancePx),
        Math.round(candidate.horizontalDistancePx)
      );
      await this.beginAbyssalStillness();
      return true;
    } catch (error) {
      this.abyssalStillnessStatus = '深渊静域入口被拒绝';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F034_ABYSSAL_ENTRY_REJECTED %{public}s', message);
      return true;
    }
  }

  private async handleAbyssalStillnessRuntimeEvent(payload: string): Promise<boolean> {
    if (this.activeEcologyZone !== 'abyssal-stillness') return false;
    try {
      const event: AbyssalStillnessRuntimeEvent | null =
        this.getAbyssalTransitionSession().receiveRuntimeEvent(payload);
      if (event === null) return false;
      if (event.type === 'abyssal-stillness-ready') {
        this.abyssalStillnessStatus = '深渊静域真实三维地形与稀疏生命已就绪';
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F034_ABYSSAL_READY duration=%{public}d cameraWrites=%{public}d autoSelections=%{public}d',
          event.transitionDurationMs,
          event.cameraWriteCount,
          event.automaticSelectionCount
        );
        return true;
      }
      if (event.type === 'abyssal-stillness-descending') {
        this.abyssalStillnessStatus = '深渊静域正在显现地形与极慢粒子';
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F034_ABYSSAL_DESCENDING duration=%{public}d cameraWrites=%{public}d autoSelections=%{public}d',
          event.transitionDurationMs,
          event.cameraWriteCount,
          event.automaticSelectionCount
        );
        return true;
      }
      this.abyssalStillnessStatus = '深渊静域地形与稀疏生命已稳定';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F034_ABYSSAL_SETTLED elapsed=%{public}d species=%{public}d individuals=%{public}d terrainSubjects=%{public}d cameraWrites=%{public}d autoSelections=%{public}d heroRouteWrites=%{public}d',
        event.elapsedMs,
        event.visibleSpeciesCount,
        event.visibleIndividualCount,
        event.terrainSubjectCount,
        event.cameraWriteCount,
        event.automaticSelectionCount,
        event.heroRouteWriteCount
      );
      await this.recordGuidedFirstDescentArrival('abyssal-stillness', event.eventId);
      await this.beginLayeredEcologyVisit();
      return true;
    } catch (error) {
      this.abyssalStillnessStatus = '深渊静域事件被拒绝';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F034_ABYSSAL_EVENT_REJECTED %{public}s', message);
      return true;
    }
  }

  private async handleLightShallowsArrivalEvent(payload: string): Promise<boolean> {
    try {
      const event: LightShallowsArrivalRuntimeEvent | null =
        this.getLightShallowsArrivalSession().receiveRuntimeEvent(payload);
      if (event === null) return false;
      if (event.type === 'light-shallows-arrival-ready') {
        this.lightShallowsArrivalStatus = this.arrivalBloomStarted
          ? '光之浅海生态正在汇入'
          : '光之浅海初始留白已就绪';
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F031_ARRIVAL_READY quietSpecies=%{public}d cameraWrites=%{public}d autoSelections=%{public}d',
          event.quietVisibleSpeciesCount,
          event.cameraWriteCount,
          event.automaticSelectionCount
        );
        return true;
      }
      if (event.type === 'light-shallows-arrival-bloom-started') {
        this.lightShallowsArrivalStatus = '光之浅海生态正在汇入';
        hilog.info(
          DOMAIN,
          TAG,
          'DEEPSEA_F031_ARRIVAL_BLOOM_STARTED duration=%{public}d quietSpecies=%{public}d',
          event.bloomDurationMs,
          event.quietVisibleSpeciesCount
        );
        return true;
      }
      this.lightShallowsArrivalStatus = '光之浅海生态已汇入';
      hilog.info(
        DOMAIN,
        TAG,
        'DEEPSEA_F031_ARRIVAL_SETTLED elapsed=%{public}d species=%{public}d individuals=%{public}d habitat=%{public}d cameraWrites=%{public}d autoSelections=%{public}d heroRouteWrites=%{public}d',
        event.elapsedMs,
        event.visibleSpeciesCount,
        event.visibleIndividualCount,
        event.habitatSubjectCount,
        event.cameraWriteCount,
        event.automaticSelectionCount,
        event.heroRouteWriteCount
      );
      await this.recordGuidedFirstDescentArrival('light-shallows', event.eventId);
      return true;
    } catch (error) {
      this.lightShallowsArrivalStatus = '光之浅海生态汇入不可用';
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F031_ARRIVAL_EVENT_REJECTED %{public}s', message);
      return true;
    }
  }

  private async handleEcologyRendererEvent(payload: string): Promise<boolean> {
    try {
      const session = this.currentEcologySession();
      const event: LayeredEcologyRuntimeEvent | null = session.receiveRuntimeEvent(payload);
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
        const directives = await session.dwell();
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
      await this.recordKeyEncounterInVoyageTrail(
        this.activeEcologyZone,
        presentation.targetObjectId,
        presentation.visitId,
        presentation.eventId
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
      const completed: ObservationFocusCompletion | null = this.currentObservationFocusSession().receiveCompletedEvent(payload);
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
        const card: ObservationCard | null = await this.currentObservationCardSession().presentAfter(completed);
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
      const observationCardSession = this.currentObservationCardSession();
      const event = observationCardSession.receiveRuntimeEvent(payload);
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
      if (action.action === 'memory') {
        try {
          const intent = observationCardSession.createMemoryEntryIntent(action);
          await this.recordKeptMomentInVoyageTrail(intent);
        } catch (memoryError) {
          const message: string = memoryError instanceof Error ? memoryError.message : JSON.stringify(memoryError);
          this.voyageTrailStatus = '留住此刻暂不可用';
          hilog.error(DOMAIN, TAG, 'DEEPSEA_F061_MOMENT_RECORD_FAILED %{public}s', message);
        }
        return true;
      }
      if (action.action !== 'science') return true;
      try {
        const intent = observationCardSession.createScienceEntryIntent(action);
        const presentation: ScienceSheetPresentation | null = await this.currentScienceSheetSession().openFrom(intent);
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
      const scienceSheetSession = this.currentScienceSheetSession();
      const activeSheet: ScienceSheet | null = scienceSheetSession.getActiveSheet();
      const event = scienceSheetSession.receiveRuntimeEvent(payload);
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
      const focused = await this.currentObservationFocusSession().beginFromRendererEvent(payload);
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
      const context = this.currentSceneSession().resolveSelectedObject(focused.requestId, focused.targetId);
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
        const directives = await this.currentEcologySession().attend(context.objectId);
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

  private async dispatchRendererEvent(payload: string): Promise<void> {
    if (await this.handleDepthSliceRendererEvent(payload)) return;
    if (await this.handleDepthNavigationRendererEvent(payload)) return;
    if (await this.handleOperationGuideRendererEvent(payload)) return;
    if (await this.handleAbyssalStillnessEntryEvent(payload)) return;
    if (await this.handleMidnightFlowEntryEvent(payload)) return;
    if (await this.handleTwilightDriftEntryEvent(payload)) return;
    if (await this.handleAbyssalStillnessRuntimeEvent(payload)) return;
    if (await this.handleMidnightFlowRuntimeEvent(payload)) return;
    if (await this.handleTwilightDriftRuntimeEvent(payload)) return;
    if (await this.handleFirstDescentEvent(payload)) return;
    if (await this.handleLocalObservationEvent(payload)) return;
    if (await this.handleLightShallowsArrivalEvent(payload)) return;
    if (await this.handleEcologyRendererEvent(payload)) return;
    if (await this.handleObservationFocusCompletedEvent(payload)) return;
    if (await this.handleObservationCardRendererEvent(payload)) return;
    if (await this.handleScienceSheetRendererEvent(payload)) return;
    await this.handleObservationRendererEvent(payload);
  }

  private handleRendererEvent(payload: string): void {
    this.dispatchRendererEvent(payload).catch((error: Error): void => {
      hilog.error(DOMAIN, TAG, 'DEEPSEA_F005_RENDERER_EVENT_DISPATCH_FAILED %{public}s', error.message);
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
          // F-031 的产品本体是 ArkWeb 中真实三维生态从留白汇入；这一不可见
          // 锚点只供真机回归读取阶段，不向沉浸画面增加技术 HUD。
          Text(this.lightShallowsArrivalStatus)
            .id('deepsea-f031-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          // F-032 同样只暴露给真机回归读取状态；暮光带本体仍完全由 ArkWeb
          // 的真实三维生命流承载，不向用户增加工程 HUD。
          Text(this.twilightDriftStatus)
            .id('deepsea-f032-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          // F-033 的事实锚点同样不属于产品 HUD；它只让真机回归读取真实三维
          // 午夜水体和发光生命的阶段，不以技术文案覆盖沉浸画面。
          Text(this.midnightFlowStatus)
            .id('deepsea-f033-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          // F-034 同样只向真机回归暴露阶段锚点；产品画面始终由 ArkWeb 的真实
          // 地形、慢粒子和稀疏生命承载，不能增加工程 HUD。
          Text(this.abyssalStillnessStatus)
            .id('deepsea-f034-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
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
          // F-011 的路线状态同样只是回归事实锚点；首潜本体没有进度条、任务或
          // 倒计时，用户始终通过当前带内的真实观察和下一次主动下潜继续旅程。
          Text(this.guidedFirstDescentStatus)
            .id('deepsea-f011-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          // F-013 的产品本体是当前域内可见的 ArkWeb 设置入口与轻提示；此锚点
          // 仅记录它没有重置生态域的真机回归事实。
          Text(this.operationGuideStatus)
            .id('deepsea-f013-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          // F-020 的产品本体是 ArkWeb 内连续深度线；此锚点只让真机回归核对
          // 当前带、已抵达带与重访结束事实，不把深度仪重做成原生导航页。
          Text(this.depthNavigationStatus)
            .id('deepsea-f020-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          // F-021 的产品本体是 ArkWeb 上覆盖海洋但不停止实时画面的深度切片；
          // 这个锚点只用于真机核对原处返回，不能替代视觉审批。
          Text(this.depthSliceStatus)
            .id('deepsea-f021-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
            .maxLines(1)
          // F-060 的产品本体在 ArkWeb 深度仪内；原生锚点只记录本地存档与
          // 航迹投影确实完成，避免把记忆节点做成常驻 HUD。
          Text(this.voyageTrailStatus)
            .id('deepsea-f060-status')
            .width(1)
            .height(1)
            .fontSize(1)
            .fontColor('#00000000')
            .opacity(0.001)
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
      // 回归锚点必须继续留在可访问树中，但绝不能在 ArkWeb 之上截获用户的
      // 触摸；Transparent 让原生锚点与其下方的 Web 交互共同参与命中。
      .hitTestBehavior(HitTestMode.Transparent)
    }
    .id('deepsea-app-root')
    .height('100%')
    .width('100%')
    .backgroundColor('#03101C')
  }
}
