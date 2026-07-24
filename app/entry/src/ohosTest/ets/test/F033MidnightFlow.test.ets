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

/** F-033 只经第三次真实纵向下潜进入午夜流域，不以桥接注入伪造近黑水体或对象点选。 */
export default function f033MidnightFlowTest(): void {
  describe('DeepSeaF033MidnightFlowTest', () => {
    it('enters real layered bioluminescence and preserves user-initiated hero plus group observation', 0, async (done: Function) => {
      const driver: Driver = Driver.create();
      const ability: UIAbility = await ensureEntryAbility(driver, 15000);
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');

      // 不依赖设备上的前次旅程状态：从产品重播入口回到浅海留白，随后连续完成
      // 三次独立的真实下潜，依次跨过 F-031、F-032 与 F-033 的入口边界。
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

      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const twilightSettled: Component = await waitForExactText(
        driver,
        'deepsea-f032-status',
        '暮光漂流生态已就绪',
        15000
      );
      expect(twilightSettled !== undefined).assertTrue();

      // 第三次近似垂直下潜是午夜入口本身；等待真实四层生态稳定后才触碰
      // 原生无障碍树中由 Three.js 场景给出的两个独立对象入口。
      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const midnightSettled: Component = await waitForExactText(
        driver,
        'deepsea-f033-status',
        '午夜流域生态已就绪',
        17000
      );
      expect(midnightSettled !== undefined).assertTrue();

      const heroHotspot: Component = await driver.waitForComponent(
        ON.text('触碰深水头足类剪影 · 验证点选'),
        6000
      );
      await heroHotspot.click();
      const heroContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：midnight-flow.hero.deepwater-cephalopod'),
        5000
      );
      expect(heroContext !== undefined).assertTrue();
      const heroCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：深水头足类剪影',
        8000
      );
      expect(heroCard !== undefined).assertTrue();
      await driver.click(Math.floor(displaySize.x * 0.28), Math.floor(displaySize.y * 0.94));
      const heroSheet: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料：深水头足类剪影',
        5000
      );
      expect(heroSheet !== undefined).assertTrue();
      const heroSource: Component = await driver.waitForComponent(ON.text('查看出处链接'), 5000);
      await heroSource.click();
      const heroSourceConfirmed: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料出处链接已确认：深水头足类剪影',
        5000
      );
      expect(heroSourceConfirmed !== undefined).assertTrue();
      const heroReturn: Component = await driver.waitForComponent(ON.text('返回观察卡'), 5000);
      await heroReturn.click();
      const heroReturned: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料已返回观察卡：深水头足类剪影',
        5000
      );
      expect(heroReturned !== undefined).assertTrue();
      await driver.delayMs(500);
      await driver.click(Math.floor(displaySize.x * 0.83), Math.floor(displaySize.y * 0.42));
      const heroDismissed: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡已收起，原处观察继续',
        5000
      );
      expect(heroDismissed !== undefined).assertTrue();

      const groupHotspot: Component = await driver.waitForComponent(
        ON.text('触碰发光漂流层 · 验证点选'),
        6000
      );
      await groupHotspot.click();
      const groupContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：midnight-flow.group.luminous-drift'),
        5000
      );
      expect(groupContext !== undefined).assertTrue();
      const groupCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：发光漂流层',
        8000
      );
      expect(groupCard !== undefined).assertTrue();
      await driver.click(Math.floor(displaySize.x * 0.28), Math.floor(displaySize.y * 0.94));
      const groupSheet: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料：发光漂流层',
        5000
      );
      expect(groupSheet !== undefined).assertTrue();
      const groupSource: Component = await driver.waitForComponent(ON.text('查看出处链接'), 5000);
      await groupSource.click();
      const groupSourceConfirmed: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料出处链接已确认：发光漂流层',
        5000
      );
      expect(groupSourceConfirmed !== undefined).assertTrue();
      const groupReturn: Component = await driver.waitForComponent(ON.text('返回观察卡'), 5000);
      await groupReturn.click();
      const groupReturned: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料已返回观察卡：发光漂流层',
        5000
      );
      expect(groupReturned !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F033_UI_MIDNIGHT_COMPLETED');
      done();
    });
  });
}
