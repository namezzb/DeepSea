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

async function waitForTextContaining(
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
      if (latest.includes(expected)) return component;
    }
    await driver.delayMs(180);
  }
  throw new Error(`等待 ${id} 包含“${expected}”超时，当前为“${latest}”。`);
}

/** F-060 只由真实 settled / ecology presentation 形成节点，并从深度仪回望。 */
export default function f060VoyageTrailTest(): void {
  describe('DeepSeaF060VoyageTrailTest', () => {
    it('records sparse local memories and revisits one from the depth instrument', 0, async (done: Function) => {
      const driver: Driver = Driver.create();
      const ability: UIAbility = await ensureEntryAbility(driver, 15000);
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');

      await waitForOneOfTexts(
        driver,
        'deepsea-f010-status',
        ['首次下潜提示已显示', '首次下潜提示已完成'],
        30000
      );
      const replay: Component = await driver.waitForComponent(ON.id('deepsea-f010-replay'), 10000);
      await replay.click();
      await driver.waitForComponent(ON.text('轻轻向下，潜入光里'), 5000);
      await waitForExactText(driver, 'deepsea-f031-status', '光之浅海初始留白已就绪', 10000);

      const displaySize = await driver.getDisplaySize();
      const centerX: number = Math.floor(displaySize.x * 0.5);
      const dragStartY: number = Math.floor(displaySize.y * 0.31);
      const dragEndY: number = Math.floor(displaySize.y * 0.73);
      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      await waitForExactText(driver, 'deepsea-f010-status', '首次下潜提示已完成', 6000);
      await waitForExactText(driver, 'deepsea-f031-status', '光之浅海生态已汇入', 12000);
      await waitForTextContaining(driver, 'deepsea-f060-status', '深境航迹已保留', 8000);

      // 一次真实横向观察让已编排的附近生命完成可见 presentation；它不是自动点选。
      await driver.drag(
        Math.floor(displaySize.x * 0.67),
        Math.floor(displaySize.y * 0.48),
        Math.floor(displaySize.x * 0.35),
        Math.floor(displaySize.y * 0.48),
        800
      );
      await waitForTextContaining(driver, 'deepsea-f060-status', '深境航迹已保留', 9000);

      // 先通过真实深度仪看到自动记忆节点，而不是注入 Web command。
      await driver.click(Math.floor(displaySize.x * 0.975), Math.floor(displaySize.y * 0.30));
      await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪已展开于 光之浅海 86m · 已抵达 1/4 带',
        7000
      );
      // 动态插入的 ArkWeb 航迹按钮不一定进入 Hypium 的文字查询树；
      // 后面的暮光阶段会用同一个真实浮层坐标点击它，状态锚点负责确认回访。
      const dismiss: Component = await driver.waitForComponent(ON.text('回到眼前'), 3000);
      await dismiss.click();
      await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪回到 光之浅海 86m · 已抵达 1/4 带',
        5000
      );

      // 再次主动下潜形成第二个生态转折，然后从航迹节点回望已抵达的浅海。
      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      await waitForExactText(driver, 'deepsea-f032-status', '暮光漂流生态已就绪', 18000);
      await waitForTextContaining(driver, 'deepsea-f060-status', '深境航迹已保留', 8000);

      await driver.click(Math.floor(displaySize.x * 0.975), Math.floor(displaySize.y * 0.30));
      await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪已展开于 暮光漂流 620m · 已抵达 2/4 带',
        7000
      );
      // 航迹列表位于四带列表下方；在 816px 视口中，浅海节点的
      // 可点击行约在 54% 高度。这里是产品浮层坐标，不是隐藏测试控件。
      await driver.click(
        Math.floor(displaySize.x * 0.70),
        Math.floor(displaySize.y * 0.54)
      );
      await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪已抵达 光之浅海 86m · 已抵达 2/4 带',
        15000
      );

      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F060_UI_TRAIL_REVISIT_COMPLETED');
      done();
    });
  });
}
