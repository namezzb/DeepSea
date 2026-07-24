import { UIAbility } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Component, Driver, MatchPattern, ON } from '@kit.TestKit';
import { describe, expect, it } from '@ohos/hypium';
import f011GuidedFirstDescentTest from './F011GuidedFirstDescent.test';
import f013OperationGuideReplayTest from './F013OperationGuideReplay.test';
import f020DepthNavigationRevisitTest from './F020DepthNavigationRevisit.test';
import f021DepthSliceTest from './F021DepthSlice.test';
import f060VoyageTrailTest from './F060VoyageTrail.test';
import f061KeptMomentTest from './F061KeptMoment.test';
import f031LightShallowsArrivalTest from './F031LightShallowsArrival.test';
import f032TwilightDriftTest from './F032TwilightDrift.test';
import f033MidnightFlowTest from './F033MidnightFlow.test';
import f034AbyssalStillnessTest from './F034AbyssalStillness.test';
import f050NativeBridgeTest from './F050NativeBridge.test';
import f050OfflineContextualQaTest from './F050OfflineContextualQa.test';
import f050PlatformCapabilityTest from './F050PlatformCapability.test';
import { ensureEntryAbility } from './support/EntryAbilityReadiness';

/**
 * ArkWeb 的无障碍树可能短暂保留已移除节点的文本；产品状态必须以原生
 * ArkUI 锚点的当前值为准，不能把 ON.text 的历史命中当成状态转换证据。
 */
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
    await driver.delayMs(200);
  }
  throw new Error(`等待 ${id} 进入“${expected}”超时，当前为“${latest}”。`);
}

export default function abilityTest() {
  describe('DeepSeaBaselineUiTest', () => {
    it('starts EntryAbility and exposes stable baseline anchors', 0, async (done: Function) => {
      const driver = Driver.create();
      const ability: UIAbility = await ensureEntryAbility(driver, 15000);
      expect(ability.context.abilityInfo.name).assertEqual('EntryAbility');
      const root: Component = await driver.waitForComponent(ON.id('deepsea-app-root'), 5000);
      const title: Component = await driver.waitForComponent(ON.id('app-title'), 5000);
      const subtitle: Component = await driver.waitForComponent(ON.id('app-subtitle'), 5000);
      expect(root !== undefined).assertTrue();
      expect(await title.getText()).assertEqual('深境');
      expect(await subtitle.getText()).assertContain('世界正在苏醒');
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_UI_ASSERTIONS_PASSED');
      done();
    });

    it('passes the offline ArkWeb gate and survives foreground recovery', 0, async (done: Function) => {
      const driver = Driver.create();
      await ensureEntryAbility(driver, 15000);

      const web: Component = await driver.waitForComponent(ON.id('deepsea-g0-web'), 5000);
      const ready: Component = await driver.waitForComponent(ON.text('原生反向调用已通过'), 10000);
      const sceneContract: Component = await driver.waitForComponent(ON.text('光之浅海场景契约已装配'), 10000);
      const status: Component = await driver.waitForComponent(ON.id('deepsea-g0-native-status'), 5000);
      const hotspot: Component = await driver.waitForComponent(ON.text('触碰鱼群 · 验证点选'), 5000);
      expect(web !== undefined).assertTrue();
      expect(ready !== undefined).assertTrue();
      expect(sceneContract !== undefined).assertTrue();
      expect(await status.getText()).assertEqual('原生反向调用已通过');

      await hotspot.click();
      const selectionAck: Component = await driver.waitForComponent(
        ON.text('ArkTS 回执 #', MatchPattern.CONTAINS),
        5000
      );
      expect(selectionAck !== undefined).assertTrue();
      const observationContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：light-shallows.hero.caribbean-reef-shark'),
        5000
      );
      expect(observationContext !== undefined).assertTrue();

      // F-002 的真实点选会自然进入 F-040，并在完成后得到 F-041 卡片。
      // 等待这个稳定终态再通过真实空白水域点按收起，避免把后台卡片留给
      // 后续 F-030 的独立横向观察验收。
      const firstCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：加勒比礁鲨',
        8000
      );
      expect(firstCard !== undefined).assertTrue();
      const displaySize = await driver.getDisplaySize();
      await driver.click(
        Math.floor(displaySize.x * 0.83),
        Math.floor(displaySize.y * 0.42)
      );
      const cardDismissed: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡已收起，原处观察继续',
        5000
      );
      expect(cardDismissed !== undefined).assertTrue();

      await driver.pressHome();
      await driver.delayMs(600);
      await ensureEntryAbility(driver, 15000);

      const resumedStatus: Component = await driver.waitForComponent(ON.id('deepsea-g0-native-status'), 5000);
      const probe: Component = await driver.waitForComponent(ON.id('deepsea-g0-native-probe'), 5000);
      await probe.click();
      await driver.delayMs(500);
      expect(await resumedStatus.getText()).assertEqual('原生反向调用已通过');
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_G0_UI_ASSERTIONS_PASSED');
      done();
    });

    it('shows the first-descent prompt and completes it with a real downward drag', 0, async (done: Function) => {
      const driver = Driver.create();
      await ensureEntryAbility(driver, 15000);

      const replay: Component = await driver.waitForComponent(ON.id('deepsea-f010-replay'), 10000);
      await replay.click();
      const prompt: Component = await driver.waitForComponent(ON.text('轻轻向下，潜入光里'), 5000);
      expect(prompt !== undefined).assertTrue();

      const displaySize = await driver.getDisplaySize();
      const horizontalCenter: number = Math.floor(displaySize.x * 0.5);
      await driver.drag(
        horizontalCenter,
        Math.floor(displaySize.y * 0.32),
        horizontalCenter,
        Math.floor(displaySize.y * 0.72),
        900
      );
      const completed: Component = await waitForExactText(
        driver,
        'deepsea-f010-status',
        '首次下潜提示已完成',
        5000
      );
      expect(completed !== undefined).assertTrue();
      // 纵向首潜或其输入收尾不能被错误计作 F-030 的横向停留；真正的生态
      // dwell 由下一用例中的横向拖动触发。
      const ecologyWaiting: Component = await waitForExactText(
        driver,
        'deepsea-f030-status',
        '分层生态等待用户移动视角',
        5000
      );
      expect(ecologyWaiting !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F010_UI_DRAG_COMPLETED');
      done();
    });

    it('offers layered ecology after a real observation move without taking camera or selection control', 0, async (done: Function) => {
      const driver = Driver.create();
      // F-010 的上一用例已经完成一次真实下潜。重播提示只是教学回放，按产品
      // 边界不能伪装为新的生态进入；这里必须在同一次真实访问中继续用户环视。
      const displaySize = await driver.getDisplaySize();
      const ecologyStatusBeforeMove: Component = await waitForExactText(
        driver,
        'deepsea-f030-status',
        '分层生态等待用户移动视角',
        10000
      );
      expect(await ecologyStatusBeforeMove.getText()).assertEqual('分层生态等待用户移动视角');
      const ecologyRendererReady: Component = await waitForExactText(
        driver,
        'deepsea-f030-renderer-status',
        '四层生态渲染器已就绪',
        10000
      );
      expect(ecologyRendererReady !== undefined).assertTrue();
      const cardDismissedBeforeEcology: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡已收起，原处观察继续',
        5000
      );
      expect(cardDismissedBeforeEcology !== undefined).assertTrue();

      await driver.drag(
        Math.floor(displaySize.x * 0.20),
        Math.floor(displaySize.y * 0.64),
        Math.floor(displaySize.x * 0.45),
        Math.floor(displaySize.y * 0.64),
        900
      );
      const offered: Component = await waitForExactText(
        driver,
        'deepsea-f030-status',
        '分层生态观赏保障已触发',
        12000
      );
      const observerControlled: Component = await driver.waitForComponent(ON.id('deepsea-f030-view-status'), 5000);
      expect(offered !== undefined).assertTrue();
      const ecologyStatusAfterMove: Component = await driver.waitForComponent(
        ON.id('deepsea-f030-status'),
        5000
      );
      expect(await ecologyStatusAfterMove.getText()).assertEqual('分层生态观赏保障已触发');
      expect(await observerControlled.getText()).assertEqual('观察视角保持用户控制');

      const hotspot: Component = await driver.waitForComponent(ON.text('触碰鱼群 · 验证点选'), 5000);
      await hotspot.click();
      const observationContext: Component = await driver.waitForComponent(
        ON.text('观察上下文：light-shallows.hero.caribbean-reef-shark'),
        5000
      );
      expect(observationContext !== undefined).assertTrue();
      // 该点选会自然经过 F-040 的短时确认并浮出观察卡。F-030 在结束前由
      // 用户真实收起这张卡，避免把跨 feature 的遮罩和短时状态泄漏给 F-040。
      const cardPresented: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：加勒比礁鲨',
        8000
      );
      expect(cardPresented !== undefined).assertTrue();
      await driver.click(
        Math.floor(displaySize.x * 0.83),
        Math.floor(displaySize.y * 0.42)
      );
      const cardDismissed: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡已收起，原处观察继续',
        5000
      );
      expect(cardDismissed !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F030_UI_ECOLOGY_PRESENTED');
      done();
    });

    it('focuses a direct observation with a real pinch and returns local camera control', 0, async (done: Function) => {
      const driver = Driver.create();
      const hotspot: Component = await driver.waitForComponent(ON.text('触碰鱼群 · 验证点选'), 5000);
      const web: Component = await driver.waitForComponent(ON.id('deepsea-g0-web'), 5000);
      await hotspot.click();
      // “正在扫描”是约四秒的过渡文案。Mate 60 上 ArkWeb 的无障碍树可能在
      // 该窗口结束后才同步文本；不能让测试错过真实用户可操作窗口。短暂等待
      // 原生 bridge 建立聚焦后立刻发出 TestKit 声明的真实双指输入，随后断言
      // 稳定完成态，并由 F-040 运行日志证明它属于本次聚焦而非静态文案。
      await driver.delayMs(400);
      await web.pinchOut(1.08);
      const completed: Component = await waitForExactText(
        driver,
        'deepsea-f040-zoom-status',
        '观察聚焦缩放已响应',
        8000
      );
      expect(completed !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F040_UI_FOCUS_AND_PINCH_COMPLETED');
      done();
    });

    it('shows a lightweight observation card and restores the same sea view on swipe or blank tap', 0, async (done: Function) => {
      const driver = Driver.create();
      // 前一用例的真实 F-040 聚焦自然结束后，F-041 才有资格自动浮出卡片；
      // 不通过 JS 注入或直接改状态伪造这个信息路径。
      const firstCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：加勒比礁鲨',
        8000
      );
      expect(firstCard !== undefined).assertTrue();

      const displaySize = await driver.getDisplaySize();
      const blankWaterX: number = Math.floor(displaySize.x * 0.83);
      const blankWaterY: number = Math.floor(displaySize.y * 0.42);
      // ArkWeb 的卡片文字不是稳定的 UiTest 节点；以卡片已呈现的原生事实
      // 加真实空白水域点按验证收起，内容和入口由 renderer 回执及运行日志验证。
      await driver.click(blankWaterX, blankWaterY);
      const blankDismissed: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡已收起，原处观察继续',
        5000
      );
      expect(blankDismissed !== undefined).assertTrue();

      const hotspot: Component = await driver.waitForComponent(ON.text('触碰鱼群 · 验证点选'), 5000);
      await hotspot.click();
      const secondCard: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：加勒比礁鲨',
        8000
      );
      expect(secondCard !== undefined).assertTrue();
      // 从同一片无控件水域向下拖动：卡片打开时该手势直接收起信息层，
      // 不将其转交为新的镜头移动或对象点选。
      await driver.drag(
        blankWaterX,
        blankWaterY,
        blankWaterX,
        Math.min(Math.floor(displaySize.y - 18), blankWaterY + Math.floor(displaySize.y * 0.20)),
        900
      );
      const swipeDismissed: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡已下滑收起，原处观察继续',
        5000
      );
      expect(swipeDismissed !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F041_UI_CARD_AND_DISMISS_COMPLETED');
      done();
    });

    it('opens traceable science from the real card and returns to the same card in place', 0, async (done: Function) => {
      const driver = Driver.create();
      const hotspot: Component = await driver.waitForComponent(ON.text('触碰鱼群 · 验证点选'), 5000);
      await hotspot.click();
      const cardPresented: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：加勒比礁鲨',
        8000
      );
      expect(cardPresented !== undefined).assertTrue();

      const displaySize = await driver.getDisplaySize();
      // ArkWeb 资料按钮没有稳定的 ArkUI 节点；这里在已确认卡片出现后，以
      // 真机坐标点击其左半按钮，不能通过 JS 注入绕过用户主动入口。
      await driver.click(
        Math.floor(displaySize.x * 0.28),
        Math.floor(displaySize.y * 0.94)
      );
      const sheetPresented: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料：加勒比礁鲨',
        5000
      );
      expect(sheetPresented !== undefined).assertTrue();

      // 动态资料层的链接可从 ArkWeb 无障碍树取得；仍以真实触摸执行，且它
      // 只确认可查看的 URL，不把第三方网站变成运行时依赖。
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
      const returnedToCard: Component = await waitForExactText(
        driver,
        'deepsea-f042-status',
        '科学资料已返回观察卡：加勒比礁鲨',
        5000
      );
      expect(returnedToCard !== undefined).assertTrue();
      const cardStillActive: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡：加勒比礁鲨',
        5000
      );
      expect(cardStillActive !== undefined).assertTrue();

      // 清理卡片，保持随后 F-012 的真实局部环视用例独立。
      await driver.click(
        Math.floor(displaySize.x * 0.83),
        Math.floor(displaySize.y * 0.42)
      );
      const cardDismissed: Component = await waitForExactText(
        driver,
        'deepsea-f041-status',
        '观察卡已收起，原处观察继续',
        5000
      );
      expect(cardDismissed !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F042_UI_SHEET_AND_RETURN_COMPLETED');
      done();
    });

    // F-030 必须先用一段未被其他横向环视消费过的生态访问验证观赏保障；
    // 随后的 F-012 用例仍覆盖边界，但不能抢先触发一次 dwell/presentation。
    it('keeps local observation inside a bounded one-hand orbit', 0, async (done: Function) => {
      const driver = Driver.create();
      await ensureEntryAbility(driver, 15000);

      // The test remains valid on a fresh device profile instead of assuming F-010 state.
      const replay: Component = await driver.waitForComponent(ON.id('deepsea-f010-replay'), 10000);
      await replay.click();
      await driver.waitForComponent(ON.text('轻轻向下，潜入光里'), 5000);
      const displaySize = await driver.getDisplaySize();
      const horizontalCenter: number = Math.floor(displaySize.x * 0.5);
      await driver.drag(
        horizontalCenter,
        Math.floor(displaySize.y * 0.32),
        horizontalCenter,
        Math.floor(displaySize.y * 0.72),
        900
      );
      await driver.waitForComponent(ON.text('首次下潜提示已完成'), 5000);

      const navigationReady: Component = await driver.waitForComponent(ON.id('deepsea-f012-status'), 10000);
      expect(await navigationReady.getText()).assertEqual('局部环视已就绪');
      await driver.drag(
        Math.floor(displaySize.x * 0.82),
        Math.floor(displaySize.y * 0.48),
        Math.floor(displaySize.x * 0.16),
        Math.floor(displaySize.y * 0.48),
        900
      );
      const boundary: Component = await driver.waitForComponent(ON.text('局部观察边界已柔和限制'), 5000);
      expect(boundary !== undefined).assertTrue();
      hilog.info(0x0000, 'DeepSeaTest', '%{public}s', 'DEEPSEA_F012_UI_BOUNDARY_DRAG_COMPLETED');
      done();
    });
  });
  // F-050 需在既有高频 ArkWeb 用例之后执行。runner 在所有用例完成后才抓取
  // Hilog；若置于最前，真实平台探针会被大量渲染日志挤出环形缓冲区。
  f050PlatformCapabilityTest();
  f050NativeBridgeTest();
  f050OfflineContextualQaTest();
  f011GuidedFirstDescentTest();
  f013OperationGuideReplayTest();
  f020DepthNavigationRevisitTest();
  f021DepthSliceTest();
  f060VoyageTrailTest();
  f061KeptMomentTest();
  f031LightShallowsArrivalTest();
  f032TwilightDriftTest();
  f033MidnightFlowTest();
  f034AbyssalStillnessTest();
}
