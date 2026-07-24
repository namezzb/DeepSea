import { webview } from '@kit.ArkWeb';
import {
  AutomaticVoyageTrailInput,
  createVoyageTrailState,
  KeptMomentVoyageTrailInput,
  VoyageTrailNode,
  VoyageTrailState
} from '../../features/voyage/domain/VoyageTrail';
import { VoyageTrailSnapshot } from '../../features/voyage/application/contracts/VoyageTrail';
import {
  LoadVoyageTrail,
  PresentVoyageTrail,
  RecordAutomaticVoyageTrailNode,
  RecordKeptMomentVoyageTrailNode
} from '../../features/voyage/application/usecases/VoyageTrailUseCases';
import { ArkPreferencesVoyageTrailStore } from '../../features/voyage/infrastructure/persistence/arkdata/ArkPreferencesVoyageTrailStore';
import { ArkWebVoyageTrailRenderer } from '../../features/voyage/infrastructure/rendering/arkweb/ArkWebVoyageTrailRenderer';
import { common } from '@kit.AbilityKit';

export interface VoyageTrailProgress {
  snapshot: VoyageTrailSnapshot;
  nodeCount: number;
  addedNode: VoyageTrailNode | null;
}

/** F-060 组合根：组装本地航迹存档与深度仪投影，不把航迹规则塞进页面或 Web。 */
export class VoyageTrailSession {
  private readonly load: LoadVoyageTrail;
  private readonly record: RecordAutomaticVoyageTrailNode;
  private readonly recordKeptMomentUseCase: RecordKeptMomentVoyageTrailNode;
  private readonly present: PresentVoyageTrail;
  private state: VoyageTrailState = createVoyageTrailState();
  private initialized: boolean = false;

  constructor(controller: webview.WebviewController, context: common.Context) {
    const store: ArkPreferencesVoyageTrailStore = new ArkPreferencesVoyageTrailStore(context);
    this.load = new LoadVoyageTrail(store);
    this.record = new RecordAutomaticVoyageTrailNode(store);
    this.recordKeptMomentUseCase = new RecordKeptMomentVoyageTrailNode(store);
    this.present = new PresentVoyageTrail(new ArkWebVoyageTrailRenderer(controller));
  }

  async initialize(): Promise<VoyageTrailProgress> {
    if (!this.initialized) {
      this.state = await this.load.execute();
      this.initialized = true;
    }
    const snapshot: VoyageTrailSnapshot = await this.present.execute(this.state);
    return { snapshot, nodeCount: snapshot.nodes.length, addedNode: null };
  }

  async recordAutomatic(input: AutomaticVoyageTrailInput): Promise<VoyageTrailProgress> {
    if (!this.initialized) await this.initialize();
    const result = await this.record.execute(this.state, input);
    this.state = result.state;
    await this.present.execute(this.state);
    return {
      snapshot: result.snapshot,
      nodeCount: result.snapshot.nodes.length,
      addedNode: result.addedNode
    };
  }

  async recordKeptMoment(input: KeptMomentVoyageTrailInput): Promise<VoyageTrailProgress> {
    if (!this.initialized) await this.initialize();
    const result = await this.recordKeptMomentUseCase.execute(this.state, input);
    this.state = result.state;
    await this.present.execute(this.state);
    return {
      snapshot: result.snapshot,
      nodeCount: result.snapshot.nodes.length,
      addedNode: result.addedNode
    };
  }
}
