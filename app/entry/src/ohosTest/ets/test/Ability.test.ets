import { UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { abilityDelegatorRegistry, Component, Driver, MatchPattern, ON } from '@kit.TestKit';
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
      // The Three.js scene animates continuously, so this page can never become UI-idle.
      await driver.delayMs(500);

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

    it('passes the offline ArkWeb gate and survives foreground recovery', 0, async (done: Function) => {
      const driver = Driver.create();
      const want: Want = {
        bundleName: abilityDelegatorRegistry.getArguments().bundleName,
        moduleName: 'entry',
        abilityName: 'EntryAbility'
      };
      await delegator.startAbility(want);
      await driver.delayMs(500);

      const web: Component = await driver.waitForComponent(ON.id('deepsea-g0-web'), 5000);
      const ready: Component = await driver.waitForComponent(ON.text('原生反向调用已通过'), 10000);
      const sceneContract: Component = await driver.waitForComponent(ON.text('光之浅海场景契约已装配'), 10000);
      const status: Component = await driver.waitForComponent(ON.id('deepsea-g0-native-status'), 5000);
      const hotspot: Component = await driver.waitForComponent(ON.text('触碰鱼群 · 验证点选'), 5000);
      expect(web !== undefined).assertTrue();
      expect(ready !== undefined).assertTrue();
      expect(sceneContract !== undefined).assertTrue();
      expect(await status.getText()).assertEqual('原生反向调用已通过');

      await hotspot.click();
      const selectionAck: Component = await driver.waitForComponent(
        ON.text('ArkTS 回执 #', MatchPattern.CONTAINS),
        5000
      );
      expect(selectionAck !== undefined).assertTrue();
      const observationContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：light-shallows.hero.caribbean-reef-shark'),
        5000
      );
      expect(observationContext !== undefined).assertTrue();

      await driver.pressHome();
      await driver.delayMs(600);
      await delegator.startAbility(want);
      await driver.delayMs(1000);

      const resumedStatus: Component = await driver.waitForComponent(ON.id('deepsea-g0-native-status'), 5000);
      const probe: Component = await driver.waitForComponent(ON.id('deepsea-g0-native-probe'), 5000);
      await probe.click();
      await driver.delayMs(500);
      expect(await resumedStatus.getText()).assertEqual('原生反向调用已通过');
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_G0_UI_ASSERTIONS_PASSED');
      done();
    });

    it('shows the first-descent prompt and completes it with a real downward drag', 0, async (done: Function) => {
      const driver = Driver.create();
      const want: Want = {
        bundleName: abilityDelegatorRegistry.getArguments().bundleName,
        moduleName: 'entry',
        abilityName: 'EntryAbility'
      };
      await delegator.startAbility(want);
      await driver.delayMs(700);

      const replay: Component = await driver.waitForComponent(ON.id('deepsea-f010-replay'), 10000);
      await replay.click();
      const prompt: Component = await driver.waitForComponent(ON.text('轻轻向下，潜入光里'), 5000);
      expect(prompt !== undefined).assertTrue();

      const displaySize = await driver.getDisplaySize();
      const horizontalCenter: number = Math.floor(displaySize.x * 0.5);
      await driver.drag(
        horizontalCenter,
        Math.floor(displaySize.y * 0.32),
        horizontalCenter,
        Math.floor(displaySize.y * 0.72),
        900
      );
      const completed: Component = await driver.waitForComponent(ON.text('首次下潜提示已完成'), 5000);
      expect(completed !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F010_UI_DRAG_COMPLETED');
      done();
    });

    it('keeps local observation inside a bounded one-hand orbit', 0, async (done: Function) => {
      const driver = Driver.create();
      const want: Want = {
        bundleName: abilityDelegatorRegistry.getArguments().bundleName,
        moduleName: 'entry',
        abilityName: 'EntryAbility'
      };
      await delegator.startAbility(want);
      await driver.delayMs(700);

      // The test remains valid on a fresh device profile instead of assuming F-010 state.
      const replay: Component = await driver.waitForComponent(ON.id('deepsea-f010-replay'), 10000);
      await replay.click();
      await driver.waitForComponent(ON.text('轻轻向下，潜入光里'), 5000);
      const displaySize = await driver.getDisplaySize();
      const horizontalCenter: number = Math.floor(displaySize.x * 0.5);
      await driver.drag(
        horizontalCenter,
        Math.floor(displaySize.y * 0.32),
        horizontalCenter,
        Math.floor(displaySize.y * 0.72),
        900
      );
      await driver.waitForComponent(ON.text('首次下潜提示已完成'), 5000);

      const navigationReady: Component = await driver.waitForComponent(ON.id('deepsea-f012-status'), 10000);
      expect(await navigationReady.getText()).assertEqual('局部环视已就绪');
      await driver.drag(
        Math.floor(displaySize.x * 0.82),
        Math.floor(displaySize.y * 0.48),
        Math.floor(displaySize.x * 0.16),
        Math.floor(displaySize.y * 0.48),
        900
      );
      const boundary: Component = await driver.waitForComponent(ON.text('局部观察边界已柔和限制'), 5000);
      expect(boundary !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F012_UI_BOUNDARY_DRAG_COMPLETED');
      done();
    });
  });
}
