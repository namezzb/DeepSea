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

/** F-031 不注入 JS 或直接改渲染状态：只经真实首潜手势触发 3D 到达。 */
export default function f031LightShallowsArrivalTest(): void {
  describe('DeepSeaF031LightShallowsArrivalTest', () => {
    it('moves from a quiet shallow-water opening into a real 3D ecological bloom', 0, async (done: Function) => {
      const driver: Driver = Driver.create();
      const ability: UIAbility = await ensureEntryAbility(driver, 15000);
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');

      // 设备可能保留此前的首次下潜进度；通过产品已有的教学重播入口恢复同一
      // 留白状态，而不是清库或向 ArkWeb 注入内部指令。先等待当前启动完成，
      // 避免与“已完成首潜”的恢复 bloom 并发竞争重播命令。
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
      const replayed: Component = await waitForExactText(
        driver,
        'deepsea-f010-status',
        '首次下潜提示已显示',
        5000
      );
      expect(replayed !== undefined).assertTrue();
      const quiet: Component = await waitForExactText(
        driver,
        'deepsea-f031-status',
        '光之浅海初始留白已就绪',
        8000
      );
      expect(quiet !== undefined).assertTrue();
      const guide: Component = await driver.waitForComponent(ON.text('轻轻向下，潜入光里'), 5000);
      expect(guide !== undefined).assertTrue();

      const displaySize = await driver.getDisplaySize();
      const centerX: number = Math.floor(displaySize.x * 0.5);
      await driver.drag(
        centerX,
        Math.floor(displaySize.y * 0.31),
        centerX,
        Math.floor(displaySize.y * 0.73),
        900
      );
      // “正在汇入”持续约 3.4 秒，但 Mate 60 的 ArkWeb/无障碍树可能在该
      // 过渡结束后才同步这一枚原生锚点。先确认真实首潜已完成，再断言稳定的
      // 三维终态；开始事件与持续时间由 F-031 Hilog 证据单独校验。
      const descentCompleted: Component = await waitForExactText(
        driver,
        'deepsea-f010-status',
        '首次下潜提示已完成',
        5000
      );
      expect(descentCompleted !== undefined).assertTrue();
      const settled: Component = await waitForExactText(
        driver,
        'deepsea-f031-status',
        '光之浅海生态已汇入',
        11000
      );
      expect(settled !== undefined).assertTrue();

      // 汇入后的主角仍必须是用户主动可点选的真实观察对象，不能由到达动画代选。
      const hotspot: Component = await driver.waitForComponent(ON.text('触碰鱼群 · 验证点选'), 5000);
      await hotspot.click();
      const observationContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：light-shallows.hero.caribbean-reef-shark'),
        5000
      );
      expect(observationContext !== undefined).assertTrue();

      // 主角之外，真实 3D 鳀鱼群的 hit target 会跟随当前画面内的个体；先自然
      // 完成主角观察卡并由用户收起，再验证群体也可以进入同一信息路径。
      const heroCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：加勒比礁鲨',
        8000
      );
      expect(heroCard !== undefined).assertTrue();
      // F-031 的完整信息路径不能只证明卡片浮出；在同一光之浅海真实主角上
      // 继续进入科学资料、确认出处并原处返回，避免仅借用 F-042 的历史证据。
      // ArkWeb 的“科学资料”按钮没有稳定 ArkUI 节点，先由卡片稳定锚点确认
      // 用户可见状态，再以真实坐标点按左侧入口。
      await driver.click(
        Math.floor(displaySize.x * 0.28),
        Math.floor(displaySize.y * 0.94)
      );
      const scienceSheet: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料：加勒比礁鲨',
        5000
      );
      expect(scienceSheet !== undefined).assertTrue();
      const sourceLink: Component = await driver.waitForComponent(ON.text('查看出处链接'), 5000);
      await sourceLink.click();
      const sourceRequested: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料出处链接已确认：加勒比礁鲨',
        5000
      );
      expect(sourceRequested !== undefined).assertTrue();
      const returnToCard: Component = await driver.waitForComponent(ON.text('返回观察卡'), 5000);
      await returnToCard.click();
      const scienceReturned: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料已返回观察卡：加勒比礁鲨',
        5000
      );
      expect(scienceReturned !== undefined).assertTrue();
      const heroCardRestored: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：加勒比礁鲨',
        5000
      );
      expect(heroCardRestored !== undefined).assertTrue();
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

      const schoolHotspot: Component = await driver.waitForComponent(
        ON.text('触碰欧洲鳀鱼群 · 验证点选'),
        5000
      );
      await schoolHotspot.click();
      const schoolContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：light-shallows.school.european-anchovy'),
        5000
      );
      expect(schoolContext !== undefined).assertTrue();
      const schoolCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：欧洲鳀鱼群',
        8000
      );
      expect(schoolCard !== undefined).assertTrue();
      await driver.click(
        Math.floor(displaySize.x * 0.83),
        Math.floor(displaySize.y * 0.42)
      );
      const schoolCardDismissed: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡已收起，原处观察继续',
        5000
      );
      expect(schoolCardDismissed !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F031_UI_ARRIVAL_BLOOM_COMPLETED');
      done();
    });
  });
}
