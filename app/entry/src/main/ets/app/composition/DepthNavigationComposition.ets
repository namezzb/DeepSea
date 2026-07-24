import { webview } from '@kit.ArkWeb';
import {
  DepthNavigationState,
  DepthRevisitPlan,
  MainEcologyBandId
} from '../../features/exploration/domain/DepthNavigation';
import {
  CreateDepthNavigation,
  DismissDepthNavigation,
  OpenDepthNavigation,
  RecordSettledDepthBand,
  RequestDepthRevisit,
  SettleDepthRevisit
} from '../../features/exploration/application/usecases/DepthNavigationUseCases';
import { ArkWebDepthNavigationRenderer } from '../../features/exploration/infrastructure/rendering/arkweb/ArkWebDepthNavigationRenderer';

export interface DepthNavigationProgress {
  currentBandId: MainEcologyBandId;
  visitedBandIds: MainEcologyBandId[];
  panelOpen: boolean;
}

/** F-020 的组合根只保存会话态；F-060/F-062 才能为航迹或续潜接入持久化端口。 */
export class DepthNavigationSession {
  private readonly presentation: ArkWebDepthNavigationRenderer;
  private readonly create: CreateDepthNavigation = new CreateDepthNavigation();
  private readonly recordSettled: RecordSettledDepthBand = new RecordSettledDepthBand();
  private readonly open: OpenDepthNavigation = new OpenDepthNavigation();
  private readonly dismiss: DismissDepthNavigation = new DismissDepthNavigation();
  private readonly requestRevisitUseCase: RequestDepthRevisit = new RequestDepthRevisit();
  private readonly settle: SettleDepthRevisit = new SettleDepthRevisit();
  private state: DepthNavigationState;

  constructor(controller: webview.WebviewController, initialBandId: MainEcologyBandId) {
    this.presentation = new ArkWebDepthNavigationRenderer(controller);
    this.state = this.create.execute(initialBandId);
  }

  async recordSettledBand(bandId: MainEcologyBandId): Promise<DepthNavigationProgress> {
    this.state = this.recordSettled.execute(this.state, bandId);
    await this.presentation.synchronize(this.state);
    return this.progress();
  }

  async openPanel(currentBandId: MainEcologyBandId): Promise<DepthNavigationProgress> {
    this.state = this.open.execute(this.state, currentBandId);
    await this.presentation.synchronize(this.state);
    return this.progress();
  }

  async dismissPanel(): Promise<DepthNavigationProgress> {
    this.state = this.dismiss.execute(this.state);
    await this.presentation.synchronize(this.state);
    return this.progress();
  }

  async beginRevisit(
    sourceBandId: MainEcologyBandId,
    targetBandId: MainEcologyBandId
  ): Promise<DepthRevisitPlan> {
    const decision = this.requestRevisitUseCase.execute(this.state, sourceBandId, targetBandId);
    this.state = decision.state;
    await this.presentation.beginRevisit(decision.plan);
    return decision.plan;
  }

  async settleRevisit(plan: DepthRevisitPlan): Promise<DepthNavigationProgress> {
    this.state = this.settle.execute(this.state, plan);
    await this.presentation.settleRevisit(plan, this.state);
    return this.progress();
  }

  async cancelRevisit(plan: DepthRevisitPlan): Promise<DepthNavigationProgress> {
    this.state = this.dismiss.execute(this.state);
    await this.presentation.cancelRevisit(plan, this.state);
    return this.progress();
  }

  private progress(): DepthNavigationProgress {
    return {
      currentBandId: this.state.currentBandId,
      visitedBandIds: [...this.state.visitedBandIds],
      panelOpen: this.state.panelOpen
    };
  }
}
