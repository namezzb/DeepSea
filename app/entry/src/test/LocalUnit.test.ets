import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { LIGHT_SHALLOWS_SCENE } from '../main/ets/features/exploration/application/contracts/LightShallowsScene';
import { ObservationContext, OceanRenderer, RendererEvent } from '../main/ets/features/exploration/application/ports/OceanRenderer';
import { EnterObservationScene, ResolveObservationContext } from '../main/ets/features/exploration/application/usecases/SceneUseCases';
import { SceneDocument, validateSceneDocument } from '../main/ets/features/exploration/domain/SceneDocument';
import { FirstDescentGuidePresentation, FirstDescentGuideProgress } from '../main/ets/features/journey/application/ports/FirstDescentGuide';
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
import { LIGHT_SHALLOWS_LAYERED_ECOLOGY } from '../main/ets/features/ecology/application/contracts/LightShallowsLayeredEcology';
import { EcologyVisitLedger } from '../main/ets/features/ecology/application/ports/EcologyVisitLedger';
import {
  decodeLayeredEcologyRuntimeEvent,
  LayeredEcologyRenderer,
  LayeredEcologyRendererEvent
} from '../main/ets/features/ecology/application/ports/LayeredEcologyRenderer';
import { ApplyEcologySignal, ConfigureLayeredEcology } from '../main/ets/features/ecology/application/usecases/LayeredEcologyUseCases';
import {
  EcologyDirective,
  EcologySignal,
  EcologyVisit,
  LayeredEcologyProgram,
  validateLayeredEcologyProgram
} from '../main/ets/features/ecology/domain/LayeredEcology';
import { LIGHT_SHALLOWS_OBSERVATION_CATALOG } from '../main/ets/features/observation/application/contracts/LightShallowsObservation';
import { LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG } from '../main/ets/features/observation/application/contracts/LightShallowsObservationCards';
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
import {
  ScienceSheet,
  ScienceSheetDismissal,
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

class FakeEcologyVisitLedger implements EcologyVisitLedger {
  private ordinal: number = 0;

  async nextVisit(sceneId: string): Promise<EcologyVisit> {
    this.ordinal += 1;
    return { id: `${sceneId}.visit.${this.ordinal}`, sceneId, ordinal: this.ordinal };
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
