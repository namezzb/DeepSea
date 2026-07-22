import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { EcologyVisit } from '../../../domain/LayeredEcology';
import { EcologyVisitLedger, validateRecordedEcologyVisit } from '../../../application/ports/EcologyVisitLedger';

const PREFERENCES_FILE_NAME: string = 'deepsea_ecology';
const VISIT_KEY_PREFIX: string = 'visit_ordinal_v1.';

/** 离线私有持久化：强制停止后仍保留“这是第几次进入此观察域”。 */
export class ArkPreferencesEcologyVisitLedger implements EcologyVisitLedger {
  private readonly context: common.Context;
  private storePromise: Promise<preferences.Preferences> | null = null;

  constructor(context: common.Context) {
    this.context = context;
  }

  async nextVisit(sceneId: string): Promise<EcologyVisit> {
    try {
      const store: preferences.Preferences = await this.getStore();
      const value = await store.get(`${VISIT_KEY_PREFIX}${sceneId}`, 0);
      const previousOrdinal: number = typeof value === 'number' && Number.isInteger(value) && value >= 0 ? value : 0;
      const ordinal: number = previousOrdinal + 1;
      await store.put(`${VISIT_KEY_PREFIX}${sceneId}`, ordinal);
      await store.flush();
      return validateRecordedEcologyVisit({
        id: `${sceneId}.visit.${ordinal}`,
        sceneId,
        ordinal
      }, sceneId);
    } catch (error) {
      throw new Error(`写入生态重访序号失败：${this.describeError(error)}`);
    }
  }

  private getStore(): Promise<preferences.Preferences> {
    if (this.storePromise === null) {
      try {
        this.storePromise = preferences.getPreferences(this.context, PREFERENCES_FILE_NAME);
      } catch (error) {
        throw new Error(`打开生态重访偏好文件失败：${this.describeError(error)}`);
      }
    }
    return this.storePromise;
  }

  private describeError(error: Object): string {
    return error instanceof Error ? error.message : JSON.stringify(error);
  }
}
