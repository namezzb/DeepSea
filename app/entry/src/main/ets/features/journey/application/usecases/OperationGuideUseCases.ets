import {
  dismissOperationGuide,
  nextOperationGuideStep,
  OperationGuideProgram,
  OperationGuideRun,
  OperationGuideSceneId,
  OperationGuideStep,
  OperationGuideStepId,
  recordOperationGuideAction,
  startOperationGuide
} from '../../domain/OperationGuide';

/** 用例只编排当前域内的提示状态；没有任何航迹、深度或渲染器写入端口。 */
export class StartOperationGuide {
  execute(program: OperationGuideProgram, runId: string, sceneId: OperationGuideSceneId): OperationGuideRun {
    return startOperationGuide(program, runId, sceneId);
  }
}

export class RecordOperationGuideAction {
  execute(
    program: OperationGuideProgram,
    run: OperationGuideRun,
    sceneId: OperationGuideSceneId,
    stepId: OperationGuideStepId
  ): OperationGuideRun {
    return recordOperationGuideAction(program, run, sceneId, stepId);
  }
}

export class DismissOperationGuide {
  execute(program: OperationGuideProgram, run: OperationGuideRun, sceneId: OperationGuideSceneId): OperationGuideRun {
    return dismissOperationGuide(program, run, sceneId);
  }
}

export class NextOperationGuideStep {
  execute(program: OperationGuideProgram, run: OperationGuideRun): OperationGuideStep | null {
    return nextOperationGuideStep(program, run);
  }
}
