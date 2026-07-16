import { hilog } from '@kit.PerformanceAnalysisKit';
import { UIAbility, Want } from '@kit.AbilityKit';
import { abilityDelegatorRegistry, Component, Driver, ON } from '@kit.TestKit';
import { describe, it, expect } from '@ohos/hypium';

const delegator: abilityDelegatorRegistry.AbilityDelegator = abilityDelegatorRegistry.getAbilityDelegator();

export default function abilityTest() {
  describe('CoralGardenUiTest', () => {
    it('shows the ocean scene and its observation anchors', 0, async (done: Function) => {
      const driver = Driver.create();
      const want: Want = {
        bundleName: abilityDelegatorRegistry.getArguments().bundleName,
        moduleName: 'entry',
        abilityName: 'EntryAbility'
      };
      await delegator.startAbility(want);
      await driver.waitForIdle(1500, 5000);

      const ability: UIAbility = await delegator.getCurrentTopAbility();
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');

      const scene: Component = await driver.waitForComponent(ON.id('ocean-demo-root'), 5000);
      const status: Component = await driver.waitForComponent(ON.id('scene-status'), 5000);
      const coral: Component = await driver.waitForComponent(ON.id('coral-garden'), 5000);

      expect(scene !== undefined).assertTrue();
      expect(status !== undefined).assertTrue();
      expect(coral !== undefined).assertTrue();
      expect(await status.getText()).assertContain('18 m');
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_UI_ASSERTIONS_PASSED');
      done();
    });
  });
}
