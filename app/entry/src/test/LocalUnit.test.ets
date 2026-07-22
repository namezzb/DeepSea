import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { LIGHT_SHALLOWS_SCENE } from '../main/ets/features/exploration/application/contracts/LightShallowsScene';
import { ObservationContext, OceanRenderer, RendererEvent } from '../main/ets/features/exploration/application/ports/OceanRenderer';
import { EnterObservationScene, ResolveObservationContext } from '../main/ets/features/exploration/application/usecases/SceneUseCases';
import { SceneDocument, validateSceneDocument } from '../main/ets/features/exploration/domain/SceneDocument';

class FakeOceanRenderer implements OceanRenderer {
  async loadScene(scene: SceneDocument): Promise<RendererEvent> {
    return { version: 1, type: 'scene-loaded', requestId: 'fake-load-1', sceneId: scene.id, objectId: '' };
  }

  async focusObject(sceneId: string, objectId: string): Promise<RendererEvent> {
    return { version: 1, type: 'object-focused', requestId: 'fake-focus-1', sceneId, objectId };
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
  });
}
