/**
 * F-013 的操作提示重播是当前观察域内的一次短暂提示，不是重开首潜。
 * 领域规则只保存提示步骤和稳定场景 ID；不认识 ArkUI、ArkWeb、相机、航迹存储
 * 或任何渲染器对象，因此不可能通过这条路径重置深度或已访问内容。
 */
export const OPERATION_GUIDE_VERSION: number = 1;

export type OperationGuideSceneId =
  'light-shallows' | 'twilight-drift' | 'midnight-flow' | 'abyssal-stillness';

export type OperationGuideStepId = 'orbit' | 'descend' | 'focus';

export type OperationGuideRunState = 'visible' | 'completed' | 'dismissed';

export interface OperationGuideStep {
  id: OperationGuideStepId;
  instruction: string;
}

export interface OperationGuideProgram {
  version: number;
  id: string;
  steps: OperationGuideStep[];
}

export interface OperationGuideRun {
  id: string;
  sceneId: OperationGuideSceneId;
  completedStepIds: OperationGuideStepId[];
  state: OperationGuideRunState;
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;

export function isOperationGuideSceneId(value: string): boolean {
  return value === 'light-shallows' || value === 'twilight-drift' || value === 'midnight-flow' ||
    value === 'abyssal-stillness';
}

export function validateOperationGuideProgram(program: OperationGuideProgram): void {
  const expectedSteps: OperationGuideStepId[] = ['orbit', 'descend', 'focus'];
  if (program.version !== OPERATION_GUIDE_VERSION || !STABLE_ID.test(program.id) ||
      program.steps.length !== expectedSteps.length) {
    throw new Error('操作提示程序版本、ID 或步骤数无效。');
  }
  for (let index = 0; index < expectedSteps.length; index += 1) {
    const step: OperationGuideStep = program.steps[index];
    if (step.id !== expectedSteps[index] || typeof step.instruction !== 'string' ||
        step.instruction.trim().length === 0 || step.instruction.length > 80) {
      throw new Error('操作提示必须依次覆盖环视、下潜和聚焦，并保持克制文案。');
    }
  }
}

export function startOperationGuide(
  program: OperationGuideProgram,
  runId: string,
  sceneId: OperationGuideSceneId
): OperationGuideRun {
  validateOperationGuideProgram(program);
  if (!STABLE_ID.test(runId)) throw new Error('操作提示运行缺少稳定 ID。');
  return {
    id: runId,
    sceneId,
    completedStepIds: [],
    state: 'visible'
  };
}

export function recordOperationGuideAction(
  program: OperationGuideProgram,
  run: OperationGuideRun,
  sceneId: OperationGuideSceneId,
  stepId: OperationGuideStepId
): OperationGuideRun {
  validateOperationGuideProgram(program);
  if (run.state !== 'visible' || run.sceneId !== sceneId) {
    throw new Error('操作提示只能在启动它的当前观察域内推进。');
  }
  const ordinal: number = run.completedStepIds.length;
  if (ordinal >= program.steps.length || program.steps[ordinal].id !== stepId) {
    throw new Error('操作提示必须由当前一步真实手势依次完成。');
  }
  const completedStepIds: OperationGuideStepId[] = [...run.completedStepIds, stepId];
  return {
    id: run.id,
    sceneId: run.sceneId,
    completedStepIds,
    state: completedStepIds.length === program.steps.length ? 'completed' : 'visible'
  };
}

export function dismissOperationGuide(
  program: OperationGuideProgram,
  run: OperationGuideRun,
  sceneId: OperationGuideSceneId
): OperationGuideRun {
  validateOperationGuideProgram(program);
  if (run.state !== 'visible' || run.sceneId !== sceneId) {
    throw new Error('操作提示只能在启动它的当前观察域内关闭。');
  }
  return {
    id: run.id,
    sceneId: run.sceneId,
    completedStepIds: [...run.completedStepIds],
    state: 'dismissed'
  };
}

export function nextOperationGuideStep(
  program: OperationGuideProgram,
  run: OperationGuideRun
): OperationGuideStep | null {
  validateOperationGuideProgram(program);
  if (run.state !== 'visible') return null;
  return program.steps[run.completedStepIds.length] ?? null;
}
