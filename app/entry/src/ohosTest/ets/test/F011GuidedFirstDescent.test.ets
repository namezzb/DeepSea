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

async function waitForOneOfTexts(
  driver: Driver,
  id: string,
  expected: string[],
  timeoutMs: number
): Promise<Component> {
  const deadline: number = Date.now() + timeoutMs;
  let latest: string = '';
  while (Date.now() < deadline) {
    const component: Component = await driver.waitForComponent(ON.id(id), 1000);
    if (component !== undefined && component !== null) {
      latest = await component.getText();
      if (expected.includes(latest)) return component;
    }
    await driver.delayMs(180);
  }
  throw new Error(`等待 ${id} 启动超时，当前为“${latest}”。`);
}

/** F-011 用四次真实竖向下潜走完整条已有三维路线，不以桥接命令伪造任何带的抵达。 */
export default function f011GuidedFirstDescentTest(): void {
  describe('DeepSeaF011GuidedFirstDescentTest', () => {
    it('keeps four observation bands ordered while allowing an early, non-forced completion', 0, async (done: Function) => {
      const driver: Driver = Driver.create();
      const ability: UIAbility = await ensureEntryAbility(driver, 15000);
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');

      await waitForOneOfTexts(
        driver,
        'deepsea-f010-status',
        ['首次下潜提示已显示', '首次下潜提示已完成'],
        15000
      );
      const replay: Component = await driver.waitForComponent(ON.id('deepsea-f010-replay'), 10000);
      await replay.click();
      const prompt: Component = await driver.waitForComponent(ON.text('轻轻向下，潜入光里'), 5000);
      expect(prompt !== undefined).assertTrue();
      const quiet: Component = await waitForExactText(
        driver,
        'deepsea-f031-status',
        '光之浅海初始留白已就绪',
        8000
      );
      expect(quiet !== undefined).assertTrue();

      const displaySize = await driver.getDisplaySize();
      const centerX: number = Math.floor(displaySize.x * 0.5);
      const dragStartY: number = Math.floor(displaySize.y * 0.31);
      const dragEndY: number = Math.floor(displaySize.y * 0.73);

      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const shallowSettled: Component = await waitForExactText(
        driver,
        'deepsea-f031-status',
        '光之浅海生态已汇入',
        11000
      );
      expect(shallowSettled !== undefined).assertTrue();
      const shallowStage: Component = await waitForExactText(
        driver,
        'deepsea-f011-status',
        '首潜正在光之浅海留出观察空间',
        3000
      );
      expect(shallowStage !== undefined).assertTrue();

      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const twilightSettled: Component = await waitForExactText(
        driver,
        'deepsea-f032-status',
        '暮光漂流生态已就绪',
        15000
      );
      expect(twilightSettled !== undefined).assertTrue();
      const twilightStage: Component = await waitForExactText(
        driver,
        'deepsea-f011-status',
        '首潜正在暮光漂流留出观察空间',
        3000
      );
      expect(twilightStage !== undefined).assertTrue();

      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const midnightSettled: Component = await waitForExactText(
        driver,
        'deepsea-f033-status',
        '午夜流域生态已就绪',
        17000
      );
      expect(midnightSettled !== undefined).assertTrue();
      const midnightStage: Component = await waitForExactText(
        driver,
        'deepsea-f011-status',
        '首潜正在午夜流域留出观察空间',
        3000
      );
      expect(midnightStage !== undefined).assertTrue();

      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const abyssalSettled: Component = await waitForExactText(
        driver,
        'deepsea-f034-status',
        '深渊静域生态已就绪',
        19000
      );
      expect(abyssalSettled !== undefined).assertTrue();
      const completed: Component = await waitForExactText(
        driver,
        'deepsea-f011-status',
        '首潜四带路径已完成，可继续安静观察',
        3000
      );
      expect(completed !== undefined).assertTrue();

      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F011_UI_GUIDED_DESCENT_COMPLETED');
      done();
    });
  });
}
