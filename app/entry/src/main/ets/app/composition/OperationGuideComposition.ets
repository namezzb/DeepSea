import { webview } from '@kit.ArkWeb';
import { OPERATION_GUIDE } from '../../features/journey/application/contracts/OperationGuide';
import {
  OperationGuideRun,
  OperationGuideRunState,
  OperationGuideSceneId,
  OperationGuideStep,
  OperationGuideStepId
} from '../../features/journey/domain/OperationGuide';
import {
  DismissOperationGuide,
  NextOperationGuideStep,
  RecordOperationGuideAction,
  StartOperationGuide
} from '../../features/journey/application/usecases/OperationGuideUseCases';
import { ArkWebOperationGuide } from '../../features/journey/infrastructure/rendering/arkweb/ArkWebOperationGuide';

export interface OperationGuideProgress {
  sceneId: OperationGuideSceneId;
  state: OperationGuideRunState;
  completedStepCount: number;
  completedStepId: OperationGuideStepId | null;
  nextStep: OperationGuideStep | null;
}

/** 组合根保存单次当前域提示；它不写入 FirstDescent 或任何生态带／航迹状态。 */
export class OperationGuideSession {
  private readonly presentation: ArkWebOperationGuide;
  private readonly start: StartOperationGuide = new StartOperationGuide();
  private readonly recordActionUseCase: RecordOperationGuideAction = new RecordOperationGuideAction();
  private readonly dismiss: DismissOperationGuide = new DismissOperationGuide();
  private readonly nextStepUseCase: NextOperationGuideStep = new NextOperationGuideStep();
  private run: OperationGuideRun | null = null;
  private sequence: number = 0;

  constructor(controller: webview.WebviewController) {
    this.presentation = new ArkWebOperationGuide(controller);
  }

  async begin(sceneId: OperationGuideSceneId): Promise<OperationGuideProgress> {
    this.sequence += 1;
    this.run = this.start.execute(OPERATION_GUIDE, `operation-guide.${Date.now()}.${this.sequence}`, sceneId);
    const step: OperationGuideStep | null = this.nextStepUseCase.execute(OPERATION_GUIDE, this.run);
    if (step === null) throw new Error('操作提示缺少第一步。');
    await this.presentation.show(this.run, step.id);
    return this.progress(this.run, null);
  }

  async recordAction(
    runId: string,
    sceneId: OperationGuideSceneId,
    stepId: OperationGuideStepId
  ): Promise<OperationGuideProgress | null> {
    if (this.run === null || this.run.id !== runId) return null;
    this.run = this.recordActionUseCase.execute(OPERATION_GUIDE, this.run, sceneId, stepId);
    if (this.run.state === 'completed') {
      await this.presentation.hide(this.run);
      return this.progress(this.run, stepId);
    }
    const nextStep: OperationGuideStep | null = this.nextStepUseCase.execute(OPERATION_GUIDE, this.run);
    if (nextStep === null) throw new Error('未完成的操作提示缺少下一步。');
    await this.presentation.show(this.run, nextStep.id);
    return this.progress(this.run, stepId);
  }

  async dismissGuide(runId: string, sceneId: OperationGuideSceneId): Promise<OperationGuideProgress | null> {
    if (this.run === null || this.run.id !== runId) return null;
    this.run = this.dismiss.execute(OPERATION_GUIDE, this.run, sceneId);
    await this.presentation.hide(this.run);
    return this.progress(this.run, null);
  }

  private progress(run: OperationGuideRun, completedStepId: OperationGuideStepId | null): OperationGuideProgress {
    return {
      sceneId: run.sceneId,
      state: run.state,
      completedStepCount: run.completedStepIds.length,
      completedStepId,
      nextStep: this.nextStepUseCase.execute(OPERATION_GUIDE, run)
    };
  }
}
