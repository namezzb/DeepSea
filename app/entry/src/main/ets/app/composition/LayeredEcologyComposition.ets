import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { LIGHT_SHALLOWS_LAYERED_ECOLOGY } from '../../features/ecology/application/contracts/LightShallowsLayeredEcology';
import { EcologyVisitLedger } from '../../features/ecology/application/ports/EcologyVisitLedger';
import {
  decodeLayeredEcologyRuntimeEvent,
  LayeredEcologyRuntimeEvent
} from '../../features/ecology/application/ports/LayeredEcologyRenderer';
import { ApplyEcologySignal, ConfigureLayeredEcology } from '../../features/ecology/application/usecases/LayeredEcologyUseCases';
import { EcologyDirective, EcologySignalType, EcologyVisit, LAYERED_ECOLOGY_VERSION } from '../../features/ecology/domain/LayeredEcology';
import { ArkPreferencesEcologyVisitLedger } from '../../features/ecology/infrastructure/persistence/arkdata/ArkPreferencesEcologyVisitLedger';
import { ArkWebLayeredEcologyRenderer } from '../../features/ecology/infrastructure/rendering/arkweb/ArkWebLayeredEcologyRenderer';

/** 组合根：生态业务在这里装配 ArkWeb 与 ArkData adapter，而不是泄漏到页面。 */
export class LightShallowsLayeredEcologySession {
  private readonly configureEcology: ConfigureLayeredEcology;
  private readonly applyEcologySignal: ApplyEcologySignal;
  private readonly visitLedger: EcologyVisitLedger;
  private configured: boolean = false;
  private currentVisit: EcologyVisit | null = null;
  private cueOrdinal: number = 0;
  private dwellAlreadyOffered: boolean = false;

  constructor(controller: webview.WebviewController, context: common.Context) {
    const renderer: ArkWebLayeredEcologyRenderer = new ArkWebLayeredEcologyRenderer(controller);
    this.configureEcology = new ConfigureLayeredEcology(renderer);
    this.applyEcologySignal = new ApplyEcologySignal(renderer);
    this.visitLedger = new ArkPreferencesEcologyVisitLedger(context);
  }

  async configure(): Promise<void> {
    await this.configureEcology.execute(LIGHT_SHALLOWS_LAYERED_ECOLOGY);
    this.configured = true;
  }

  /** 每次应用真实进入观察域时申请新序号；第二次起才可以使用 revisit cue。 */
  async enter(): Promise<EcologyDirective[]> {
    this.requireConfigured();
    this.currentVisit = await this.visitLedger.nextVisit(LIGHT_SHALLOWS_LAYERED_ECOLOGY.sceneId);
    this.dwellAlreadyOffered = false;
    return this.apply(this.currentVisit.ordinal > 1 ? 'revisit' : 'entry', '');
  }

  /** 每次进入只提供一次观赏高光，避免调度不断追着用户刷存在感。 */
  async dwell(): Promise<EcologyDirective[]> {
    this.requireCurrentVisit();
    if (this.dwellAlreadyOffered) return [];
    this.dwellAlreadyOffered = true;
    return this.apply('dwell', '');
  }

  /**
   * F-005 的 object-hit 是用户注意力输入，不冒充 F-040 的镜头聚焦。
   * 此处最多让受控群游作有限避让，绝不调用 focusObject 或打开信息层。
   */
  async attend(attentionObjectId: string): Promise<EcologyDirective[]> {
    this.requireCurrentVisit();
    return this.apply('attention', attentionObjectId);
  }

  getVisit(): EcologyVisit | null {
    return this.currentVisit;
  }

  receiveRuntimeEvent(payload: string): LayeredEcologyRuntimeEvent | null {
    const event: LayeredEcologyRuntimeEvent | null = decodeLayeredEcologyRuntimeEvent(payload);
    if (event === null) return null;
    if (event.sceneId !== LIGHT_SHALLOWS_LAYERED_ECOLOGY.sceneId || event.programId !== LIGHT_SHALLOWS_LAYERED_ECOLOGY.id) {
      throw new Error('生态渲染器主动事件不属于当前浅海策展程序。');
    }
    if (event.type !== 'layered-ecology-renderer-ready') {
      const visit: EcologyVisit | null = this.currentVisit;
      if (visit === null || event.visitId !== visit.id || event.visitOrdinal !== visit.ordinal) {
        throw new Error('生态渲染器主动事件不属于当前观察进入。');
      }
    }
    return event;
  }

  private requireConfigured(): void {
    if (!this.configured) throw new Error('分层生态程序尚未装配。');
  }

  private requireCurrentVisit(): void {
    this.requireConfigured();
    if (this.currentVisit === null) throw new Error('分层生态尚未进入当前观察域。');
  }

  private async apply(type: EcologySignalType, attentionObjectId: string): Promise<EcologyDirective[]> {
    this.requireCurrentVisit();
    this.cueOrdinal += 1;
    return this.applyEcologySignal.execute(LIGHT_SHALLOWS_LAYERED_ECOLOGY, {
      version: LAYERED_ECOLOGY_VERSION,
      sceneId: LIGHT_SHALLOWS_LAYERED_ECOLOGY.sceneId,
      programId: LIGHT_SHALLOWS_LAYERED_ECOLOGY.id,
      visit: this.currentVisit as EcologyVisit,
      type,
      cueOrdinal: this.cueOrdinal,
      attentionObjectId
    });
  }
}
