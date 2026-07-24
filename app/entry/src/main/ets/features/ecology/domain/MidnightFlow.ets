/**
 * F-033 的业务规则：用户第三次主动继续下潜后，暮光余光收敛为仍可辨识的
 * 近黑水体，生物发光按层显现。领域层不认识相机、ArkWeb 或具体 GLB，因此
 * 不能用主角出现接管用户镜头、自动选中对象或制造跳吓。
 */
export const MIDNIGHT_FLOW_VERSION: number = 1;

export type MidnightFlowPhase = 'ready' | 'descending' | 'settled';

export interface MidnightFlowProgram {
  version: number;
  id: string;
  sceneId: string;
  transitionDurationMs: number;
  minimumSettledVisibleSpecies: number;
  minimumSettledVisibleIndividuals: number;
  minimumSettledBioluminescentSubjects: number;
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;

function hasStableId(value: string): boolean {
  return typeof value === 'string' && STABLE_ID.test(value);
}

export function validateMidnightFlowProgram(program: MidnightFlowProgram): void {
  if (program.version !== MIDNIGHT_FLOW_VERSION || !hasStableId(program.id) ||
      program.sceneId !== 'midnight-flow') {
    throw new Error('午夜流域程序缺少受支持版本、稳定身份或正确观察域。');
  }
  if (!Number.isInteger(program.transitionDurationMs) || program.transitionDurationMs < 2800 ||
      program.transitionDurationMs > 9000) {
    throw new Error('午夜流域下潜必须保留可辨水体层次与克制的显现节奏。');
  }
  if (!Number.isInteger(program.minimumSettledVisibleSpecies) ||
      !Number.isInteger(program.minimumSettledVisibleIndividuals) ||
      !Number.isInteger(program.minimumSettledBioluminescentSubjects) ||
      program.minimumSettledVisibleSpecies < 2 || program.minimumSettledVisibleSpecies > 4 ||
      program.minimumSettledVisibleIndividuals < 5 || program.minimumSettledVisibleIndividuals > 24 ||
      program.minimumSettledBioluminescentSubjects < 4 || program.minimumSettledBioluminescentSubjects > 32) {
    throw new Error('午夜流域的分层发光与生命可见性下限无效。');
  }
}
