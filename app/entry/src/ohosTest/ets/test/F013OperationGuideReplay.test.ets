import { UIAbility } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Component, Driver, ON } from '@kit.TestKit';
import { describe, expect, it } from '@ohos/hypium';
import { ensureEntryAbility } from './support/EntryAbilityReadiness';

async function waitForExactText(
  driver: Driver,
  id: string,
  expected: string,
  timeoutMs: number
): Promise<Component> {
  const deadline: number = Date.now() + timeoutMs;
  let latest: string = '';
  while (Date.now() < deadline) {
    const component: Component = await driver.waitForComponent(ON.id(id), 1000);
    if (component !== undefined && component !== null) {
      latest = await component.getText();
      if (latest === expected) return component;
    }
    await driver.delayMs(180);
  }
  throw new Error(`等待 ${id} 进入“${expected}”超时，当前为“${latest}”。`);
}

/** F-013 在暮光漂流真机重播三步提示；第二个向下手势必须只完成提示，不能进入午夜流域。 */
export default function f013OperationGuideReplayTest(): void {
  describe('DeepSeaF013OperationGuideReplayTest', () => {
    it('replays real gestures in twilight without resetting or entering the next ecology band', 0, async (done: Function) => {
      const driver: Driver = Driver.create();
      const ability: UIAbility = await ensureEntryAbility(driver, 15000);
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');

      const replay: Component = await driver.waitForComponent(ON.id('deepsea-f010-replay'), 10000);
      await replay.click();
      const replayShown: Component = await waitForExactText(
        driver,
        'deepsea-f010-status',
        '首次下潜提示已显示',
        5000
      );
      expect(replayShown !== undefined).assertTrue();
      await driver.waitForComponent(ON.text('轻轻向下，潜入光里'), 5000);

      const displaySize = await driver.getDisplaySize();
      const centerX: number = Math.floor(displaySize.x * 0.5);
      const dragStartY: number = Math.floor(displaySize.y * 0.31);
      const dragEndY: number = Math.floor(displaySize.y * 0.73);
      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const firstDescentCompleted: Component = await waitForExactText(
        driver,
        'deepsea-f010-status',
        '首次下潜提示已完成',
        6000
      );
      expect(firstDescentCompleted !== undefined).assertTrue();
      const shallowSettled: Component = await waitForExactText(
        driver,
        'deepsea-f031-status',
        '光之浅海生态已汇入',
        11000
      );
      expect(shallowSettled !== undefined).assertTrue();

      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const twilightSettled: Component = await waitForExactText(
        driver,
        'deepsea-f032-status',
        '暮光漂流生态已就绪',
        15000
      );
      expect(twilightSettled !== undefined).assertTrue();

      const settings: Component = await driver.waitForComponent(ON.text('设置 · 操作提示'), 5000);
      await settings.click();
      const orbit: Component = await waitForExactText(
        driver,
        'deepsea-f013-status',
        '操作提示：暮光漂流 · 轻轻横向拖动，环视眼前',
        6000
      );
      expect(orbit !== undefined).assertTrue();

      await driver.drag(
        Math.floor(displaySize.x * 0.82),
        Math.floor(displaySize.y * 0.48),
        Math.floor(displaySize.x * 0.16),
        Math.floor(displaySize.y * 0.48),
        900
      );
      const descend: Component = await waitForExactText(
        driver,
        'deepsea-f013-status',
        '操作提示：暮光漂流 · 轻轻向下拖动，感受深度方向',
        6000
      );
      expect(descend !== undefined).assertTrue();

      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const focus: Component = await waitForExactText(
        driver,
        'deepsea-f013-status',
        '操作提示：暮光漂流 · 触碰眼前生命，开始观察',
        6000
      );
      expect(focus !== undefined).assertTrue();

      const squid: Component = await driver.waitForComponent(ON.text('触碰玻璃乌贼 · 验证点选'), 6000);
      await squid.click();
      const completed: Component = await waitForExactText(
        driver,
        'deepsea-f013-status',
        '操作提示已完成，仍在暮光漂流',
        7000
      );
      expect(completed !== undefined).assertTrue();
      const stillTwilight: Component = await waitForExactText(
        driver,
        'deepsea-f032-status',
        '暮光漂流生态已就绪',
        3000
      );
      expect(stillTwilight !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F013_UI_OPERATION_GUIDE_COMPLETED');
      done();
    });
  });
}
