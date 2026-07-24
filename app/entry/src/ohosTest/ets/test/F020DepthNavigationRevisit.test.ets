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
  throw new Error(`等待 ${id} 完成启动超时，当前为“${latest}”。`);
}

/** F-020 必须经四次真实下潜收集已抵达带，再从右缘连续深度仪反向重访。 */
export default function f020DepthNavigationRevisitTest(): void {
  describe('DeepSeaF020DepthNavigationRevisitTest', () => {
    it('revisits a settled ecology band through the real depth rail without restarting the descent', 0, async (done: Function) => {
      const driver: Driver = Driver.create();
      const ability: UIAbility = await ensureEntryAbility(driver, 15000);
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');

      // 与四带首潜用例使用同一产品重播基线。设备可能保留过首潜进度，
      // 不能把上一次的浅海汇入状态误当成本轮第一段已完成。
      await waitForOneOfTexts(
        driver,
        'deepsea-f010-status',
        ['首次下潜提示已显示', '首次下潜提示已完成'],
        15000
      );
      await waitForOneOfTexts(
        driver,
        'deepsea-f031-status',
        ['光之浅海初始留白已就绪', '光之浅海生态正在汇入', '光之浅海生态已汇入'],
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
      const firstDescentCompleted: Component = await waitForExactText(
        driver,
        'deepsea-f010-status',
        '首次下潜提示已完成',
        5000
      );
      expect(firstDescentCompleted !== undefined).assertTrue();
      await waitForExactText(driver, 'deepsea-f031-status', '光之浅海生态已汇入', 11000);
      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      await waitForExactText(driver, 'deepsea-f032-status', '暮光漂流生态已就绪', 15000);
      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      await waitForExactText(driver, 'deepsea-f033-status', '午夜流域生态已就绪', 17000);
      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      await waitForExactText(driver, 'deepsea-f034-status', '深渊静域生态已就绪', 19000);
      const abyssalRecorded: Component = await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪已抵达 深渊静域 4820m · 已抵达 4/4 带',
        6000
      );
      expect(abyssalRecorded !== undefined).assertTrue();

      // 右缘是产品中的真实连续深度仪入口；不向 ArkWeb 注入 command，也不点任何隐藏测试控件。
      await driver.click(Math.floor(displaySize.x * 0.975), Math.floor(displaySize.y * 0.30));
      const depthRailOpen: Component = await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪已展开于 深渊静域 4820m · 已抵达 4/4 带',
        6000
      );
      expect(depthRailOpen !== undefined).assertTrue();

      // ArkWeb 将此按钮的可访问名称发布为 description（而非其嵌套文字节点）。
      // 这里点按真实浮层内相对于视口的暮光节点，并以下方 ArkTS 状态锚点确认结果，
      // 不注入 bridge command，也不使用测试专属入口。
      const depthNavigationPanelX: number = Math.floor(displaySize.x * 0.70);
      const twilightNodeY: number = Math.floor(displaySize.y * 0.275);
      await driver.click(depthNavigationPanelX, twilightNodeY);

      const revisited: Component = await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪已抵达 暮光漂流 620m · 已抵达 4/4 带',
        15000
      );
      expect(revisited !== undefined).assertTrue();
      const twilightEcology: Component = await waitForExactText(
        driver,
        'deepsea-f032-status',
        '暮光漂流生态已就绪',
        6000
      );
      expect(twilightEcology !== undefined).assertTrue();
      const firstDescentRemainsComplete: Component = await waitForExactText(
        driver,
        'deepsea-f010-status',
        '首次下潜提示已完成',
        3000
      );
      expect(firstDescentRemainsComplete !== undefined).assertTrue();

      await driver.click(Math.floor(displaySize.x * 0.975), Math.floor(displaySize.y * 0.30));
      await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪已展开于 暮光漂流 620m · 已抵达 4/4 带',
        6000
      );
      const dismissY: number = Math.floor(displaySize.y * 0.585);
      await driver.click(depthNavigationPanelX, dismissY);
      const dismissed: Component = await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪回到 暮光漂流 620m · 已抵达 4/4 带',
        6000
      );
      expect(dismissed !== undefined).assertTrue();

      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F020_UI_REVISIT_COMPLETED');
      done();
    });
  });
}
