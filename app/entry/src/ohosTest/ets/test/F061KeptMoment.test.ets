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

function parseMemoryNodeCount(text: string): number {
  const matched: RegExpMatchArray | null = text.match(/(\d+)\s*个记忆节点/);
  if (matched === null) {
    throw new Error(`无法从航迹状态中提取记忆节点数量：${text}`);
  }
  return Number.parseInt(matched[1], 10);
}

async function clickMemoryAction(driver: Driver, x: number, y: number): Promise<void> {
  const action: Component | null = await driver.waitForComponent(
    ON.id('observation-card-memory-action'),
    5000
  );
  if (action !== undefined && action !== null) {
    await action.click();
    return;
  }
  await driver.click(x, y);
}

/** F-061 只把用户主动留住的普通相遇写入航迹，并且重复提交不再新增节点。 */
export default function f061KeptMomentTest(): void {
  describe('DeepSeaF061KeptMomentTest', () => {
    it('records one chosen encounter and suppresses duplicate saves', 0, async (done: Function) => {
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
      await waitForExactText(driver, 'deepsea-f031-status', '光之浅海生态已汇入', 12000);

      const hotspot: Component = await driver.waitForComponent(
        ON.text('触碰欧洲鳀鱼群 · 验证点选'),
        5000
      );
      await hotspot.click();
      const observationContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：light-shallows.school.european-anchovy'),
        5000
      );
      expect(observationContext !== undefined).assertTrue();
      const heroCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：欧洲鳀鱼群',
        8000
      );
      expect(heroCard !== undefined).assertTrue();

      const trailBeforeComponent: Component = await waitForTextContaining(
        driver,
        'deepsea-f060-status',
        '个记忆节点',
        8000
      );
      const trailBeforeText: string = await trailBeforeComponent.getText();
      const trailBeforeCount: number = parseMemoryNodeCount(trailBeforeText);

      const memoryButtonX: number = Math.floor(displaySize.x * 0.50);
      const memoryButtonY: number = Math.floor(displaySize.y * 0.94);
      await clickMemoryAction(driver, memoryButtonX, memoryButtonY);
      const recordedComponent: Component = await waitForTextContaining(
        driver,
        'deepsea-f060-status',
        '深境航迹已留住此刻',
        8000
      );
      const recordedText: string = await recordedComponent.getText();
      const trailAfterCount: number = parseMemoryNodeCount(recordedText);
      expect(trailAfterCount).assertEqual(trailBeforeCount + 1);

      await clickMemoryAction(driver, memoryButtonX, memoryButtonY);
      const duplicateComponent: Component = await waitForTextContaining(
        driver,
        'deepsea-f060-status',
        '深境航迹已留住过这一刻',
        8000
      );
      const duplicateText: string = await duplicateComponent.getText();
      const duplicateCount: number = parseMemoryNodeCount(duplicateText);
      expect(duplicateCount).assertEqual(trailAfterCount);

      await driver.click(Math.floor(displaySize.x * 0.83), Math.floor(displaySize.y * 0.42));
      const cardDismissed: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡已收起，原处观察继续',
        5000
      );
      expect(cardDismissed !== undefined).assertTrue();

      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F061_UI_MOMENT_COMPLETED');
      done();
    });
  });
}
