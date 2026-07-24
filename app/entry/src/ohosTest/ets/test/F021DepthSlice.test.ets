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

/** F-021 只允许从真实深度仪当前带进入；切片拖动不重访、不重置局部观察姿态。 */
export default function f021DepthSliceTest(): void {
  describe('DeepSeaF021DepthSliceTest', () => {
    it('opens a real macro depth slice from the current rail node and returns to the same observation', 0, async (done: Function) => {
      const driver: Driver = Driver.create();
      const ability: UIAbility = await ensureEntryAbility(driver, 15000);
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');

      await waitForOneOfTexts(
        driver,
        'deepsea-f010-status',
        ['首次下潜提示已显示', '首次下潜提示已完成'],
        30000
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
      await waitForExactText(driver, 'deepsea-f031-status', '光之浅海初始留白已就绪', 8000);

      const displaySize = await driver.getDisplaySize();
      const centerX: number = Math.floor(displaySize.x * 0.5);
      const dragStartY: number = Math.floor(displaySize.y * 0.31);
      const dragEndY: number = Math.floor(displaySize.y * 0.73);
      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      await waitForExactText(driver, 'deepsea-f010-status', '首次下潜提示已完成', 5000);
      await waitForExactText(driver, 'deepsea-f031-status', '光之浅海生态已汇入', 11000);
      await waitForExactText(driver, 'deepsea-f012-status', '局部环视已就绪', 6000);

      // 先形成真实、非初始的局部观察姿态；F-021 返回后必须保留它。
      await driver.drag(
        Math.floor(displaySize.x * 0.65),
        Math.floor(displaySize.y * 0.48),
        Math.floor(displaySize.x * 0.37),
        Math.floor(displaySize.y * 0.48),
        800
      );
      await waitForExactText(driver, 'deepsea-f012-status', '局部环视已就绪', 4000);

      // 真实右缘深度仪先展开 F-020；其中当前深度节点才是 F-021 的入口。
      await driver.click(Math.floor(displaySize.x * 0.975), Math.floor(displaySize.y * 0.30));
      await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪已展开于 光之浅海 86m · 已抵达 1/4 带',
        6000
      );
      // 等待 ArkWeb 当前带按钮真正进入可访问树，再执行真实点击；不能把
      // ArkTS 收到 F-020 的同步状态误当作 Web 浮层已经可命中。
      const depthSliceEntry: Component = await driver.waitForComponent(
        ON.text('当前深度 · 光之浅海 86 米 · 展开全海洋深度切片'),
        3000
      );
      expect(depthSliceEntry !== undefined).assertTrue();
      // 通过 ArkWeb 真实语义按钮执行激活；嵌入式 Web 的坐标换算不应成为
      // 验收对产品交互的替身。
      await depthSliceEntry.click();
      await waitForExactText(
        driver,
        'deepsea-f021-status',
        '深度切片已展开于 光之浅海 86m · 典型关系非实时',
        7000
      );

      // 在真实覆盖层纵向浏览完整剖面；该动作不能落入海洋 canvas 而触发重访或镜头移动。
      await driver.drag(
        centerX,
        Math.floor(displaySize.y * 0.40),
        centerX,
        Math.floor(displaySize.y * 0.78),
        900
      );
      await waitForExactText(
        driver,
        'deepsea-f021-status',
        '深度切片已浏览完整剖面 · 当前典型关系已更新',
        7000
      );
      await waitForExactText(
        driver,
        'deepsea-f020-status',
        '连续深度仪回到 光之浅海 86m · 已抵达 1/4 带',
        3000
      );
      await waitForExactText(driver, 'deepsea-f012-status', '局部环视已就绪', 3000);

      const returnToOcean: Component = await driver.waitForComponent(ON.text('回到眼前海洋'), 3000);
      expect(returnToOcean !== undefined).assertTrue();
      const returnCenter = await returnToOcean.getBoundsCenter();
      await driver.click(returnCenter.x, returnCenter.y);
      await waitForExactText(
        driver,
        'deepsea-f021-status',
        '深度切片已回到 光之浅海 86m 的原处观察',
        7000
      );
      await waitForExactText(driver, 'deepsea-f012-status', '局部环视已就绪', 3000);
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F021_UI_SLICE_COMPLETED');
      done();
    });
  });
}
