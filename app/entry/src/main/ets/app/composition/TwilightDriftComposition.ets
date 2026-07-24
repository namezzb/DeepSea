import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { TWILIGHT_DRIFT_SCENE } from '../../features/exploration/application/contracts/TwilightDriftScene';
import { ObservationContext, RendererEvent } from '../../features/exploration/application/ports/OceanRenderer';
import { EnterObservationScene, ResolveObservationContext } from '../../features/exploration/application/usecases/SceneUseCases';
import { ArkWebOceanRenderer } from '../../features/exploration/infrastructure/rendering/arkweb/ArkWebOceanRenderer';
import { TWILIGHT_DRIFT_LOCAL_OBSERVATION } from '../../features/journey/application/contracts/TwilightDriftLocalObservation';
import {
  decodeLocalObservationBoundaryEvent,
  LocalObservationActivation,
  LocalObservationBoundaryEvent
} from '../../features/journey/application/ports/LocalObservationNavigator';
import { ActivateLocalObservation } from '../../features/journey/application/usecases/LocalObservationUseCases';
import { ArkWebLocalObservationNavigator } from '../../features/journey/infrastructure/rendering/arkweb/ArkWebLocalObservationNavigator';
import { TWILIGHT_DRIFT_LAYERED_ECOLOGY } from '../../features/ecology/application/contracts/TwilightDriftLayeredEcology';
import { TWILIGHT_DRIFT } from '../../features/ecology/application/contracts/TwilightDrift';
import { EcologyVisitLedger } from '../../features/ecology/application/ports/EcologyVisitLedger';
import {
  decodeLayeredEcologyRuntimeEvent,
  LayeredEcologyRuntimeEvent
} from '../../features/ecology/application/ports/LayeredEcologyRenderer';
import {
  decodeTwilightDriftRuntimeEvent,
  TwilightDriftRuntimeEvent,
  validateTwilightDriftRuntimeReady,
  validateTwilightDriftRuntimeStarted,
  validateTwilightDriftSettled
} from '../../features/ecology/application/ports/TwilightDriftRenderer';
import { ApplyEcologySignal, ConfigureLayeredEcology } from '../../features/ecology/application/usecases/LayeredEcologyUseCases';
import { BeginTwilightDrift, ConfigureTwilightDrift } from '../../features/ecology/application/usecases/TwilightDriftUseCases';
import { EcologyDirective, EcologySignalType, EcologyVisit, LAYERED_ECOLOGY_VERSION } from '../../features/ecology/domain/LayeredEcology';
import { ArkPreferencesEcologyVisitLedger } from '../../features/ecology/infrastructure/persistence/arkdata/ArkPreferencesEcologyVisitLedger';
import { ArkWebLayeredEcologyRenderer } from '../../features/ecology/infrastructure/rendering/arkweb/ArkWebLayeredEcologyRenderer';
import { ArkWebTwilightDriftRenderer } from '../../features/ecology/infrastructure/rendering/arkweb/ArkWebTwilightDriftRenderer';
import { TWILIGHT_DRIFT_OBSERVATION_CATALOG } from '../../features/observation/application/contracts/TwilightDriftObservation';
import { TWILIGHT_DRIFT_OBSERVATION_CARD_CATALOG } from '../../features/observation/application/contracts/TwilightDriftObservationCards';
import {
  createObservationFocusCompletion,
  ObservationFocusCompletion
} from '../../features/observation/application/contracts/ObservationFocusCompletion';
import {
  createObservationCardScienceEntryIntent,
  ObservationCardScienceEntryIntent
} from '../../features/observation/application/contracts/ObservationCardScienceEntry';
import {
  createObservationCardMemoryEntryIntent,
  ObservationCardMemoryEntryIntent
} from '../../features/observation/application/contracts/ObservationCardMemoryEntry';
import {
  decodeObservationFocusCompletedEvent,
  decodeObservationSelection
} from '../../features/observation/application/ports/ObservationFocusRenderer';
import {
  decodeObservationCardRuntimeEvent,
  ObservationCardRuntimeEvent
} from '../../features/observation/application/ports/ObservationCardRenderer';
import { BeginObservationFocus } from '../../features/observation/application/usecases/ObservationFocusUseCases';
import { PresentObservationCard } from '../../features/observation/application/usecases/ObservationCardUseCases';
import { ObservationTargetKind } from '../../features/observation/domain/ObservationFocus';
import {
  ObservationCard,
  ObservationCardActionRequest,
  ObservationCardDismissal,
  validateObservationCardActionRequest,
  validateObservationCardDismissal
} from '../../features/observation/domain/ObservationCard';
import { ArkWebObservationFocusRenderer } from '../../features/observation/infrastructure/rendering/arkweb/ArkWebObservationFocusRenderer';
import { ArkWebObservationCardRenderer } from '../../features/observation/infrastructure/rendering/arkweb/ArkWebObservationCardRenderer';
import { TWILIGHT_DRIFT_SCIENCE_RECORDS } from '../../features/knowledge/application/contracts/TwilightDriftScienceRecords';
import {
  decodeScienceSheetRuntimeEvent,
  ScienceSheetRuntimeEvent
} from '../../features/knowledge/application/ports/ScienceSheetRenderer';
import { OpenScienceSheet, ScienceSheetPresentation } from '../../features/knowledge/application/usecases/ScienceSheetUseCases';
import {
  ScienceSheet,
  ScienceSheetDismissal,
  ScienceSourceLinkRequest,
  validateScienceSheetDismissal,
  validateScienceSourceLinkRequest
} from '../../features/knowledge/domain/ScienceSheet';
import { ArkWebScienceSheetRenderer } from '../../features/knowledge/infrastructure/rendering/arkweb/ArkWebScienceSheetRenderer';

/**
 * F-032 的组合根。所有 concrete ArkWeb／ArkData adapter 只在此装配；其余
 * 领域与 application 合同不依赖页面、Three.js 或系统实现。
 */
export class TwilightDriftSceneSession {
  private readonly renderer: ArkWebOceanRenderer;
  private readonly enterScene: EnterObservationScene;
  private readonly resolveObservation: ResolveObservationContext = new ResolveObservationContext();

  constructor(controller: webview.WebviewController) {
    this.renderer = new ArkWebOceanRenderer(controller);
    this.enterScene = new EnterObservationScene(this.renderer);
  }

  async enter(): Promise<RendererEvent> {
    return this.enterScene.execute(TWILIGHT_DRIFT_SCENE);
  }

  resolveSelectedObject(requestId: string, objectId: string): ObservationContext {
    return this.resolveObservation.execute(TWILIGHT_DRIFT_SCENE, {
      version: 1,
      type: 'object-hit',
      requestId,
      sceneId: TWILIGHT_DRIFT_SCENE.id,
      objectId
    });
  }
}

export class TwilightDriftLocalObservationSession {
  private readonly activateLocalObservation: ActivateLocalObservation;

  constructor(controller: webview.WebviewController) {
    this.activateLocalObservation = new ActivateLocalObservation(new ArkWebLocalObservationNavigator(controller));
  }

  async activate(): Promise<LocalObservationActivation> {
    return this.activateLocalObservation.execute(TWILIGHT_DRIFT_LOCAL_OBSERVATION);
  }

  receiveBoundaryEvent(payload: string): LocalObservationBoundaryEvent | null {
    const event: LocalObservationBoundaryEvent | null = decodeLocalObservationBoundaryEvent(payload);
    if (event !== null && event.sceneId !== TWILIGHT_DRIFT_LOCAL_OBSERVATION.sceneId) {
      throw new Error('暮光漂流局部观察事件不属于当前生态带。');
    }
    return event;
  }
}

export class TwilightDriftLayeredEcologySession {
  private readonly configureEcology: ConfigureLayeredEcology;
  private readonly applyEcologySignal: ApplyEcologySignal;
  private readonly visitLedger: EcologyVisitLedger;
  private configured: boolean = false;
  private currentVisit: EcologyVisit | null = null;
  private cueOrdinal: number = 0;
  private dwellAlreadyOffered: boolean = false;

  constructor(controller: webview.WebviewController, context: common.Context) {
    const renderer: ArkWebLayeredEcologyRenderer = new ArkWebLayeredEcologyRenderer(controller);
    this.configureEcology = new ConfigureLayeredEcology(renderer);
    this.applyEcologySignal = new ApplyEcologySignal(renderer);
    this.visitLedger = new ArkPreferencesEcologyVisitLedger(context);
  }

  async configure(): Promise<void> {
    await this.configureEcology.execute(TWILIGHT_DRIFT_LAYERED_ECOLOGY);
    this.configured = true;
  }

  async enter(): Promise<EcologyDirective[]> {
    this.requireConfigured();
    this.currentVisit = await this.visitLedger.nextVisit(TWILIGHT_DRIFT_LAYERED_ECOLOGY.sceneId);
    this.dwellAlreadyOffered = false;
    return this.apply(this.currentVisit.ordinal > 1 ? 'revisit' : 'entry', '');
  }

  async dwell(): Promise<EcologyDirective[]> {
    this.requireCurrentVisit();
    if (this.dwellAlreadyOffered) return [];
    this.dwellAlreadyOffered = true;
    return this.apply('dwell', '');
  }

  async attend(attentionObjectId: string): Promise<EcologyDirective[]> {
    this.requireCurrentVisit();
    return this.apply('attention', attentionObjectId);
  }

  getVisit(): EcologyVisit | null {
    return this.currentVisit;
  }

  receiveRuntimeEvent(payload: string): LayeredEcologyRuntimeEvent | null {
    const event: LayeredEcologyRuntimeEvent | null = decodeLayeredEcologyRuntimeEvent(payload);
    if (event === null) return null;
    if (event.sceneId !== TWILIGHT_DRIFT_LAYERED_ECOLOGY.sceneId ||
        event.programId !== TWILIGHT_DRIFT_LAYERED_ECOLOGY.id) {
      throw new Error('生态渲染器主动事件不属于当前暮光策展程序。');
    }
    if (event.type !== 'layered-ecology-renderer-ready') {
      const visit: EcologyVisit | null = this.currentVisit;
      if (visit === null || event.visitId !== visit.id || event.visitOrdinal !== visit.ordinal) {
        throw new Error('暮光生态渲染器主动事件不属于当前观察进入。');
      }
    }
    return event;
  }

  private requireConfigured(): void {
    if (!this.configured) throw new Error('暮光分层生态程序尚未装配。');
  }

  private requireCurrentVisit(): void {
    this.requireConfigured();
    if (this.currentVisit === null) throw new Error('暮光漂流尚未进入当前观察域。');
  }

  private async apply(type: EcologySignalType, attentionObjectId: string): Promise<EcologyDirective[]> {
    this.requireCurrentVisit();
    this.cueOrdinal += 1;
    return this.applyEcologySignal.execute(TWILIGHT_DRIFT_LAYERED_ECOLOGY, {
      version: LAYERED_ECOLOGY_VERSION,
      sceneId: TWILIGHT_DRIFT_LAYERED_ECOLOGY.sceneId,
      programId: TWILIGHT_DRIFT_LAYERED_ECOLOGY.id,
      visit: this.currentVisit as EcologyVisit,
      type,
      cueOrdinal: this.cueOrdinal,
      attentionObjectId
    });
  }
}

export class TwilightDriftTransitionSession {
  private readonly configureTwilight: ConfigureTwilightDrift;
  private readonly beginTwilight: BeginTwilightDrift;
  private configured: boolean = false;

  constructor(controller: webview.WebviewController) {
    const renderer: ArkWebTwilightDriftRenderer = new ArkWebTwilightDriftRenderer(controller);
    this.configureTwilight = new ConfigureTwilightDrift(renderer);
    this.beginTwilight = new BeginTwilightDrift(renderer);
  }

  async configure(): Promise<void> {
    await this.configureTwilight.execute(TWILIGHT_DRIFT);
    this.configured = true;
  }

  async begin(): Promise<void> {
    if (!this.configured) throw new Error('暮光漂流的真实三维生命流尚未装配。');
    await this.beginTwilight.execute(TWILIGHT_DRIFT);
  }

  receiveRuntimeEvent(payload: string): TwilightDriftRuntimeEvent | null {
    const event: TwilightDriftRuntimeEvent | null = decodeTwilightDriftRuntimeEvent(payload);
    if (event === null) return null;
    if (event.sceneId !== TWILIGHT_DRIFT.sceneId || event.programId !== TWILIGHT_DRIFT.id) {
      throw new Error('暮光漂流事件不属于当前观察域。');
    }
    if (event.type === 'twilight-drift-ready') validateTwilightDriftRuntimeReady(TWILIGHT_DRIFT, event);
    if (event.type === 'twilight-drift-transition-started') validateTwilightDriftRuntimeStarted(TWILIGHT_DRIFT, event);
    if (event.type === 'twilight-drift-settled') validateTwilightDriftSettled(TWILIGHT_DRIFT, event);
    return event;
  }
}

export interface TwilightFocusedObservation {
  requestId: string;
  sceneId: string;
  targetId: string;
  targetKind: ObservationTargetKind;
  candidateCount: number;
}

export class TwilightDriftObservationFocusSession {
  private readonly beginObservationFocus: BeginObservationFocus;
  private activeRequestId: string = '';
  private activeSceneId: string = '';
  private activeTargetId: string = '';

  constructor(controller: webview.WebviewController) {
    this.beginObservationFocus = new BeginObservationFocus(new ArkWebObservationFocusRenderer(controller));
  }

  async beginFromRendererEvent(payload: string): Promise<TwilightFocusedObservation | null> {
    const selection = decodeObservationSelection(payload);
    if (selection === null) return null;
    const begun = await this.beginObservationFocus.execute(TWILIGHT_DRIFT_OBSERVATION_CATALOG, selection);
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
      throw new Error('暮光观察聚焦完成事件不属于当前用户点选。');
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

export class TwilightDriftObservationCardSession {
  private readonly presentObservationCard: PresentObservationCard;
  private activeCard: ObservationCard | null = null;

  constructor(controller: webview.WebviewController) {
    this.presentObservationCard = new PresentObservationCard(new ArkWebObservationCardRenderer(controller));
  }

  async presentAfter(completion: ObservationFocusCompletion): Promise<ObservationCard | null> {
    if (this.activeCard !== null) throw new Error('上一张暮光观察卡尚未原处收起。');
    const card: ObservationCard | null = await this.presentObservationCard.execute(
      TWILIGHT_DRIFT_OBSERVATION_CARD_CATALOG,
      completion
    );
    if (card !== null) this.activeCard = card;
    return card;
  }

  receiveRuntimeEvent(payload: string): ObservationCardRuntimeEvent | null {
    const event: ObservationCardRuntimeEvent | null = decodeObservationCardRuntimeEvent(payload);
    if (event === null) return null;
    if (this.activeCard === null) throw new Error('暮光观察卡主动事件不属于当前会话。');
    const card: ObservationCard = this.activeCard;
    if (event.type === 'observation-card-dismissed') {
      validateObservationCardDismissal(card, event as ObservationCardDismissal);
      this.activeCard = null;
      return event;
    }
    validateObservationCardActionRequest(card, event as ObservationCardActionRequest);
    return event;
  }

  createScienceEntryIntent(request: ObservationCardActionRequest): ObservationCardScienceEntryIntent {
    if (this.activeCard === null) throw new Error('暮光科学资料入口不属于当前观察卡。');
    return createObservationCardScienceEntryIntent(this.activeCard, request);
  }

  /** “留住此刻”只把已校验的轻量意图交给 voyage，不泄漏当前卡片实体。 */
  createMemoryEntryIntent(request: ObservationCardActionRequest): ObservationCardMemoryEntryIntent {
    if (this.activeCard === null) throw new Error('暮光留住此刻入口不属于当前观察卡。');
    return createObservationCardMemoryEntryIntent(this.activeCard, request);
  }

  getActiveCard(): ObservationCard | null {
    return this.activeCard;
  }
}

export class TwilightDriftScienceSheetSession {
  private readonly openScienceSheet: OpenScienceSheet;
  private activeSheet: ScienceSheet | null = null;

  constructor(controller: webview.WebviewController) {
    this.openScienceSheet = new OpenScienceSheet(new ArkWebScienceSheetRenderer(controller));
  }

  async openFrom(intent: ObservationCardScienceEntryIntent): Promise<ScienceSheetPresentation | null> {
    if (this.activeSheet !== null) throw new Error('上一份暮光科学资料尚未返回观察卡。');
    const presentation: ScienceSheetPresentation | null = await this.openScienceSheet.execute(
      TWILIGHT_DRIFT_SCIENCE_RECORDS,
      intent
    );
    if (presentation !== null) this.activeSheet = presentation.sheet;
    return presentation;
  }

  receiveRuntimeEvent(payload: string): ScienceSheetRuntimeEvent | null {
    const event: ScienceSheetRuntimeEvent | null = decodeScienceSheetRuntimeEvent(payload);
    if (event === null) return null;
    if (this.activeSheet === null) throw new Error('暮光科学展开层主动事件不属于当前会话。');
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
