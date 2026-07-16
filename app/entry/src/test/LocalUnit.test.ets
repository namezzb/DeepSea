import { describe, it, expect } from '@ohos/hypium';
import { FISH_SPECS, hasValidSceneConfiguration, positionAt, wrapProgress } from '../main/ets/model/OceanSceneModel';

export default function localUnitTest() {
  describe('OceanSceneModel', () => {
    it('keeps a rich deterministic scene configuration', 0, () => {
      expect(FISH_SPECS.length).assertEqual(7);
      expect(hasValidSceneConfiguration(FISH_SPECS)).assertTrue();
      expect(positionAt(FISH_SPECS[0], FISH_SPECS[0].initialProgress) > 0).assertTrue();
    });

    it('wraps animation progress without leaving the route', 0, () => {
      expect(wrapProgress(0.25)).assertEqual(0.25);
      expect(wrapProgress(1.25)).assertEqual(0.25);
      expect(positionAt(FISH_SPECS[0], 0)).assertEqual(FISH_SPECS[0].startX);
      expect(positionAt(FISH_SPECS[0], 1)).assertEqual(FISH_SPECS[0].startX);
    });
  });
}
