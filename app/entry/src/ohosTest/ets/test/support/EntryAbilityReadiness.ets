import { UIAbility, Want } from '@kit.AbilityKit';
import { abilityDelegatorRegistry, Driver } from '@kit.TestKit';

const ENTRY_MODULE_NAME: string = 'entry';
const ENTRY_ABILITY_NAME: string = 'EntryAbility';
const START_RETRY_INTERVAL_MS: number = 1000;

/**
 * ArkXTest 的 startAbility Promise 只表示启动请求已提交；在实体机刚安装大 HAP
 * 或 HDC 服务重连后，当前顶层 Ability 可能稍后才可取得。所有 UI 用例从这里等待
 * 真正的 EntryAbility，不能用固定延时假定页面已经可操作。
 */
export async function ensureEntryAbility(driver: Driver, timeoutMs: number): Promise<UIAbility> {
  const delegator: abilityDelegatorRegistry.AbilityDelegator = abilityDelegatorRegistry.getAbilityDelegator();
  const want: Want = {
    bundleName: abilityDelegatorRegistry.getArguments().bundleName,
    moduleName: ENTRY_MODULE_NAME,
    abilityName: ENTRY_ABILITY_NAME
  };
  const deadline: number = Date.now() + timeoutMs;
  let nextStartAttemptAt: number = 0;
  let lastTopAbilityName: string = '';
  let lastPlatformError: string = '';

  while (Date.now() < deadline) {
    try {
      const ability: UIAbility = await delegator.getCurrentTopAbility();
      lastTopAbilityName = ability.context.abilityInfo.name;
      if (ability.context.abilityInfo.name === ENTRY_ABILITY_NAME) {
        return ability;
      }
    } catch (error) {
      // 16000100 表示场景仍在切换；下方会在有限窗口内重新提交启动请求。
      lastPlatformError = String(error);
    }

    const now: number = Date.now();
    if (now >= nextStartAttemptAt) {
      try {
        await delegator.startAbility(want);
      } catch (error) {
        // 顶层切换中的 16000053 等短暂错误与当前顶层查询一样，交由下一轮重试。
        lastPlatformError = String(error);
      }
      nextStartAttemptAt = now + START_RETRY_INTERVAL_MS;
    }
    await driver.delayMs(200);
  }

  throw new Error(
    `EntryAbility 在 ${timeoutMs} ms 内未成为当前顶层 Ability。` +
    ` want=${want.bundleName}/${want.moduleName}/${want.abilityName}` +
    ` top=${lastTopAbilityName || 'none'} error=${lastPlatformError || 'none'}`
  );
}
