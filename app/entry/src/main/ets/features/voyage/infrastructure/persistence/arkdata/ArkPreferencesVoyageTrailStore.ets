import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { VoyageTrailState, createVoyageTrailState } from '../../../domain/VoyageTrail';
import { VoyageTrailStore, validateLoadedVoyageTrail } from '../../../application/ports/VoyageTrailStore';

const PREFERENCES_FILE_NAME: string = 'deepsea_voyage';
const VOYAGE_TRAIL_KEY: string = 'automatic_trail_v1';

/**
 * F-060 的离线私有存档。Preferences 只保存已验证的航迹 JSON；它不保存账号、
 * 云同步标记、完成率或媒体文件。
 */
export class ArkPreferencesVoyageTrailStore implements VoyageTrailStore {
  private readonly context: common.Context;
  private storePromise: Promise<preferences.Preferences> | null = null;

  constructor(context: common.Context) {
    this.context = context;
  }

  async load(): Promise<VoyageTrailState> {
    try {
      const store: preferences.Preferences = await this.getStore();
      const raw: Object = await store.get(VOYAGE_TRAIL_KEY, '') as Object;
      if (typeof raw !== 'string' || raw.length === 0) return createVoyageTrailState();
      let decoded: Object = JSON.parse(raw) as Object;
      if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
      return validateLoadedVoyageTrail(decoded as VoyageTrailState);
    } catch (error) {
      throw new Error(`读取本地深境航迹偏好失败：${this.describeError(error)}`);
    }
  }

  async save(state: VoyageTrailState): Promise<void> {
    try {
      const validated: VoyageTrailState = validateLoadedVoyageTrail(state);
      const store: preferences.Preferences = await this.getStore();
      await store.put(VOYAGE_TRAIL_KEY, JSON.stringify(validated));
      await store.flush();
    } catch (error) {
      throw new Error(`写入本地深境航迹偏好失败：${this.describeError(error)}`);
    }
  }

  private getStore(): Promise<preferences.Preferences> {
    if (this.storePromise === null) {
      try {
        this.storePromise = preferences.getPreferences(this.context, PREFERENCES_FILE_NAME);
      } catch (error) {
        throw new Error(`打开本地深境航迹偏好文件失败：${this.describeError(error)}`);
      }
    }
    return this.storePromise;
  }

  private describeError(error: Object): string {
    return error instanceof Error ? error.message : JSON.stringify(error);
  }
}
