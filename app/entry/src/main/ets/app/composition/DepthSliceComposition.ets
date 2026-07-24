import { webview } from '@kit.ArkWeb';
import {
  DepthSlicePresentation,
  DepthSliceVisualReturnEvidence
} from '../../features/exploration/application/ports/DepthSliceRenderer';
import {
  BrowseDepthSlice,
  CreateDepthSlice,
  DismissDepthSlice,
  OpenDepthSlice
} from '../../features/exploration/application/usecases/DepthSliceUseCases';
import { DepthSliceState } from '../../features/exploration/domain/DepthSlice';
import { MainEcologyBandId } from '../../features/exploration/domain/DepthNavigation';
import { ArkWebDepthSliceRenderer } from '../../features/exploration/infrastructure/rendering/arkweb/ArkWebDepthSliceRenderer';

export interface DepthSliceProgress {
  originBandId: MainEcologyBandId;
  originDepthMeters: number;
  focusDepthMeters: number;
  open: boolean;
  returnEvidence: DepthSliceVisualReturnEvidence | null;
}

/** F-021 以一次打开为边界保存原观察域；不重载场景、不记录航迹、不持久化。 */
export class DepthSliceSession {
  private readonly presentation: DepthSlicePresentation;
  private readonly create: CreateDepthSlice = new CreateDepthSlice();
  private readonly openUseCase: OpenDepthSlice = new OpenDepthSlice();
  private readonly browseUseCase: BrowseDepthSlice = new BrowseDepthSlice();
  private readonly dismissUseCase: DismissDepthSlice = new DismissDepthSlice();
  private state: DepthSliceState;

  constructor(controller: webview.WebviewController, initialBandId: MainEcologyBandId) {
    this.presentation = new ArkWebDepthSliceRenderer(controller);
    this.state = this.create.execute(initialBandId);
  }

  async open(currentBandId: MainEcologyBandId): Promise<DepthSliceProgress> {
    const next: DepthSliceState = this.openUseCase.execute(this.state, currentBandId);
    await this.presentation.open(next);
    this.state = next;
    return this.progress(null);
  }

  async browse(currentBandId: MainEcologyBandId, focusDepthMeters: number): Promise<DepthSliceProgress> {
    const next: DepthSliceState = this.browseUseCase.execute(this.state, currentBandId, focusDepthMeters);
    await this.presentation.synchronize(next);
    this.state = next;
    return this.progress(null);
  }

  async dismiss(evidence: DepthSliceVisualReturnEvidence): Promise<DepthSliceProgress> {
    if (evidence.originBandId !== this.state.originBandId || evidence.originViewRevision !== evidence.currentViewRevision ||
        evidence.originYawDegrees !== evidence.currentYawDegrees || evidence.originDistance !== evidence.currentDistance) {
      throw new Error('深度切片不能在观察姿态变化后伪称已回到原处。');
    }
    const next: DepthSliceState = this.dismissUseCase.execute(this.state);
    const receipt: DepthSliceVisualReturnEvidence = await this.presentation.dismiss(next, evidence);
    if (receipt.originBandId !== evidence.originBandId || receipt.originViewRevision !== evidence.originViewRevision ||
        receipt.currentViewRevision !== evidence.currentViewRevision || receipt.originYawDegrees !== evidence.originYawDegrees ||
        receipt.currentYawDegrees !== evidence.currentYawDegrees || receipt.originDistance !== evidence.originDistance ||
        receipt.currentDistance !== evidence.currentDistance) {
      throw new Error('深度切片返回回执与浏览器原处快照不一致。');
    }
    this.state = next;
    return this.progress(receipt);
  }

  private progress(returnEvidence: DepthSliceVisualReturnEvidence | null): DepthSliceProgress {
    return {
      originBandId: this.state.originBandId,
      originDepthMeters: this.state.originDepthMeters,
      focusDepthMeters: this.state.focusDepthMeters,
      open: this.state.open,
      returnEvidence
    };
  }
}
