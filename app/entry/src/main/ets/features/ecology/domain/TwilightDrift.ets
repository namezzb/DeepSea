/**
 * F-032 的业务规则：用户主动继续下潜后，浅海的余光与密集群游退去，半透明
 * 生命流进入视野。领域层不认识相机、手势、ArkWeb 或具体三维模型，因此不能
 * 用这条生态转折接管用户镜头。
 */
export const TWILIGHT_DRIFT_VERSION: number = 1;

export type TwilightDriftPhase = 'ready' | 'transitioning' | 'settled';

export interface TwilightDriftProgram {
  version: number;
  id: string;
  sceneId: string;
  transitionDurationMs: number;
  minimumSettledVisibleSpecies: number;
  minimumSettledVisibleIndividuals: number;
  minimumSettledLifeStreamSubjects: number;
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;

function hasStableId(value: string): boolean {
  return typeof value === 'string' && STABLE_ID.test(value);
}

export function validateTwilightDriftProgram(program: TwilightDriftProgram): void {
  if (program.version !== TWILIGHT_DRIFT_VERSION || !hasStableId(program.id) ||
      program.sceneId !== 'twilight-drift') {
    throw new Error('暮光漂流程序缺少受支持版本、稳定身份或正确观察域。');
  }
  if (!Number.isInteger(program.transitionDurationMs) || program.transitionDurationMs < 2600 ||
      program.transitionDurationMs > 8000) {
    throw new Error('暮光漂流的余光递变必须保持可感知但不拖沓的短时节奏。');
  }
  if (!Number.isInteger(program.minimumSettledVisibleSpecies) ||
      !Number.isInteger(program.minimumSettledVisibleIndividuals) ||
      !Number.isInteger(program.minimumSettledLifeStreamSubjects) ||
      program.minimumSettledVisibleSpecies < 2 || program.minimumSettledVisibleSpecies > 4 ||
      program.minimumSettledVisibleIndividuals < 6 || program.minimumSettledVisibleIndividuals > 24 ||
      program.minimumSettledLifeStreamSubjects < 3 || program.minimumSettledLifeStreamSubjects > 24) {
    throw new Error('暮光漂流的生命流可见性下限无效。');
  }
}
