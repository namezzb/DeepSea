import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { FirstDescentGuideProgress } from '../../../application/ports/FirstDescentGuide';

const PREFERENCES_FILE_NAME: string = 'deepsea_journey';
const FIRST_DESCENT_COMPLETED_KEY: string = 'first_descent_completed_v1';

/**
 * ArkData adapter：把“是否已完成首次下潜”保存到应用私有偏好文件。
 *
 * 这份状态属于产品进度，不依赖 ArkWeb 的页面生命周期、离线拦截 URL 或渲染进程；
 * `flush` 成功才允许用例层收起提示，保证强制停止后仍能恢复正确旅程。
 */
export class ArkPreferencesFirstDescentProgress implements FirstDescentGuideProgress {
  private readonly context: common.Context;
  private storePromise: Promise<preferences.Preferences> | null = null;

  constructor(context: common.Context) {
    this.context = context;
  }

  async hasCompleted(): Promise<boolean> {
    try {
      const store: preferences.Preferences = await this.getStore();
      return (await store.get(FIRST_DESCENT_COMPLETED_KEY, false)) === true;
    } catch (error) {
      throw new Error(`读取首次下潜进度失败：${this.describeError(error)}`);
    }
  }

  async markCompleted(): Promise<void> {
    try {
      const store: preferences.Preferences = await this.getStore();
      await store.put(FIRST_DESCENT_COMPLETED_KEY, true);
      await store.flush();
    } catch (error) {
      throw new Error(`写入首次下潜进度失败：${this.describeError(error)}`);
    }
  }

  private getStore(): Promise<preferences.Preferences> {
    if (this.storePromise === null) {
      try {
        this.storePromise = preferences.getPreferences(this.context, PREFERENCES_FILE_NAME);
      } catch (error) {
        throw new Error(`打开首次下潜偏好文件失败：${this.describeError(error)}`);
      }
    }
    return this.storePromise;
  }

  private describeError(error: Object): string {
    return error instanceof Error ? error.message : JSON.stringify(error);
  }
}
