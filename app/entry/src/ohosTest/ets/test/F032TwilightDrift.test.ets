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

/** F-032 只经两次真实纵向下潜进入暮光带，不以 Web 注入伪造生态转折。 */
export default function f032TwilightDriftTest(): void {
  describe('DeepSeaF032TwilightDriftTest', () => {
    it('enters a real twilight life stream and keeps hero plus group observation user initiated', 0, async (done: Function) => {
      const driver: Driver = Driver.create();
      const ability: UIAbility = await ensureEntryAbility(driver, 15000);
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');

      // 无论设备是否保留过首潜进度，都经产品已有重播入口回到同一浅海留白，
      // 然后用两次独立的真实下潜手势跨过 F-031 与 F-032 边界。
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
      const descentCompleted: Component = await waitForExactText(
        driver,
        'deepsea-f010-status',
        '首次下潜提示已完成',
        5000
      );
      expect(descentCompleted !== undefined).assertTrue();
      const shallowSettled: Component = await waitForExactText(
        driver,
        'deepsea-f031-status',
        '光之浅海生态已汇入',
        11000
      );
      expect(shallowSettled !== undefined).assertTrue();

      // 第二次明确、近似垂直的下潜才可请求暮光带；此手势不会直接修改镜头、
      // 选择主角或跳过余光消退的真实三维转场。
      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const twilightSettled: Component = await waitForExactText(
        driver,
        'deepsea-f032-status',
        '暮光漂流生态已就绪',
        15000
      );
      expect(twilightSettled !== undefined).assertTrue();

      const glassSquidHotspot: Component = await driver.waitForComponent(
        ON.text('触碰玻璃乌贼 · 验证点选'),
        5000
      );
      await glassSquidHotspot.click();
      const heroContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：twilight-drift.hero.glass-squid'),
        5000
      );
      expect(heroContext !== undefined).assertTrue();
      const heroCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：玻璃乌贼',
        8000
      );
      expect(heroCard !== undefined).assertTrue();

      // 与 F-031 一样，资料入口必须来自已呈现的真实观察卡，不从测试中直接
      // 调用 native bridge；随后证明出处与原卡返回仍保持同一对象上下文。
      await driver.click(
        Math.floor(displaySize.x * 0.28),
        Math.floor(displaySize.y * 0.94)
      );
      const scienceSheet: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料：玻璃乌贼',
        5000
      );
      expect(scienceSheet !== undefined).assertTrue();
      const sourceLink: Component = await driver.waitForComponent(ON.text('查看出处链接'), 5000);
      await sourceLink.click();
      const sourceRequested: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料出处链接已确认：玻璃乌贼',
        5000
      );
      expect(sourceRequested !== undefined).assertTrue();
      const returnToCard: Component = await driver.waitForComponent(ON.text('返回观察卡'), 5000);
      await returnToCard.click();
      const scienceReturned: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料已返回观察卡：玻璃乌贼',
        5000
      );
      expect(scienceReturned !== undefined).assertTrue();
      // ArkWeb 资料层有 180ms 的退场动画；等它释放空白水域命中后再做真实
      // 空白点按，避免把同一手势截在尚未完成退场的资料面板上。
      await driver.delayMs(500);

      await driver.click(
        Math.floor(displaySize.x * 0.83),
        Math.floor(displaySize.y * 0.42)
      );
      const heroCardDismissed: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡已收起，原处观察继续',
        5000
      );
      expect(heroCardDismissed !== undefined).assertTrue();

      const salpChainHotspot: Component = await driver.waitForComponent(
        ON.text('触碰盐水管链 · 验证点选'),
        5000
      );
      await salpChainHotspot.click();
      const groupContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：twilight-drift.stream.salp-chain'),
        5000
      );
      expect(groupContext !== undefined).assertTrue();
      const groupCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：海樽生命链',
        8000
      );
      expect(groupCard !== undefined).assertTrue();
      await driver.click(
        Math.floor(displaySize.x * 0.28),
        Math.floor(displaySize.y * 0.94)
      );
      const groupScienceSheet: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料：海樽生命链',
        5000
      );
      expect(groupScienceSheet !== undefined).assertTrue();
      const groupSourceLink: Component = await driver.waitForComponent(ON.text('查看出处链接'), 5000);
      await groupSourceLink.click();
      const groupSourceRequested: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料出处链接已确认：海樽生命链',
        5000
      );
      expect(groupSourceRequested !== undefined).assertTrue();
      const groupReturnToCard: Component = await driver.waitForComponent(ON.text('返回观察卡'), 5000);
      await groupReturnToCard.click();
      const groupScienceReturned: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料已返回观察卡：海樽生命链',
        5000
      );
      expect(groupScienceReturned !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F032_UI_TWILIGHT_COMPLETED');
      done();
    });
  });
}
