import { UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { abilityDelegatorRegistry, Component, Driver, ON } from '@kit.TestKit';
import { describe, expect, it } from '@ohos/hypium';

const delegator: abilityDelegatorRegistry.AbilityDelegator = abilityDelegatorRegistry.getAbilityDelegator();

export default function abilityTest() {
  describe('DeepSeaBaselineUiTest', () => {
    it('starts EntryAbility and exposes stable baseline anchors', 0, async (done: Function) => {
      const driver = Driver.create();
      const want: Want = {
        bundleName: abilityDelegatorRegistry.getArguments().bundleName,
        moduleName: 'entry',
        abilityName: 'EntryAbility'
      };
      await delegator.startAbility(want);
      await driver.waitForIdle(1200, 5000);

      const ability: UIAbility = await delegator.getCurrentTopAbility();
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');
      const root: Component = await driver.waitForComponent(ON.id('deepsea-app-root'), 5000);
      const title: Component = await driver.waitForComponent(ON.id('app-title'), 5000);
      const subtitle: Component = await driver.waitForComponent(ON.id('app-subtitle'), 5000);
      expect(root !== undefined).assertTrue();
      expect(await title.getText()).assertEqual('深境');
      expect(await subtitle.getText()).assertContain('世界正在苏醒');
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_UI_ASSERTIONS_PASSED');
      done();
    });
  });
}
