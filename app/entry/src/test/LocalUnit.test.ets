import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { LIGHT_SHALLOWS_SCENE } from '../main/ets/features/exploration/application/contracts/LightShallowsScene';
import { ABYSSAL_STILLNESS_SCENE } from '../main/ets/features/exploration/application/contracts/AbyssalStillnessScene';
import { ObservationContext, OceanRenderer, RendererEvent } from '../main/ets/features/exploration/application/ports/OceanRenderer';
import { EnterObservationScene, ResolveObservationContext } from '../main/ets/features/exploration/application/usecases/SceneUseCases';
import { SceneDocument, validateSceneDocument } from '../main/ets/features/exploration/domain/SceneDocument';
import { FirstDescentGuidePresentation, FirstDescentGuideProgress } from '../main/ets/features/journey/application/ports/FirstDescentGuide';
import { GUIDED_FIRST_DESCENT } from '../main/ets/features/journey/application/contracts/GuidedFirstDescent';
import { OPERATION_GUIDE } from '../main/ets/features/journey/application/contracts/OperationGuide';
import { LIGHT_SHALLOWS_LOCAL_OBSERVATION } from '../main/ets/features/journey/application/contracts/LightShallowsLocalObservation';
import {
  LocalObservationActivation,
  LocalObservationNavigator
} from '../main/ets/features/journey/application/ports/LocalObservationNavigator';
import {
  CompleteFirstDescentGuide,
  ReplayFirstDescentGuide,
  StartFirstDescentGuide
} from '../main/ets/features/journey/application/usecases/FirstDescentGuideUseCases';
import { ActivateLocalObservation } from '../main/ets/features/journey/application/usecases/LocalObservationUseCases';
import {
  initialLocalObservationPose,
  LocalObservationSpace,
  moveWithinLocalObservation
} from '../main/ets/features/journey/domain/LocalObservation';
import {
  recordGuidedDescentArrival,
  startGuidedFirstDescent,
  summarizeGuidedFirstDescent,
  validateGuidedFirstDescentProgram
} from '../main/ets/features/journey/domain/GuidedFirstDescent';
import {
  dismissOperationGuide,
  nextOperationGuideStep,
  recordOperationGuideAction,
  startOperationGuide,
  validateOperationGuideProgram
} from '../main/ets/features/journey/domain/OperationGuide';
import { decodeOperationGuideRendererEvent } from '../main/ets/features/journey/application/ports/OperationGuidePresentation';
import {
  createDepthNavigationState,
  dismissDepthNavigation,
  MAIN_ECOLOGY_BANDS,
  openDepthNavigation,
  recordSettledMainEcologyBand,
  requestDepthRevisit,
  settleDepthRevisit
} from '../main/ets/features/exploration/domain/DepthNavigation';
import { decodeDepthNavigationRendererEvent } from '../main/ets/features/exploration/application/ports/DepthNavigationRenderer';
import {
  browseDepthSlice,
  createDepthSliceState,
  depthSliceBandAtDepth,
  depthSliceDescriptorForDepth,
  dismissDepthSlice,
  openDepthSlice
} from '../main/ets/features/exploration/domain/DepthSlice';
import { decodeDepthSliceRendererEvent } from '../main/ets/features/exploration/application/ports/DepthSliceRenderer';
import { LIGHT_SHALLOWS_LAYERED_ECOLOGY } from '../main/ets/features/ecology/application/contracts/LightShallowsLayeredEcology';
import { ABYSSAL_STILLNESS_LAYERED_ECOLOGY } from '../main/ets/features/ecology/application/contracts/AbyssalStillnessLayeredEcology';
import { LIGHT_SHALLOWS_ARRIVAL } from '../main/ets/features/ecology/application/contracts/LightShallowsArrival';
import { TWILIGHT_DRIFT } from '../main/ets/features/ecology/application/contracts/TwilightDrift';
import { MIDNIGHT_FLOW } from '../main/ets/features/ecology/application/contracts/MidnightFlow';
import { ABYSSAL_STILLNESS } from '../main/ets/features/ecology/application/contracts/AbyssalStillness';
import { EcologyVisitLedger } from '../main/ets/features/ecology/application/ports/EcologyVisitLedger';
import {
  decodeLayeredEcologyRuntimeEvent,
  LayeredEcologyRenderer,
  LayeredEcologyRendererEvent
} from '../main/ets/features/ecology/application/ports/LayeredEcologyRenderer';
import { ApplyEcologySignal, ConfigureLayeredEcology } from '../main/ets/features/ecology/application/usecases/LayeredEcologyUseCases';
import {
  createVoyageTrailSnapshot,
  VoyageTrailSnapshot
} from '../main/ets/features/voyage/application/contracts/VoyageTrail';
import {
  VoyageTrailPresentation
} from '../main/ets/features/voyage/application/ports/VoyageTrailRenderer';
import { VoyageTrailStore } from '../main/ets/features/voyage/application/ports/VoyageTrailStore';
import {
  LoadVoyageTrail,
  PresentVoyageTrail,
  RecordAutomaticVoyageTrailNode,
  RecordKeptMomentVoyageTrailNode
} from '../main/ets/features/voyage/application/usecases/VoyageTrailUseCases';
import {
  AutomaticVoyageTrailInput,
  createVoyageTrailState,
  KeptMomentVoyageTrailInput,
  VoyageTrailNode,
  VoyageTrailState,
  recordAutomaticVoyageTrailNode,
  recordKeptMomentVoyageTrailNode
} from '../main/ets/features/voyage/domain/VoyageTrail';
import {
  decodeLightShallowsArrivalRuntimeEvent,
  LightShallowsArrivalRenderer,
  LightShallowsArrivalRendererEvent,
  validateLightShallowsArrivalBloomRuntimeStarted,
  validateLightShallowsArrivalSettled
} from '../main/ets/features/ecology/application/ports/LightShallowsArrivalRenderer';
import {
  BeginLightShallowsArrivalBloom,
  ConfigureLightShallowsArrival
} from '../main/ets/features/ecology/application/usecases/LightShallowsArrivalUseCases';
import {
  decodeTwilightDriftRuntimeEvent,
  TwilightDriftRenderer,
  TwilightDriftRendererEvent,
  validateTwilightDriftRuntimeReady,
  validateTwilightDriftRuntimeStarted,
  validateTwilightDriftSettled
} from '../main/ets/features/ecology/application/ports/TwilightDriftRenderer';
import {
  BeginTwilightDrift,
  ConfigureTwilightDrift
} from '../main/ets/features/ecology/application/usecases/TwilightDriftUseCases';
import {
  decodeMidnightFlowRuntimeEvent,
  MidnightFlowRenderer,
  MidnightFlowRendererEvent,
  validateMidnightFlowRuntimeDescending,
  validateMidnightFlowRuntimeReady,
  validateMidnightFlowSettled
} from '../main/ets/features/ecology/application/ports/MidnightFlowRenderer';
import {
  BeginMidnightFlow,
  ConfigureMidnightFlow
} from '../main/ets/features/ecology/application/usecases/MidnightFlowUseCases';
import {
  decodeAbyssalStillnessRuntimeEvent,
  AbyssalStillnessRenderer,
  AbyssalStillnessRendererEvent,
  validateAbyssalStillnessRuntimeDescending,
  validateAbyssalStillnessRuntimeReady,
  validateAbyssalStillnessSettled
} from '../main/ets/features/ecology/application/ports/AbyssalStillnessRenderer';
import {
  BeginAbyssalStillness,
  ConfigureAbyssalStillness
} from '../main/ets/features/ecology/application/usecases/AbyssalStillnessUseCases';
import {
  EcologyDirective,
  EcologySignal,
  EcologyVisit,
  LayeredEcologyProgram,
  validateLayeredEcologyProgram
} from '../main/ets/features/ecology/domain/LayeredEcology';
import { LightShallowsArrivalProgram } from '../main/ets/features/ecology/domain/LightShallowsArrival';
import { TwilightDriftProgram } from '../main/ets/features/ecology/domain/TwilightDrift';
import { MidnightFlowProgram } from '../main/ets/features/ecology/domain/MidnightFlow';
import {
  AbyssalStillnessProgram,
  validateAbyssalStillnessProgram
} from '../main/ets/features/ecology/domain/AbyssalStillness';
import { LIGHT_SHALLOWS_OBSERVATION_CATALOG } from '../main/ets/features/observation/application/contracts/LightShallowsObservation';
import { LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG } from '../main/ets/features/observation/application/contracts/LightShallowsObservationCards';
import { createObservationCardMemoryEntryIntent } from '../main/ets/features/observation/application/contracts/ObservationCardMemoryEntry';
import { createObservationCardScienceEntryIntent } from '../main/ets/features/observation/application/contracts/ObservationCardScienceEntry';
import { createObservationFocusCompletion } from '../main/ets/features/observation/application/contracts/ObservationFocusCompletion';
import {
  ObservationCard,
  ObservationCardDismissal,
  validateObservationCardActionRequest,
  validateObservationCardDismissal
} from '../main/ets/features/observation/domain/ObservationCard';
import {
  ObservationCardPresented,
  ObservationCardRenderer
} from '../main/ets/features/observation/application/ports/ObservationCardRenderer';
import {
  decodeObservationFocusCompletedEvent,
  ObservationFocusRenderer,
  ObservationFocusStarted
} from '../main/ets/features/observation/application/ports/ObservationFocusRenderer';
import { PresentObservationCard } from '../main/ets/features/observation/application/usecases/ObservationCardUseCases';
import { LIGHT_SHALLOWS_SCIENCE_RECORDS } from '../main/ets/features/knowledge/application/contracts/LightShallowsScienceRecords';
import { TWILIGHT_DRIFT_SCIENCE_RECORDS } from '../main/ets/features/knowledge/application/contracts/TwilightDriftScienceRecords';
import { MIDNIGHT_FLOW_SCIENCE_RECORDS } from '../main/ets/features/knowledge/application/contracts/MidnightFlowScienceRecords';
import {
  ScienceSheet,
  ScienceSheetDismissal,
  validateScienceRecordCatalog,
  validateScienceSheetDismissal,
  validateScienceSourceLinkRequest
} from '../main/ets/features/knowledge/domain/ScienceSheet';
import {
  ScienceSheetPresented,
  ScienceSheetRenderer
} from '../main/ets/features/knowledge/application/ports/ScienceSheetRenderer';
import {
  OpenScienceSheet,
  ScienceSheetPresentation
} from '../main/ets/features/knowledge/application/usecases/ScienceSheetUseCases';
import { BeginObservationFocus } from '../main/ets/features/observation/application/usecases/ObservationFocusUseCases';
import { ObservationFocusPlan } from '../main/ets/features/observation/domain/ObservationFocus';

class FakeOceanRenderer implements OceanRenderer {
  async loadScene(scene: SceneDocument): Promise<RendererEvent> {
    return { version: 1, type: 'scene-loaded', requestId: 'fake-load-1', sceneId: scene.id, objectId: '' };
  }

  async focusObject(sceneId: string, objectId: string): Promise<RendererEvent> {
    return { version: 1, type: 'object-focused', requestId: 'fake-focus-1', sceneId, objectId };
  }
}

class FakeFirstDescentProgress implements FirstDescentGuideProgress {
  completed: boolean = false;
  markedCount: number = 0;

  async hasCompleted(): Promise<boolean> {
    return this.completed;
  }

  async markCompleted(): Promise<void> {
    this.completed = true;
    this.markedCount += 1;
  }
}

class FakeFirstDescentPresentation implements FirstDescentGuidePresentation {
  shownCount: number = 0;
  hiddenCount: number = 0;

  async showGuide(): Promise<void> {
    this.shownCount += 1;
  }

  async hideGuide(): Promise<void> {
    this.hiddenCount += 1;
  }
}

class FakeLocalObservationNavigator implements LocalObservationNavigator {
  activationCount: number = 0;

  async activate(space: LocalObservationSpace): Promise<LocalObservationActivation> {
    this.activationCount += 1;
    return {
      version: 1,
      type: 'local-observation-ready',
      requestId: `fake-local-observation-${this.activationCount}`,
      sceneId: space.sceneId
    };
  }
}

class FakeLayeredEcologyRenderer implements LayeredEcologyRenderer {
  configuredProgramId: string = '';
  directives: EcologyDirective[] = [];
  cameraWriteCount: number = 0;
  automaticSelectionCount: number = 0;
  heroRouteWriteCount: number = 0;

  async configure(program: LayeredEcologyProgram): Promise<LayeredEcologyRendererEvent> {
    this.configuredProgramId = program.id;
    return {
      version: 1,
      type: 'layered-ecology-ready',
      requestId: 'fake-ecology-configure',
      sceneId: program.sceneId,
      programId: program.id,
      visitId: '',
      visitOrdinal: 0,
      directiveId: '',
      routeVariantId: '',
      cameraWriteCount: this.cameraWriteCount,
      automaticSelectionCount: this.automaticSelectionCount,
      heroRouteWriteCount: this.heroRouteWriteCount,
      visibleFrameCount: 0
    };
  }

  async apply(directive: EcologyDirective): Promise<LayeredEcologyRendererEvent> {
    this.directives.push(directive);
    return {
      version: 1,
      type: 'ecology-directive-applied',
      requestId: `fake-ecology-${this.directives.length}`,
      sceneId: directive.sceneId,
      programId: directive.programId,
      visitId: directive.visitId,
      visitOrdinal: directive.visitOrdinal,
      directiveId: directive.id,
      routeVariantId: directive.kind === 'vary-routes'
        ? `light-shallows.route.visit-${directive.visitOrdinal}.seed-${directive.variantSeed}`
        : '',
      cameraWriteCount: this.cameraWriteCount,
      automaticSelectionCount: this.automaticSelectionCount,
      heroRouteWriteCount: this.heroRouteWriteCount,
      visibleFrameCount: 0
    };
  }
}

class FakeLightShallowsArrivalRenderer implements LightShallowsArrivalRenderer {
  configuredProgramId: string = '';
  bloomStarted: boolean = false;

  async configure(program: LightShallowsArrivalProgram): Promise<LightShallowsArrivalRendererEvent> {
    this.configuredProgramId = program.id;
    return {
      version: 1,
      type: 'light-shallows-arrival-configured',
      requestId: 'fake-arrival-configure',
      sceneId: program.sceneId,
      programId: program.id,
      phase: 'quiet',
      bloomDurationMs: program.bloomDurationMs,
      quietVisibleSpeciesCount: 1,
      visibleSpeciesCount: 1,
      visibleIndividualCount: 1,
      habitatSubjectCount: 0,
      cameraWriteCount: 0,
      automaticSelectionCount: 0,
      heroRouteWriteCount: 0
    };
  }

  async beginBloom(program: LightShallowsArrivalProgram): Promise<LightShallowsArrivalRendererEvent> {
    this.bloomStarted = true;
    return {
      version: 1,
      type: 'light-shallows-arrival-bloom-started',
      requestId: 'fake-arrival-bloom',
      sceneId: program.sceneId,
      programId: program.id,
      phase: 'bloom',
      bloomDurationMs: program.bloomDurationMs,
      quietVisibleSpeciesCount: 1,
      visibleSpeciesCount: 1,
      visibleIndividualCount: 1,
      habitatSubjectCount: 0,
      cameraWriteCount: 0,
      automaticSelectionCount: 0,
      heroRouteWriteCount: 0
    };
  }
}

class FakeTwilightDriftRenderer implements TwilightDriftRenderer {
  configuredProgramId: string = '';
  transitionStarted: boolean = false;

  async configure(program: TwilightDriftProgram): Promise<TwilightDriftRendererEvent> {
    this.configuredProgramId = program.id;
    return {
      version: 1,
      type: 'twilight-drift-configured',
      requestId: 'fake-twilight-configure',
      sceneId: program.sceneId,
      programId: program.id,
      phase: 'ready',
      transitionDurationMs: program.transitionDurationMs,
      visibleSpeciesCount: 0,
      visibleIndividualCount: 0,
      lifeStreamSubjectCount: 0,
      cameraWriteCount: 0,
      automaticSelectionCount: 0,
      heroRouteWriteCount: 0
    };
  }

  async begin(program: TwilightDriftProgram): Promise<TwilightDriftRendererEvent> {
    this.transitionStarted = true;
    return {
      version: 1,
      type: 'twilight-drift-transition-started',
      requestId: 'fake-twilight-begin',
      sceneId: program.sceneId,
      programId: program.id,
      phase: 'transitioning',
      transitionDurationMs: program.transitionDurationMs,
      visibleSpeciesCount: 0,
      visibleIndividualCount: 0,
      lifeStreamSubjectCount: 0,
      cameraWriteCount: 0,
      automaticSelectionCount: 0,
      heroRouteWriteCount: 0
    };
  }
}

class FakeMidnightFlowRenderer implements MidnightFlowRenderer {
  configuredProgramId: string = '';
  descentStarted: boolean = false;

  async configure(program: MidnightFlowProgram): Promise<MidnightFlowRendererEvent> {
    this.configuredProgramId = program.id;
    return {
      version: 1,
      type: 'midnight-flow-configured',
      requestId: 'fake-midnight-configure',
      sceneId: program.sceneId,
      programId: program.id,
      phase: 'ready',
      transitionDurationMs: program.transitionDurationMs,
      visibleSpeciesCount: 0,
      visibleIndividualCount: 0,
      bioluminescentSubjectCount: 0,
      cameraWriteCount: 0,
      automaticSelectionCount: 0,
      heroRouteWriteCount: 0
    };
  }

  async begin(program: MidnightFlowProgram): Promise<MidnightFlowRendererEvent> {
    this.descentStarted = true;
    return {
      version: 1,
      type: 'midnight-flow-descending',
      requestId: 'fake-midnight-begin',
      sceneId: program.sceneId,
      programId: program.id,
      phase: 'descending',
      transitionDurationMs: program.transitionDurationMs,
      visibleSpeciesCount: 0,
      visibleIndividualCount: 0,
      bioluminescentSubjectCount: 0,
      cameraWriteCount: 0,
      automaticSelectionCount: 0,
      heroRouteWriteCount: 0
    };
  }
}

class FakeAbyssalStillnessRenderer implements AbyssalStillnessRenderer {
  configuredProgramId: string = '';
  descentStarted: boolean = false;

  async configure(program: AbyssalStillnessProgram): Promise<AbyssalStillnessRendererEvent> {
    this.configuredProgramId = program.id;
    return {
      version: 1,
      type: 'abyssal-stillness-configured',
      requestId: 'fake-abyssal-configure',
      sceneId: program.sceneId,
      programId: program.id,
      phase: 'ready',
      transitionDurationMs: program.transitionDurationMs,
      visibleSpeciesCount: 0,
      visibleIndividualCount: 0,
      terrainSubjectCount: 0,
      cameraWriteCount: 0,
      automaticSelectionCount: 0,
      heroRouteWriteCount: 0
    };
  }

  async begin(program: AbyssalStillnessProgram): Promise<AbyssalStillnessRendererEvent> {
    this.descentStarted = true;
    return {
      version: 1,
      type: 'abyssal-stillness-descending',
      requestId: 'fake-abyssal-begin',
      sceneId: program.sceneId,
      programId: program.id,
      phase: 'descending',
      transitionDurationMs: program.transitionDurationMs,
      visibleSpeciesCount: 0,
      visibleIndividualCount: 0,
      terrainSubjectCount: 0,
      cameraWriteCount: 0,
      automaticSelectionCount: 0,
      heroRouteWriteCount: 0
    };
  }
}

class FakeEcologyVisitLedger implements EcologyVisitLedger {
  private ordinal: number = 0;

  async nextVisit(sceneId: string): Promise<EcologyVisit> {
    this.ordinal += 1;
    return { id: `${sceneId}.visit.${this.ordinal}`, sceneId, ordinal: this.ordinal };
  }
}

class FakeVoyageTrailStore implements VoyageTrailStore {
  state: VoyageTrailState = createVoyageTrailState();
  saveCount: number = 0;

  async load(): Promise<VoyageTrailState> {
    return this.state;
  }

  async save(state: VoyageTrailState): Promise<void> {
    this.state = state;
    this.saveCount += 1;
  }
}

class FakeVoyageTrailPresentation implements VoyageTrailPresentation {
  latest: VoyageTrailSnapshot | null = null;
  presentCount: number = 0;

  async synchronize(snapshot: VoyageTrailSnapshot): Promise<void> {
    this.latest = snapshot;
    this.presentCount += 1;
  }
}

class FakeObservationFocusRenderer implements ObservationFocusRenderer {
  latestPlan: ObservationFocusPlan | null = null;

  async begin(plan: ObservationFocusPlan): Promise<ObservationFocusStarted> {
    this.latestPlan = plan;
    return {
      version: 1,
      type: 'observation-focus-started',
      requestId: plan.requestId,
      sceneId: plan.sceneId,
      targetId: plan.targetId,
      targetKind: plan.targetKind
    };
  }
}

class FakeObservationCardRenderer implements ObservationCardRenderer {
  latestCard: ObservationCard | null = null;

  async present(card: ObservationCard): Promise<ObservationCardPresented> {
    this.latestCard = card;
    return {
      version: 1,
      type: 'observation-card-presented',
      cardId: card.cardId,
      requestId: card.requestId,
      sceneId: card.sceneId,
      targetId: card.targetId,
      nameVisible: true,
      environmentVisible: true,
      featureVisible: true,
      scienceEntryVisible: true,
      memoryEntryVisible: true,
      questionEntryVisible: true,
      primarySubjectClear: true,
      userViewRevision: 5
    };
  }
}

class FakeScienceSheetRenderer implements ScienceSheetRenderer {
  latestSheet: ScienceSheet | null = null;

  async present(sheet: ScienceSheet): Promise<ScienceSheetPresented> {
    this.latestSheet = sheet;
    return {
      version: 1,
      type: 'science-sheet-presented',
      sheetId: sheet.sheetId,
      cardId: sheet.cardId,
      requestId: sheet.requestId,
      sceneId: sheet.sceneId,
      targetId: sheet.targetId,
      scientificNameVisible: true,
      typicalDepthVisible: true,
      sourceNameVisible: true,
      sourceLinkVisible: true,
      updatedAtVisible: true,
      reviewStatusVisible: true,
      editorialContextVisible: true,
      cardVisible: true,
      sheetVisible: true,
      userViewRevision: 5
    };
  }
}

function expectContractRejected(scene: SceneDocument): void {
  let rejected: boolean = false;
  try {
    validateSceneDocument(scene);
  } catch (_error) {
    rejected = true;
  }
  expect(rejected).assertTrue();
}

function expectEcologyProgramRejected(program: LayeredEcologyProgram): void {
  let rejected: boolean = false;
  try {
    validateLayeredEcologyProgram(program);
  } catch (_error) {
    rejected = true;
  }
  expect(rejected).assertTrue();
}

export default function localUnitTest() {
  describe('localUnitTest', () => {
    // Defines a test suite. Two parameters are supported: test suite name and test suite function.
    beforeAll(() => {
      // Presets an action, which is performed only once before all test cases of the test suite start.
      // This API supports only one parameter: preset action function.
    });
    beforeEach(() => {
      // Presets an action, which is performed before each unit test case starts.
      // The number of execution times is the same as the number of test cases defined by **it**.
      // This API supports only one parameter: preset action function.
    });
    afterEach(() => {
      // Presets a clear action, which is performed after each unit test case ends.
      // The number of execution times is the same as the number of test cases defined by **it**.
      // This API supports only one parameter: clear action function.
    });
    afterAll(() => {
      // Presets a clear action, which is performed after all test cases of the test suite end.
      // This API supports only one parameter: clear action function.
    });
    it('assertContain', 0, () => {
      // Defines a test case. This API supports three parameters: test case name, filter parameter, and test case function.
      let a = 'abc';
      let b = 'b';
      // Defines a variety of assertion methods, which are used to declare expected boolean conditions.
      expect(a).assertContain(b);
      expect(a).assertEqual(a);
    });

    it('rejects unknown versions, unstable ids and dangling references', 0, () => {
      expectContractRejected({
        version: 99,
        id: 'light-shallows',
        ecologicalZoneId: 'light-shallows',
        species: [],
        objects: [],
        phenomena: [],
        hotspots: [],
        cameraPaths: []
      });
      expectContractRejected({
        version: 1,
        id: 'Light Shallows',
        ecologicalZoneId: 'light-shallows',
        species: [{ id: 'caribbean-reef-shark', scientificName: 'Carcharhinus perezi' }],
        objects: [{
          id: 'light-shallows.hero.shark',
          kind: 'organism',
          speciesId: 'caribbean-reef-shark',
          behavior: { motionProfile: 'body-caudal', minimumSpeed: 0.02, maximumSpeed: 0.08, routeVariantSeed: 1, encounterWeight: 0.8 }
        }],
        phenomena: [],
        hotspots: [{ id: 'light-shallows.hotspot.bad', targetObjectId: 'light-shallows.unknown', interaction: 'tap' }],
        cameraPaths: [{
          id: 'light-shallows.arrival',
          mode: 'arrival',
          waypoints: [{ id: 'light-shallows.arrival.start', position: [0, 0, 8], focusObjectId: 'light-shallows.hero.shark' }]
        }]
      });
    });

    it('allows a hotspot to identify a declared environmental phenomenon', 0, () => {
      // F-034 的压力脊是可观察环境现象，不应被强行伪造成一个带物种的生命对象。
      // 此断言覆盖 ArkWeb 装配前发生的同一场景合同校验接缝。
      validateSceneDocument(ABYSSAL_STILLNESS_SCENE);
    });

    it('keeps product observation context on stable ids across a renderer port', 0, async (done: Function) => {
      const enterScene: EnterObservationScene = new EnterObservationScene(new FakeOceanRenderer());
      const loaded: RendererEvent = await enterScene.execute(LIGHT_SHALLOWS_SCENE);
      expect(loaded.sceneId).assertEqual('light-shallows');
      const context: ObservationContext = new ResolveObservationContext().execute(LIGHT_SHALLOWS_SCENE, {
        version: 1,
        type: 'object-hit',
        requestId: 'fake-hit-1',
        sceneId: 'light-shallows',
        objectId: 'light-shallows.hero.caribbean-reef-shark'
      });
      expect(context.objectId).assertEqual('light-shallows.hero.caribbean-reef-shark');
      expect(context.speciesId).assertEqual('caribbean-reef-shark');
      done();
    });

    it('shows first descent once, accepts only a deliberate downward drag, and supports replay', 0, async (done: Function) => {
      const progress: FakeFirstDescentProgress = new FakeFirstDescentProgress();
      const presentation: FakeFirstDescentPresentation = new FakeFirstDescentPresentation();
      const start: StartFirstDescentGuide = new StartFirstDescentGuide(progress, presentation);
      const complete: CompleteFirstDescentGuide = new CompleteFirstDescentGuide(progress, presentation);

      expect(await start.execute()).assertEqual('visible');
      expect(presentation.shownCount).assertEqual(1);
      expect(await complete.execute({ verticalDistancePx: 64, horizontalDistancePx: 4 })).assertEqual(false);
      expect(progress.markedCount).assertEqual(0);
      expect(await complete.execute({ verticalDistancePx: 168, horizontalDistancePx: 24 })).assertEqual(true);
      expect(progress.markedCount).assertEqual(1);
      expect(presentation.hiddenCount).assertEqual(1);
      expect(await start.execute()).assertEqual('completed');
      expect(presentation.hiddenCount).assertEqual(2);

      const replay: ReplayFirstDescentGuide = new ReplayFirstDescentGuide(presentation);
      expect(await replay.execute()).assertEqual('visible');
      expect(presentation.shownCount).assertEqual(2);
      done();
    });

    it('keeps the four-band first descent continuous, non-forcing and only recommendationally timed', 0, async (done: Function) => {
      validateGuidedFirstDescentProgram(GUIDED_FIRST_DESCENT);
      expect(GUIDED_FIRST_DESCENT.stages.length).assertEqual(4);
      expect(GUIDED_FIRST_DESCENT.stages[0].depthStartMeters).assertEqual(0);
      expect(GUIDED_FIRST_DESCENT.stages[3].depthEndMeters).assertEqual(6000);

      let run = startGuidedFirstDescent(GUIDED_FIRST_DESCENT, 1000);
      run = recordGuidedDescentArrival(GUIDED_FIRST_DESCENT, run, 'light-shallows', 121000);
      run = recordGuidedDescentArrival(GUIDED_FIRST_DESCENT, run, 'twilight-drift', 256000);
      run = recordGuidedDescentArrival(GUIDED_FIRST_DESCENT, run, 'midnight-flow', 406000);
      run = recordGuidedDescentArrival(GUIDED_FIRST_DESCENT, run, 'abyssal-stillness', 541000);
      const targetSummary = summarizeGuidedFirstDescent(GUIDED_FIRST_DESCENT, run);
      expect(targetSummary.completedStageCount).assertEqual(4);
      expect(targetSummary.elapsedMs).assertEqual(540000);
      expect(targetSummary.pace).assertEqual('within-target');
      expect(targetSummary.cameraDirectiveCount).assertEqual(0);
      expect(targetSummary.taskDirectiveCount).assertEqual(0);
      expect(targetSummary.rewardDirectiveCount).assertEqual(0);
      expect(JSON.stringify(GUIDED_FIRST_DESCENT).includes('camera')).assertFalse();
      expect(JSON.stringify(GUIDED_FIRST_DESCENT).includes('task')).assertFalse();
      expect(JSON.stringify(GUIDED_FIRST_DESCENT).includes('reward')).assertFalse();

      let fastRun = startGuidedFirstDescent(GUIDED_FIRST_DESCENT, 0);
      fastRun = recordGuidedDescentArrival(GUIDED_FIRST_DESCENT, fastRun, 'light-shallows', 1000);
      fastRun = recordGuidedDescentArrival(GUIDED_FIRST_DESCENT, fastRun, 'twilight-drift', 2000);
      fastRun = recordGuidedDescentArrival(GUIDED_FIRST_DESCENT, fastRun, 'midnight-flow', 3000);
      fastRun = recordGuidedDescentArrival(GUIDED_FIRST_DESCENT, fastRun, 'abyssal-stillness', 4000);
      expect(summarizeGuidedFirstDescent(GUIDED_FIRST_DESCENT, fastRun).pace).assertEqual('shorter-than-target');

      let skippedZoneRejected: boolean = false;
      try {
        recordGuidedDescentArrival(GUIDED_FIRST_DESCENT, startGuidedFirstDescent(GUIDED_FIRST_DESCENT, 0),
          'midnight-flow', 1000);
      } catch (_error) {
        skippedZoneRejected = true;
      }
      expect(skippedZoneRejected).assertTrue();
      done();
    });

    it('replays operation hints only inside the current stable domain without route or depth state', 0, () => {
      validateOperationGuideProgram(OPERATION_GUIDE);
      let run = startOperationGuide(OPERATION_GUIDE, 'operation-guide.unit.1', 'twilight-drift');
      expect(nextOperationGuideStep(OPERATION_GUIDE, run)?.id).assertEqual('orbit');

      let outOfOrderRejected: boolean = false;
      try {
        recordOperationGuideAction(OPERATION_GUIDE, run, 'twilight-drift', 'descend');
      } catch (_error) {
        outOfOrderRejected = true;
      }
      expect(outOfOrderRejected).assertTrue();

      run = recordOperationGuideAction(OPERATION_GUIDE, run, 'twilight-drift', 'orbit');
      expect(nextOperationGuideStep(OPERATION_GUIDE, run)?.id).assertEqual('descend');
      run = recordOperationGuideAction(OPERATION_GUIDE, run, 'twilight-drift', 'descend');
      expect(nextOperationGuideStep(OPERATION_GUIDE, run)?.id).assertEqual('focus');

      let wrongZoneRejected: boolean = false;
      try {
        recordOperationGuideAction(OPERATION_GUIDE, run, 'midnight-flow', 'focus');
      } catch (_error) {
        wrongZoneRejected = true;
      }
      expect(wrongZoneRejected).assertTrue();

      run = recordOperationGuideAction(OPERATION_GUIDE, run, 'twilight-drift', 'focus');
      expect(run.state).assertEqual('completed');
      expect(run.sceneId).assertEqual('twilight-drift');
      expect(run.completedStepIds.length).assertEqual(3);
      expect(JSON.stringify(run).includes('route')).assertFalse();
      expect(JSON.stringify(run).includes('depth')).assertFalse();

      const dismissed = dismissOperationGuide(
        OPERATION_GUIDE,
        startOperationGuide(OPERATION_GUIDE, 'operation-guide.unit.2', 'abyssal-stillness'),
        'abyssal-stillness'
      );
      expect(dismissed.state).assertEqual('dismissed');

      const replay = decodeOperationGuideRendererEvent(JSON.stringify({
        version: 1,
        type: 'operation-guide-replay-requested',
        requestId: 'operation-guide.request.1',
        sceneId: 'twilight-drift'
      }));
      expect(replay !== null).assertTrue();
    });

    it('keeps a session-only continuous depth instrument for settled-band revisits, not levels or a voyage ledger', 0, () => {
      expect(MAIN_ECOLOGY_BANDS.length).assertEqual(4);
      expect(MAIN_ECOLOGY_BANDS[0].anchorDepthMeters).assertEqual(86);
      expect(MAIN_ECOLOGY_BANDS[3].anchorDepthMeters).assertEqual(4820);

      let navigation = createDepthNavigationState('light-shallows');
      navigation = recordSettledMainEcologyBand(navigation, 'light-shallows');
      navigation = recordSettledMainEcologyBand(navigation, 'twilight-drift');
      navigation = recordSettledMainEcologyBand(navigation, 'midnight-flow');
      navigation = recordSettledMainEcologyBand(navigation, 'abyssal-stillness');
      expect(navigation.currentBandId).assertEqual('abyssal-stillness');
      expect(navigation.visitedBandIds.length).assertEqual(4);
      expect(navigation.visitedBandIds[0]).assertEqual('light-shallows');
      expect(navigation.visitedBandIds[3]).assertEqual('abyssal-stillness');

      navigation = openDepthNavigation(navigation, 'abyssal-stillness');
      const revisit = requestDepthRevisit(navigation, 'abyssal-stillness', 'twilight-drift');
      expect(revisit.plan.targetDepthMeters).assertEqual(620);
      expect(revisit.state.panelOpen).assertFalse();
      navigation = settleDepthRevisit(revisit.state, revisit.plan);
      expect(navigation.currentBandId).assertEqual('twilight-drift');
      expect(navigation.visitedBandIds.length).assertEqual(4);
      expect(dismissDepthNavigation(navigation).panelOpen).assertFalse();
      expect(JSON.stringify(navigation).includes('route')).assertFalse();
      expect(JSON.stringify(navigation).includes('ledger')).assertFalse();
      expect(JSON.stringify(navigation).includes('persist')).assertFalse();

      let unvisitedRejected: boolean = false;
      try {
        const shallowOnly = openDepthNavigation(
          recordSettledMainEcologyBand(createDepthNavigationState('light-shallows'), 'light-shallows'),
          'light-shallows'
        );
        requestDepthRevisit(shallowOnly, 'light-shallows', 'midnight-flow');
      } catch (_error) {
        unvisitedRejected = true;
      }
      expect(unvisitedRejected).assertTrue();

      const rendererEvent = decodeDepthNavigationRendererEvent(JSON.stringify({
        version: 1,
        type: 'depth-navigation-target-requested',
        requestId: 'depth-navigation.unit.1',
        currentBandId: 'abyssal-stillness',
        targetBandId: 'twilight-drift'
      }));
      expect(rendererEvent !== null).assertTrue();
    });

    it('forms a sparse offline voyage trail from turns and encounters without collection pressure', 0, async (done: Function) => {
      let trail = createVoyageTrailState();
      const turnInput: AutomaticVoyageTrailInput = {
        kind: 'ecology-turn',
        depthMeters: 620,
        environmentId: 'twilight-drift',
        environmentLabel: '暮光漂流',
        heroObjectId: 'twilight-drift.hero.glass-squid',
        heroLabel: '玻璃乌贼',
        emotionAnchor: 'dimming-light',
        memoryAnchor: '余光退远，透明生命开始在水中显形。',
        sourceVisitId: 'twilight-drift.arrival',
        sourceEventId: 'twilight-drift.settled.1',
        createdAtEpochMs: 1000
      };
      const firstTurn = recordAutomaticVoyageTrailNode(trail, turnInput);
      trail = firstTurn.state;
      expect(firstTurn.addedNode !== null).assertTrue();
      expect(trail.nodes.length).assertEqual(1);

      const duplicateTurn = recordAutomaticVoyageTrailNode(trail, turnInput);
      expect(duplicateTurn.addedNode === null).assertTrue();
      expect(duplicateTurn.state.nodes.length).assertEqual(1);

      const encounterInput: AutomaticVoyageTrailInput = {
        kind: 'key-encounter',
        depthMeters: 620,
        environmentId: 'twilight-drift',
        environmentLabel: '暮光漂流',
        heroObjectId: 'twilight-drift.hero.glass-squid',
        heroLabel: '玻璃乌贼',
        emotionAnchor: 'nearby-life',
        memoryAnchor: '透明生命在暮光里短暂靠近。',
        sourceVisitId: 'twilight-drift.visit.1',
        sourceEventId: 'twilight-drift.ecology.presentation.1',
        createdAtEpochMs: 1200
      };
      const firstEncounter = recordAutomaticVoyageTrailNode(trail, encounterInput);
      trail = firstEncounter.state;
      expect(firstEncounter.addedNode !== null).assertTrue();
      expect(trail.nodes.length).assertEqual(2);
      const repeatEncounterInput: AutomaticVoyageTrailInput = {
        kind: encounterInput.kind,
        depthMeters: encounterInput.depthMeters,
        environmentId: encounterInput.environmentId,
        environmentLabel: encounterInput.environmentLabel,
        heroObjectId: encounterInput.heroObjectId,
        heroLabel: encounterInput.heroLabel,
        emotionAnchor: encounterInput.emotionAnchor,
        memoryAnchor: encounterInput.memoryAnchor,
        sourceVisitId: encounterInput.sourceVisitId,
        sourceEventId: 'twilight-drift.ecology.presentation.2',
        createdAtEpochMs: 1300
      };
      const repeatEncounter = recordAutomaticVoyageTrailNode(trail, repeatEncounterInput);
      expect(repeatEncounter.addedNode === null).assertTrue();
      expect(repeatEncounter.state.nodes.length).assertEqual(2);

      const keptMomentInput: KeptMomentVoyageTrailInput = {
        kind: 'kept-moment',
        depthMeters: 620,
        environmentId: 'twilight-drift',
        environmentLabel: '暮光漂流',
        heroObjectId: 'twilight-drift.hero.glass-squid',
        heroLabel: '玻璃乌贼',
        emotionAnchor: 'dimming-light',
        memoryAnchor: '留住此刻：玻璃乌贼 在 暮光漂流 的这一刻。',
        sourceVisitId: 'twilight-drift.card.selection-card-hero-1',
        sourceEventId: 'memory-entry.observation-card.selection-card-hero-1',
        createdAtEpochMs: 1400
      };
      const firstKeptMoment = recordKeptMomentVoyageTrailNode(trail, keptMomentInput);
      trail = firstKeptMoment.state;
      expect(firstKeptMoment.addedNode !== null).assertTrue();
      expect(trail.nodes.length).assertEqual(3);
      const duplicateKeptMomentInput: KeptMomentVoyageTrailInput = {
        kind: keptMomentInput.kind,
        depthMeters: keptMomentInput.depthMeters,
        environmentId: keptMomentInput.environmentId,
        environmentLabel: keptMomentInput.environmentLabel,
        heroObjectId: keptMomentInput.heroObjectId,
        heroLabel: keptMomentInput.heroLabel,
        emotionAnchor: keptMomentInput.emotionAnchor,
        memoryAnchor: keptMomentInput.memoryAnchor,
        sourceVisitId: keptMomentInput.sourceVisitId,
        sourceEventId: keptMomentInput.sourceEventId,
        createdAtEpochMs: 1500
      };
      const duplicateKeptMoment = recordKeptMomentVoyageTrailNode(trail, duplicateKeptMomentInput);
      expect(duplicateKeptMoment.addedNode === null).assertTrue();
      expect(duplicateKeptMoment.state.nodes.length).assertEqual(3);

      const serialized: string = JSON.stringify(trail);
      expect(serialized.includes('completion')).assertFalse();
      expect(serialized.includes('rarity')).assertFalse();
      expect(serialized.includes('reward')).assertFalse();
      expect(serialized.includes('achievement')).assertFalse();
      expect(serialized.includes('task')).assertFalse();

      const store: FakeVoyageTrailStore = new FakeVoyageTrailStore();
      const load: LoadVoyageTrail = new LoadVoyageTrail(store);
      const record: RecordAutomaticVoyageTrailNode = new RecordAutomaticVoyageTrailNode(store);
      const recordMoment: RecordKeptMomentVoyageTrailNode = new RecordKeptMomentVoyageTrailNode(store);
      const loaded: VoyageTrailState = await load.execute();
      const storedResult = await record.execute(loaded, turnInput);
      expect(storedResult.snapshot.nodes.length).assertEqual(1);
      expect(store.saveCount).assertEqual(1);
      const storedMomentResult = await recordMoment.execute(storedResult.state, keptMomentInput);
      expect(storedMomentResult.snapshot.nodes.length).assertEqual(2);
      expect(store.saveCount).assertEqual(2);
      const presentation: FakeVoyageTrailPresentation = new FakeVoyageTrailPresentation();
      const present: PresentVoyageTrail = new PresentVoyageTrail(presentation);
      const projected: VoyageTrailSnapshot = await present.execute(storedMomentResult.state);
      expect(projected.nodes.length).assertEqual(2);
      expect(presentation.presentCount).assertEqual(1);
      expect(JSON.stringify(projected)).assertEqual(JSON.stringify(createVoyageTrailSnapshot(storedMomentResult.state)));
      done();
    });

    it('keeps a macro depth slice anchored to its opening observation domain', 0, async (done: Function) => {
      let slice = createDepthSliceState('twilight-drift');
      expect(slice.open).assertFalse();
      expect(slice.originDepthMeters).assertEqual(620);

      slice = openDepthSlice(slice, 'twilight-drift');
      expect(slice.open).assertTrue();
      expect(slice.originBandId).assertEqual('twilight-drift');
      expect(slice.focusDepthMeters).assertEqual(620);

      slice = browseDepthSlice(slice, 'twilight-drift', 4824);
      expect(slice.focusDepthMeters).assertEqual(4820);
      expect(depthSliceBandAtDepth(slice.focusDepthMeters).id).assertEqual('abyssal-stillness');
      const descriptor = depthSliceDescriptorForDepth(slice.focusDepthMeters);
      expect(descriptor.bandId).assertEqual('abyssal-stillness');
      expect(descriptor.lightRelation.includes('日光')).assertTrue();

      slice = dismissDepthSlice(slice);
      expect(slice.open).assertFalse();
      expect(slice.focusDepthMeters).assertEqual(620);
      expect(JSON.stringify(slice).includes('route')).assertFalse();
      expect(JSON.stringify(slice).includes('persist')).assertFalse();

      const openEvent = decodeDepthSliceRendererEvent(JSON.stringify({
        version: 1,
        type: 'depth-slice-open-requested',
        requestId: 'depth-slice.unit.open',
        currentBandId: 'twilight-drift'
      }));
      expect(openEvent !== null).assertTrue();
      const browseEvent = decodeDepthSliceRendererEvent(JSON.stringify({
        version: 1,
        type: 'depth-slice-browse-requested',
        requestId: 'depth-slice.unit.browse',
        currentBandId: 'twilight-drift',
        focusDepthMeters: 4820
      }));
      expect(browseEvent !== null).assertTrue();
      const returnEvent = decodeDepthSliceRendererEvent(JSON.stringify({
        version: 1,
        type: 'depth-slice-dismiss-requested',
        requestId: 'depth-slice.unit.return',
        currentBandId: 'twilight-drift',
        originBandId: 'twilight-drift',
        originViewRevision: 3,
        currentViewRevision: 3,
        originYawDegrees: 12.5,
        currentYawDegrees: 12.5,
        originDistance: 7.3,
        currentDistance: 7.3
      }));
      expect(returnEvent !== null).assertTrue();
      done();
    });

    it('keeps local observation within a small orbit and near-far boundary', 0, async (done: Function) => {
      const navigator: FakeLocalObservationNavigator = new FakeLocalObservationNavigator();
      const activation: LocalObservationActivation = await new ActivateLocalObservation(navigator)
        .execute(LIGHT_SHALLOWS_LOCAL_OBSERVATION);
      expect(activation.type).assertEqual('local-observation-ready');
      expect(navigator.activationCount).assertEqual(1);

      const initial = initialLocalObservationPose(LIGHT_SHALLOWS_LOCAL_OBSERVATION);
      const moved = moveWithinLocalObservation(LIGHT_SHALLOWS_LOCAL_OBSERVATION, initial, {
        horizontalDeltaPx: 500,
        verticalDeltaPx: -600
      });
      expect(moved.pose.yawDegrees).assertEqual(24);
      expect(moved.pose.distance).assertEqual(6.6);
      expect(moved.boundaries.indexOf('yaw-right') >= 0).assertTrue();
      expect(moved.boundaries.indexOf('near') >= 0).assertTrue();
      done();
    });

    it('naturally attributes dense taps to a nearby hero before group or phenomenon', 0, async (done: Function) => {
      const renderer: FakeObservationFocusRenderer = new FakeObservationFocusRenderer();
      const begin: BeginObservationFocus = new BeginObservationFocus(renderer);
      const dense = await begin.execute(LIGHT_SHALLOWS_OBSERVATION_CATALOG, {
        version: 1,
        type: 'object-hit',
        requestId: 'selection-dense-hero-1',
        sceneId: 'light-shallows',
        candidates: [
          { targetId: 'light-shallows.school.european-anchovy', proximity: 0.02 },
          { targetId: 'light-shallows.hero.caribbean-reef-shark', proximity: 0.88 },
          { targetId: 'light-shallows.caustics', proximity: 0.01 }
        ]
      });
      expect(dense.plan.targetId).assertEqual('light-shallows.hero.caribbean-reef-shark');
      expect(dense.plan.targetKind).assertEqual('hero');
      expect(dense.plan.preservesUserPose).assertTrue();
      expect(dense.plan.allowsPinchZoom).assertTrue();
      expect(dense.plan.allowsSelectionMenu).assertFalse();
      expect(renderer.latestPlan?.targetId).assertEqual('light-shallows.hero.caribbean-reef-shark');

      const fallback = await begin.execute(LIGHT_SHALLOWS_OBSERVATION_CATALOG, {
        version: 1,
        type: 'object-hit',
        requestId: 'selection-group-fallback-1',
        sceneId: 'light-shallows',
        candidates: [
          { targetId: 'light-shallows.caustics', proximity: 0.01 },
          { targetId: 'light-shallows.group.damselfish', proximity: 0.92 }
        ]
      });
      expect(fallback.plan.targetId).assertEqual('light-shallows.group.damselfish');
      expect(fallback.plan.targetKind).assertEqual('group');

      const completed = decodeObservationFocusCompletedEvent(JSON.stringify({
        version: 1,
        type: 'observation-focus-completed',
        requestId: dense.plan.requestId,
        sceneId: dense.plan.sceneId,
        targetId: dense.plan.targetId,
        targetKind: dense.plan.targetKind,
        zoomGestureCount: 1,
        automaticPoseWrites: 0,
        returnedControl: true,
        cardRequested: false,
        completionReason: 'elapsed'
      }));
      expect(completed !== null).assertTrue();
      const forcedPose = decodeObservationFocusCompletedEvent(JSON.stringify({
        version: 1,
        type: 'observation-focus-completed',
        requestId: dense.plan.requestId,
        sceneId: dense.plan.sceneId,
        targetId: dense.plan.targetId,
        targetKind: dense.plan.targetKind,
        zoomGestureCount: 0,
        automaticPoseWrites: 1,
        returnedControl: true,
        cardRequested: false,
        completionReason: 'elapsed'
      }));
      expect(forcedPose === null).assertTrue();
      done();
    });

    it('keeps observation cards lightweight and dismissible at the same user view', 0, async (done: Function) => {
      const renderer: FakeObservationCardRenderer = new FakeObservationCardRenderer();
      const present: PresentObservationCard = new PresentObservationCard(renderer);
      const heroCompletion = createObservationFocusCompletion(
        'selection-card-hero-1',
        'light-shallows',
        'light-shallows.hero.caribbean-reef-shark',
        'hero',
        2,
        0,
        true,
        false,
        'elapsed'
      );
      const hero: ObservationCard | null = await present.execute(
        LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG,
        heroCompletion
      );
      expect(hero !== null).assertTrue();
      const heroCard: ObservationCard = hero as ObservationCard;
      expect(heroCard.name).assertEqual('加勒比礁鲨');
      expect(heroCard.environment.includes('珊瑚礁')).assertTrue();
      expect(heroCard.feature.length > 0).assertTrue();
      expect(renderer.latestCard?.cardId).assertEqual('observation-card.selection-card-hero-1');

      const group: ObservationCard | null = await present.execute(
        LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG,
        createObservationFocusCompletion(
          'selection-card-group-1',
          'light-shallows',
          'light-shallows.school.european-anchovy',
          'group',
          0,
          0,
          true,
          false,
          'elapsed'
        )
      );
      expect(group?.name).assertEqual('欧洲鳀鱼群');

      const phenomenon: ObservationCard | null = await present.execute(
        LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG,
        createObservationFocusCompletion(
          'selection-card-phenomenon-1',
          'light-shallows',
          'light-shallows.caustics',
          'phenomenon',
          0,
          0,
          true,
          false,
          'elapsed'
        )
      );
      expect(phenomenon?.name).assertEqual('水面折光');

      const interrupted: ObservationCard | null = await present.execute(
        LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG,
        createObservationFocusCompletion(
          'selection-card-interrupted-1',
          'light-shallows',
          'light-shallows.hero.caribbean-reef-shark',
          'hero',
          0,
          0,
          true,
          false,
          'user-drag'
        )
      );
      expect(interrupted === null).assertTrue();

      const originalViewDismissal: ObservationCardDismissal = {
        version: 1,
        type: 'observation-card-dismissed',
        cardId: heroCard.cardId,
        requestId: heroCard.requestId,
        sceneId: heroCard.sceneId,
        targetId: heroCard.targetId,
        dismissal: 'blank-tap',
        userViewRevisionBefore: 5,
        userViewRevisionAfter: 5,
        cardVisible: false
      };
      validateObservationCardDismissal(heroCard, originalViewDismissal);
      validateObservationCardActionRequest(heroCard, {
        version: 1,
        type: 'observation-card-action-requested',
        cardId: heroCard.cardId,
        requestId: heroCard.requestId,
        sceneId: heroCard.sceneId,
        targetId: heroCard.targetId,
        action: 'question',
        actionId: heroCard.questionActionId
      });
      validateObservationCardActionRequest(heroCard, {
        version: 1,
        type: 'observation-card-action-requested',
        cardId: heroCard.cardId,
        requestId: heroCard.requestId,
        sceneId: heroCard.sceneId,
        targetId: heroCard.targetId,
        action: 'memory',
        actionId: heroCard.memoryActionId
      });
      const memoryIntent = createObservationCardMemoryEntryIntent(heroCard, {
        version: 1,
        type: 'observation-card-action-requested',
        cardId: heroCard.cardId,
        requestId: heroCard.requestId,
        sceneId: heroCard.sceneId,
        targetId: heroCard.targetId,
        action: 'memory',
        actionId: heroCard.memoryActionId
      });
      expect(memoryIntent.entryId).assertEqual(`memory-entry.${heroCard.cardId}`);

      let revisedViewRejected: boolean = false;
      try {
        validateObservationCardDismissal(heroCard, {
          version: originalViewDismissal.version,
          type: originalViewDismissal.type,
          cardId: originalViewDismissal.cardId,
          requestId: originalViewDismissal.requestId,
          sceneId: originalViewDismissal.sceneId,
          targetId: originalViewDismissal.targetId,
          dismissal: 'swipe-down',
          userViewRevisionBefore: originalViewDismissal.userViewRevisionBefore,
          userViewRevisionAfter: 6,
          cardVisible: originalViewDismissal.cardVisible
        });
      } catch (_error) {
        revisedViewRejected = true;
      }
      expect(revisedViewRejected).assertTrue();
      done();
    });

    it('opens traceable science only from the active card and returns to that card at the same view', 0, async (done: Function) => {
      const cardRenderer: FakeObservationCardRenderer = new FakeObservationCardRenderer();
      const cardPresenter: PresentObservationCard = new PresentObservationCard(cardRenderer);
      const card: ObservationCard | null = await cardPresenter.execute(
        LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG,
        createObservationFocusCompletion(
          'selection-science-hero-1',
          'light-shallows',
          'light-shallows.hero.caribbean-reef-shark',
          'hero',
          0,
          0,
          true,
          false,
          'elapsed'
        )
      );
      expect(card !== null).assertTrue();
      const heroCard: ObservationCard = card as ObservationCard;
      const intent = createObservationCardScienceEntryIntent(heroCard, {
        version: 1,
        type: 'observation-card-action-requested',
        cardId: heroCard.cardId,
        requestId: heroCard.requestId,
        sceneId: heroCard.sceneId,
        targetId: heroCard.targetId,
        action: 'science',
        actionId: heroCard.scienceActionId
      });
      const renderer: FakeScienceSheetRenderer = new FakeScienceSheetRenderer();
      const open: OpenScienceSheet = new OpenScienceSheet(renderer);
      const presentation = await open.execute(LIGHT_SHALLOWS_SCIENCE_RECORDS, intent);
      expect(presentation !== null).assertTrue();
      const sciencePresentation: ScienceSheetPresentation = presentation as ScienceSheetPresentation;
      const sheet: ScienceSheet = sciencePresentation.sheet;
      expect(sheet.contentId).assertEqual('species.carcharhinus-perezi');
      expect(sheet.scientificName).assertEqual('Carcharhinus perezi (Poey, 1876)');
      expect(sheet.typicalDepth.includes('1–35 m')).assertTrue();
      expect(sheet.sourceId).assertEqual('source.fishbase.carcharhinus-perezi-depth');
      expect(sheet.reviewStatus).assertEqual('internal-only');
      expect(sheet.editorialContext.includes('不表示')).assertTrue();
      expect(renderer.latestSheet?.sheetId).assertEqual(`science-sheet.${heroCard.cardId}`);

      validateScienceSourceLinkRequest(sheet, {
        version: 1,
        type: 'science-source-link-requested',
        sheetId: sheet.sheetId,
        cardId: sheet.cardId,
        requestId: sheet.requestId,
        sceneId: sheet.sceneId,
        targetId: sheet.targetId,
        sourceId: sheet.sourceId,
        sourceUrl: sheet.sourceUrl
      });
      const dismissal: ScienceSheetDismissal = {
        version: 1,
        type: 'science-sheet-dismissed',
        sheetId: sheet.sheetId,
        cardId: sheet.cardId,
        requestId: sheet.requestId,
        sceneId: sheet.sceneId,
        targetId: sheet.targetId,
        userViewRevisionBefore: sciencePresentation.userViewRevision,
        userViewRevisionAfter: sciencePresentation.userViewRevision,
        cardVisible: true,
        sheetVisible: false
      };
      validateScienceSheetDismissal(sheet, dismissal);

      let revisedViewRejected: boolean = false;
      try {
        validateScienceSheetDismissal(sheet, {
          version: dismissal.version,
          type: dismissal.type,
          sheetId: dismissal.sheetId,
          cardId: dismissal.cardId,
          requestId: dismissal.requestId,
          sceneId: dismissal.sceneId,
          targetId: dismissal.targetId,
          userViewRevisionBefore: dismissal.userViewRevisionBefore,
          userViewRevisionAfter: dismissal.userViewRevisionAfter + 1,
          cardVisible: dismissal.cardVisible,
          sheetVisible: dismissal.sheetVisible
        });
      } catch (_error) {
        revisedViewRejected = true;
      }
      expect(revisedViewRejected).assertTrue();

      const group: ObservationCard | null = await cardPresenter.execute(
        LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG,
        createObservationFocusCompletion(
          'selection-science-group-1',
          'light-shallows',
          'light-shallows.school.european-anchovy',
          'group',
          0,
          0,
          true,
          false,
          'elapsed'
        )
      );
      expect(group !== null).assertTrue();
      const groupCard: ObservationCard = group as ObservationCard;
      const unavailable = await open.execute(LIGHT_SHALLOWS_SCIENCE_RECORDS,
        createObservationCardScienceEntryIntent(groupCard, {
          version: 1,
          type: 'observation-card-action-requested',
          cardId: groupCard.cardId,
          requestId: groupCard.requestId,
          sceneId: groupCard.sceneId,
          targetId: groupCard.targetId,
          action: 'science',
          actionId: groupCard.scienceActionId
        })
      );
      expect(unavailable === null).assertTrue();
      done();
    });

    it('keeps the light-shallows opening sparse until a user-triggered 3D ecological bloom settles', 0, async (done: Function) => {
      const renderer: FakeLightShallowsArrivalRenderer = new FakeLightShallowsArrivalRenderer();
      const configure: ConfigureLightShallowsArrival = new ConfigureLightShallowsArrival(renderer);
      const beginBloom: BeginLightShallowsArrivalBloom = new BeginLightShallowsArrivalBloom(renderer);
      await configure.execute(LIGHT_SHALLOWS_ARRIVAL);
      expect(renderer.configuredProgramId).assertEqual('light-shallows.arrival.v1');
      await beginBloom.execute(LIGHT_SHALLOWS_ARRIVAL);
      expect(renderer.bloomStarted).assertTrue();

      const bloomStarted = decodeLightShallowsArrivalRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'light-shallows-arrival-bloom-started',
        eventId: 'light-shallows.arrival.bloom-started.1',
        sceneId: 'light-shallows',
        programId: 'light-shallows.arrival.v1',
        phase: 'bloom',
        elapsedMs: 0,
        bloomDurationMs: 3400,
        quietVisibleSpeciesCount: 1,
        visibleSpeciesCount: 1,
        visibleIndividualCount: 1,
        habitatSubjectCount: 0,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(bloomStarted !== null).assertTrue();
      if (bloomStarted === null) throw new Error('光之浅海到达开始事件未被接受。');
      validateLightShallowsArrivalBloomRuntimeStarted(LIGHT_SHALLOWS_ARRIVAL, bloomStarted);

      const settled = decodeLightShallowsArrivalRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'light-shallows-arrival-settled',
        eventId: 'light-shallows.arrival.settled.1',
        sceneId: 'light-shallows',
        programId: 'light-shallows.arrival.v1',
        phase: 'settled',
        elapsedMs: 3400,
        bloomDurationMs: 3400,
        quietVisibleSpeciesCount: 1,
        visibleSpeciesCount: 3,
        visibleIndividualCount: 6,
        habitatSubjectCount: 4,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(settled !== null).assertTrue();
      if (settled === null) throw new Error('光之浅海到达完成事件未被接受。');
      validateLightShallowsArrivalSettled(LIGHT_SHALLOWS_ARRIVAL, settled);

      let forcedCameraRejected: boolean = false;
      try {
        decodeLightShallowsArrivalRuntimeEvent(JSON.stringify({
          version: 1,
          type: 'light-shallows-arrival-settled',
          eventId: 'light-shallows.arrival.settled.2',
          sceneId: 'light-shallows',
          programId: 'light-shallows.arrival.v1',
          phase: 'settled',
          elapsedMs: 3400,
          bloomDurationMs: 3400,
          quietVisibleSpeciesCount: 1,
          visibleSpeciesCount: 3,
          visibleIndividualCount: 6,
          habitatSubjectCount: 4,
          cameraWriteCount: 1,
          automaticSelectionCount: 1,
          heroRouteWriteCount: 0
        }));
      } catch (_error) {
        forcedCameraRejected = true;
      }
      expect(forcedCameraRejected).assertTrue();
      done();
    });

    it('admits twilight life only after a user-initiated transition and rejects forced control', 0, async (done: Function) => {
      const renderer: FakeTwilightDriftRenderer = new FakeTwilightDriftRenderer();
      const configure: ConfigureTwilightDrift = new ConfigureTwilightDrift(renderer);
      const begin: BeginTwilightDrift = new BeginTwilightDrift(renderer);
      await configure.execute(TWILIGHT_DRIFT);
      expect(renderer.configuredProgramId).assertEqual('twilight-drift.transition.v1');
      await begin.execute(TWILIGHT_DRIFT);
      expect(renderer.transitionStarted).assertTrue();

      const ready = decodeTwilightDriftRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'twilight-drift-ready',
        eventId: 'twilight-drift.ready.1',
        sceneId: 'twilight-drift',
        programId: 'twilight-drift.transition.v1',
        phase: 'ready',
        elapsedMs: 0,
        transitionDurationMs: 4200,
        visibleSpeciesCount: 0,
        visibleIndividualCount: 0,
        lifeStreamSubjectCount: 0,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(ready !== null).assertTrue();
      if (ready === null) throw new Error('暮光漂流 ready 事件未被接受。');
      validateTwilightDriftRuntimeReady(TWILIGHT_DRIFT, ready);

      const started = decodeTwilightDriftRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'twilight-drift-transition-started',
        eventId: 'twilight-drift.started.1',
        sceneId: 'twilight-drift',
        programId: 'twilight-drift.transition.v1',
        phase: 'transitioning',
        elapsedMs: 0,
        transitionDurationMs: 4200,
        visibleSpeciesCount: 0,
        visibleIndividualCount: 0,
        lifeStreamSubjectCount: 0,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(started !== null).assertTrue();
      if (started === null) throw new Error('暮光漂流开始事件未被接受。');
      validateTwilightDriftRuntimeStarted(TWILIGHT_DRIFT, started);

      const settled = decodeTwilightDriftRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'twilight-drift-settled',
        eventId: 'twilight-drift.settled.1',
        sceneId: 'twilight-drift',
        programId: 'twilight-drift.transition.v1',
        phase: 'settled',
        elapsedMs: 4200,
        transitionDurationMs: 4200,
        visibleSpeciesCount: 2,
        visibleIndividualCount: 10,
        lifeStreamSubjectCount: 6,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(settled !== null).assertTrue();
      if (settled === null) throw new Error('暮光漂流完成事件未被接受。');
      validateTwilightDriftSettled(TWILIGHT_DRIFT, settled);

      let forcedRouteRejected: boolean = false;
      try {
        decodeTwilightDriftRuntimeEvent(JSON.stringify({
          version: 1,
          type: 'twilight-drift-settled',
          eventId: 'twilight-drift.settled.2',
          sceneId: 'twilight-drift',
          programId: 'twilight-drift.transition.v1',
          phase: 'settled',
          elapsedMs: 4200,
          transitionDurationMs: 4200,
          visibleSpeciesCount: 2,
          visibleIndividualCount: 10,
          lifeStreamSubjectCount: 6,
          cameraWriteCount: 0,
          automaticSelectionCount: 0,
          heroRouteWriteCount: 1
        }));
      } catch (_error) {
        forcedRouteRejected = true;
      }
      expect(forcedRouteRejected).assertTrue();
      done();
    });

    it('settles the midnight flow through real layered bioluminescence without forced control', 0, async (done: Function) => {
      const renderer: FakeMidnightFlowRenderer = new FakeMidnightFlowRenderer();
      const configure: ConfigureMidnightFlow = new ConfigureMidnightFlow(renderer);
      const begin: BeginMidnightFlow = new BeginMidnightFlow(renderer);
      await configure.execute(MIDNIGHT_FLOW);
      expect(renderer.configuredProgramId).assertEqual('midnight-flow.transition.v1');
      await begin.execute(MIDNIGHT_FLOW);
      expect(renderer.descentStarted).assertTrue();

      const ready = decodeMidnightFlowRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'midnight-flow-ready',
        eventId: 'midnight-flow.ready.1',
        sceneId: 'midnight-flow',
        programId: 'midnight-flow.transition.v1',
        phase: 'ready',
        elapsedMs: 0,
        transitionDurationMs: 4800,
        visibleSpeciesCount: 0,
        visibleIndividualCount: 0,
        bioluminescentSubjectCount: 0,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(ready !== null).assertTrue();
      if (ready === null) throw new Error('午夜流域 ready 事件未被接受。');
      validateMidnightFlowRuntimeReady(MIDNIGHT_FLOW, ready);

      const descending = decodeMidnightFlowRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'midnight-flow-descending',
        eventId: 'midnight-flow.descending.1',
        sceneId: 'midnight-flow',
        programId: 'midnight-flow.transition.v1',
        phase: 'descending',
        elapsedMs: 0,
        transitionDurationMs: 4800,
        visibleSpeciesCount: 0,
        visibleIndividualCount: 0,
        bioluminescentSubjectCount: 0,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(descending !== null).assertTrue();
      if (descending === null) throw new Error('午夜流域下潜事件未被接受。');
      validateMidnightFlowRuntimeDescending(MIDNIGHT_FLOW, descending);

      const settled = decodeMidnightFlowRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'midnight-flow-settled',
        eventId: 'midnight-flow.settled.1',
        sceneId: 'midnight-flow',
        programId: 'midnight-flow.transition.v1',
        phase: 'settled',
        elapsedMs: 4800,
        transitionDurationMs: 4800,
        visibleSpeciesCount: 2,
        visibleIndividualCount: 8,
        bioluminescentSubjectCount: 7,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(settled !== null).assertTrue();
      if (settled === null) throw new Error('午夜流域完成事件未被接受。');
      validateMidnightFlowSettled(MIDNIGHT_FLOW, settled);

      let forcedCameraRejected: boolean = false;
      try {
        decodeMidnightFlowRuntimeEvent(JSON.stringify({
          version: 1,
          type: 'midnight-flow-settled',
          eventId: 'midnight-flow.settled.2',
          sceneId: 'midnight-flow',
          programId: 'midnight-flow.transition.v1',
          phase: 'settled',
          elapsedMs: 4800,
          transitionDurationMs: 4800,
          visibleSpeciesCount: 2,
          visibleIndividualCount: 8,
          bioluminescentSubjectCount: 7,
          cameraWriteCount: 1,
          automaticSelectionCount: 0,
          heroRouteWriteCount: 0
        }));
      } catch (_error) {
        forcedCameraRejected = true;
      }
      expect(forcedCameraRejected).assertTrue();
      done();
    });

    it('configures and settles abyssal stillness with sparse life, terrain and no forced control', 0, async (done: Function) => {
      validateAbyssalStillnessProgram(ABYSSAL_STILLNESS);
      // 环境现象的稳定 ID 只用于主动观察；生态场景导览和全局光影不得把它
      // 伪装成对象或镜头目标。此处先于真机编排验证合同，防止同类故障晚发现。
      validateLayeredEcologyProgram(ABYSSAL_STILLNESS_LAYERED_ECOLOGY);
      expect(ABYSSAL_STILLNESS_LAYERED_ECOLOGY.layers[3].targetObjectId).assertEqual('');
      expect(ABYSSAL_STILLNESS_LAYERED_ECOLOGY.cues[4].targetObjectId).assertEqual('');
      const renderer: FakeAbyssalStillnessRenderer = new FakeAbyssalStillnessRenderer();
      const configure: ConfigureAbyssalStillness = new ConfigureAbyssalStillness(renderer);
      const begin: BeginAbyssalStillness = new BeginAbyssalStillness(renderer);
      await configure.execute(ABYSSAL_STILLNESS);
      expect(renderer.configuredProgramId).assertEqual('abyssal-stillness.transition.v1');
      await begin.execute(ABYSSAL_STILLNESS);
      expect(renderer.descentStarted).assertTrue();

      const ready = decodeAbyssalStillnessRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'abyssal-stillness-ready',
        eventId: 'abyssal-stillness.ready.1',
        sceneId: 'abyssal-stillness',
        programId: 'abyssal-stillness.transition.v1',
        phase: 'ready',
        elapsedMs: 0,
        transitionDurationMs: 5600,
        visibleSpeciesCount: 0,
        visibleIndividualCount: 0,
        terrainSubjectCount: 0,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(ready !== null).assertTrue();
      if (ready === null) throw new Error('深渊静域 ready 事件未被接受。');
      validateAbyssalStillnessRuntimeReady(ABYSSAL_STILLNESS, ready);

      const descending = decodeAbyssalStillnessRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'abyssal-stillness-descending',
        eventId: 'abyssal-stillness.descending.1',
        sceneId: 'abyssal-stillness',
        programId: 'abyssal-stillness.transition.v1',
        phase: 'descending',
        elapsedMs: 0,
        transitionDurationMs: 5600,
        visibleSpeciesCount: 0,
        visibleIndividualCount: 0,
        terrainSubjectCount: 0,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(descending !== null).assertTrue();
      if (descending === null) throw new Error('深渊静域下潜事件未被接受。');
      validateAbyssalStillnessRuntimeDescending(ABYSSAL_STILLNESS, descending);

      const settled = decodeAbyssalStillnessRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'abyssal-stillness-settled',
        eventId: 'abyssal-stillness.settled.1',
        sceneId: 'abyssal-stillness',
        programId: 'abyssal-stillness.transition.v1',
        phase: 'settled',
        elapsedMs: 5600,
        transitionDurationMs: 5600,
        visibleSpeciesCount: 2,
        visibleIndividualCount: 3,
        terrainSubjectCount: 6,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0
      }));
      expect(settled !== null).assertTrue();
      if (settled === null) throw new Error('深渊静域完成事件未被接受。');
      validateAbyssalStillnessSettled(ABYSSAL_STILLNESS, settled);
      done();
    });

    it('rejects forced camera control and insufficient terrain for abyssal stillness', 0, async (done: Function) => {
      let forcedCameraRejected: boolean = false;
      try {
        decodeAbyssalStillnessRuntimeEvent(JSON.stringify({
          version: 1,
          type: 'abyssal-stillness-settled',
          eventId: 'abyssal-stillness.settled.camera-write',
          sceneId: 'abyssal-stillness',
          programId: 'abyssal-stillness.transition.v1',
          phase: 'settled',
          elapsedMs: 5600,
          transitionDurationMs: 5600,
          visibleSpeciesCount: 2,
          visibleIndividualCount: 3,
          terrainSubjectCount: 6,
          cameraWriteCount: 1,
          automaticSelectionCount: 0,
          heroRouteWriteCount: 0
        }));
      } catch (_error) {
        forcedCameraRejected = true;
      }
      expect(forcedCameraRejected).assertTrue();

      let insufficientTerrainRejected: boolean = false;
      try {
        const insufficientTerrain = decodeAbyssalStillnessRuntimeEvent(JSON.stringify({
          version: 1,
          type: 'abyssal-stillness-settled',
          eventId: 'abyssal-stillness.settled.insufficient-terrain',
          sceneId: 'abyssal-stillness',
          programId: 'abyssal-stillness.transition.v1',
          phase: 'settled',
          elapsedMs: 5600,
          transitionDurationMs: 5600,
          visibleSpeciesCount: 2,
          visibleIndividualCount: 3,
          terrainSubjectCount: 5,
          cameraWriteCount: 0,
          automaticSelectionCount: 0,
          heroRouteWriteCount: 0
        }));
        if (insufficientTerrain === null) throw new Error('深渊静域地形不足事件未被解码。');
        validateAbyssalStillnessSettled(ABYSSAL_STILLNESS, insufficientTerrain);
      } catch (_error) {
        insufficientTerrainRejected = true;
      }
      expect(insufficientTerrainRejected).assertTrue();
      done();
    });

    it('keeps every twilight observation science action backed by a validated record', 0, async (done: Function) => {
      validateScienceRecordCatalog(TWILIGHT_DRIFT_SCIENCE_RECORDS);
      expect(TWILIGHT_DRIFT_SCIENCE_RECORDS.records.length).assertEqual(3);
      expect(TWILIGHT_DRIFT_SCIENCE_RECORDS.records[0].actionId).assertEqual('knowledge.twilight-drift.glass-squid');
      expect(TWILIGHT_DRIFT_SCIENCE_RECORDS.records[1].actionId).assertEqual('knowledge.twilight-drift.salp-chain');
      expect(TWILIGHT_DRIFT_SCIENCE_RECORDS.records[2].actionId).assertEqual('knowledge.twilight-drift.hyperiid-drift');
      done();
    });

    it('keeps every midnight observation science action backed by a validated record', 0, async (done: Function) => {
      validateScienceRecordCatalog(MIDNIGHT_FLOW_SCIENCE_RECORDS);
      expect(MIDNIGHT_FLOW_SCIENCE_RECORDS.records.length).assertEqual(2);
      expect(MIDNIGHT_FLOW_SCIENCE_RECORDS.records[0].actionId).assertEqual('knowledge.midnight-flow.deepwater-cephalopod');
      expect(MIDNIGHT_FLOW_SCIENCE_RECORDS.records[1].actionId).assertEqual('knowledge.midnight-flow.luminous-drift');
      done();
    });

    it('directs four ecology layers through bounded cues without camera or automatic selection', 0, async (done: Function) => {
      const renderer: FakeLayeredEcologyRenderer = new FakeLayeredEcologyRenderer();
      const ledger: FakeEcologyVisitLedger = new FakeEcologyVisitLedger();
      const configure: ConfigureLayeredEcology = new ConfigureLayeredEcology(renderer);
      const apply: ApplyEcologySignal = new ApplyEcologySignal(renderer);
      await configure.execute(LIGHT_SHALLOWS_LAYERED_ECOLOGY);
      expect(renderer.configuredProgramId).assertEqual('light-shallows.ecology.v1');

      const firstVisit: EcologyVisit = await ledger.nextVisit('light-shallows');
      const entry: EcologyDirective[] = await apply.execute(LIGHT_SHALLOWS_LAYERED_ECOLOGY, {
        version: 1,
        sceneId: 'light-shallows',
        programId: 'light-shallows.ecology.v1',
        visit: firstVisit,
        type: 'entry',
        cueOrdinal: 1,
        attentionObjectId: ''
      });
      expect(entry.length).assertEqual(1);
      expect(entry[0].kind).assertEqual('vary-routes');
      expect(entry[0].visitOrdinal).assertEqual(1);

      const dwell: EcologyDirective[] = await apply.execute(LIGHT_SHALLOWS_LAYERED_ECOLOGY, {
        version: 1,
        sceneId: 'light-shallows',
        programId: 'light-shallows.ecology.v1',
        visit: firstVisit,
        type: 'dwell',
        cueOrdinal: 2,
        attentionObjectId: ''
      });
      expect(dwell[0].kind).assertEqual('present-nearby-life');

      const attention: EcologyDirective[] = await apply.execute(LIGHT_SHALLOWS_LAYERED_ECOLOGY, {
        version: 1,
        sceneId: 'light-shallows',
        programId: 'light-shallows.ecology.v1',
        visit: firstVisit,
        type: 'attention',
        cueOrdinal: 3,
        attentionObjectId: 'light-shallows.hero.caribbean-reef-shark'
      });
      expect(attention[0].kind).assertEqual('limited-attention-avoidance');

      const revisit: EcologyVisit = await ledger.nextVisit('light-shallows');
      const revisitDirectives: EcologyDirective[] = await apply.execute(LIGHT_SHALLOWS_LAYERED_ECOLOGY, {
        version: 1,
        sceneId: 'light-shallows',
        programId: 'light-shallows.ecology.v1',
        visit: revisit,
        type: 'revisit',
        cueOrdinal: 1,
        attentionObjectId: ''
      });
      expect(revisitDirectives.length).assertEqual(2);
      expect(revisitDirectives[0].visitOrdinal).assertEqual(2);
      expect(revisitDirectives[0].variantSeed === entry[0].variantSeed).assertFalse();
      expect(renderer.cameraWriteCount).assertEqual(0);
      expect(renderer.automaticSelectionCount).assertEqual(0);
      expect(renderer.heroRouteWriteCount).assertEqual(0);
      expect(JSON.stringify(renderer.directives).includes('camera')).assertFalse();
      expect(JSON.stringify(renderer.directives).includes('automaticSelection')).assertFalse();

      const accepted = decodeLayeredEcologyRuntimeEvent(JSON.stringify({
        version: 1,
        type: 'ecology-presentation-offered',
        eventId: 'light-shallows.ecology.presentation.1',
        sceneId: 'light-shallows',
        programId: 'light-shallows.ecology.v1',
        visitId: 'light-shallows.visit.1',
        visitOrdinal: 1,
        directiveId: 'light-shallows.cue.dwell-nearby-life.visit-1.cue-2',
        targetObjectId: 'light-shallows.school.european-anchovy',
        routeVariantId: 'light-shallows.route.visit-1.seed-8540',
        visibleFrameCount: 12,
        userViewRevisionBefore: 3,
        userViewRevisionAfter: 3,
        selectionCountBefore: 0,
        selectionCountAfter: 0,
        cameraWriteCount: 0,
        automaticSelectionCount: 0,
        heroRouteWriteCount: 0,
        layerKinds: ['distant-life', 'controlled-school', 'hero-life', 'scene-direction']
      }));
      expect(accepted !== null).assertTrue();

      let forcedCameraRejected: boolean = false;
      try {
        decodeLayeredEcologyRuntimeEvent(JSON.stringify({
          version: 1,
          type: 'ecology-presentation-offered',
          eventId: 'light-shallows.ecology.presentation.2',
          sceneId: 'light-shallows',
          programId: 'light-shallows.ecology.v1',
          visitId: 'light-shallows.visit.1',
          visitOrdinal: 1,
          directiveId: 'light-shallows.cue.dwell-nearby-life.visit-1.cue-2',
          targetObjectId: 'light-shallows.school.european-anchovy',
          routeVariantId: 'light-shallows.route.visit-1.seed-8540',
          visibleFrameCount: 12,
          userViewRevisionBefore: 3,
          userViewRevisionAfter: 4,
          selectionCountBefore: 0,
          selectionCountAfter: 1,
          cameraWriteCount: 1,
          automaticSelectionCount: 1,
          heroRouteWriteCount: 0,
          layerKinds: ['distant-life', 'controlled-school', 'hero-life', 'scene-direction']
        }));
      } catch (_error) {
        forcedCameraRejected = true;
      }
      expect(forcedCameraRejected).assertTrue();

      const invalidProgram: LayeredEcologyProgram = {
        version: LIGHT_SHALLOWS_LAYERED_ECOLOGY.version,
        id: LIGHT_SHALLOWS_LAYERED_ECOLOGY.id,
        sceneId: LIGHT_SHALLOWS_LAYERED_ECOLOGY.sceneId,
        layers: LIGHT_SHALLOWS_LAYERED_ECOLOGY.layers.slice(0, 3),
        cues: LIGHT_SHALLOWS_LAYERED_ECOLOGY.cues
      };
      expectEcologyProgramRejected(invalidProgram);
      done();
    });
  });
}
