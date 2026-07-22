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

function expectContractRejected(scene: SceneDocument): void {
  let rejected: boolean = false;
  try {
    validateSceneDocument(scene);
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
  });
}
