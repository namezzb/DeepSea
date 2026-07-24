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

/** F-034 只通过第四次真实纵向下潜抵达深渊静域，不向 ArkWeb 注入任何场景状态。 */
export default function f034AbyssalStillnessTest(): void {
  describe('DeepSeaF034AbyssalStillnessTest', () => {
    it('enters real abyssal stillness and keeps silhouette plus terrain observation user initiated', 0, async (done: Function) => {
      const driver: Driver = Driver.create();
      const ability: UIAbility = await ensureEntryAbility(driver, 15000);
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');

      // 从产品重播入口恢复统一浅海留白；四次独立的真实纵向下潜依次经过
      // F-031、F-032、F-033 与 F-034 的入口边界，不能以桥接命令跳过前序生态带。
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

      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const midnightSettled: Component = await waitForExactText(
        driver,
        'deepsea-f033-status',
        '午夜流域生态已就绪',
        17000
      );
      expect(midnightSettled !== undefined).assertTrue();

      // 第四次近似垂直下潜才会触发深渊静域；等待真实地形、极慢粒子与
      // 稀疏生命全部稳定后，才允许触碰原生无障碍树中独立暴露的对象入口。
      await driver.drag(centerX, dragStartY, centerX, dragEndY, 900);
      const abyssalSettled: Component = await waitForExactText(
        driver,
        'deepsea-f034-status',
        '深渊静域生态已就绪',
        19000
      );
      expect(abyssalSettled !== undefined).assertTrue();

      const heroHotspot: Component = await driver.waitForComponent(
        ON.text('触碰深渊鲨形剪影 · 验证点选'),
        6000
      );
      await heroHotspot.click();
      const heroContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：abyssal-stillness.hero.abyssal-shark-silhouette'),
        5000
      );
      expect(heroContext !== undefined).assertTrue();
      const heroCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：深渊鲨形剪影',
        8000
      );
      expect(heroCard !== undefined).assertTrue();
      await driver.click(Math.floor(displaySize.x * 0.28), Math.floor(displaySize.y * 0.94));
      const heroSheet: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料：深渊鲨形剪影',
        5000
      );
      expect(heroSheet !== undefined).assertTrue();
      const heroSource: Component = await driver.waitForComponent(ON.text('查看出处链接'), 5000);
      await heroSource.click();
      const heroSourceConfirmed: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料出处链接已确认：深渊鲨形剪影',
        5000
      );
      expect(heroSourceConfirmed !== undefined).assertTrue();
      const heroReturn: Component = await driver.waitForComponent(ON.text('返回观察卡'), 5000);
      await heroReturn.click();
      const heroReturned: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料已返回观察卡：深渊鲨形剪影',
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

      const terrainHotspot: Component = await driver.waitForComponent(
        ON.text('触碰压力脊地形 · 验证点选'),
        6000
      );
      await terrainHotspot.click();
      const terrainContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：abyssal-stillness.pressure-ridge'),
        5000
      );
      expect(terrainContext !== undefined).assertTrue();
      const terrainCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：压力脊地形',
        8000
      );
      expect(terrainCard !== undefined).assertTrue();
      await driver.click(Math.floor(displaySize.x * 0.28), Math.floor(displaySize.y * 0.94));
      const terrainSheet: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料：压力脊地形',
        5000
      );
      expect(terrainSheet !== undefined).assertTrue();
      const terrainSource: Component = await driver.waitForComponent(ON.text('查看出处链接'), 5000);
      await terrainSource.click();
      const terrainSourceConfirmed: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料出处链接已确认：压力脊地形',
        5000
      );
      expect(terrainSourceConfirmed !== undefined).assertTrue();
      const terrainReturn: Component = await driver.waitForComponent(ON.text('返回观察卡'), 5000);
      await terrainReturn.click();
      const terrainReturned: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料已返回观察卡：压力脊地形',
        5000
      );
      expect(terrainReturned !== undefined).assertTrue();

      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F034_UI_ABYSSAL_COMPLETED');
      done();
    });
  });
}
