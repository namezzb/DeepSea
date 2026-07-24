/**
 * F-034 的业务规则：深渊静域以辽阔地形、极慢粒子与少量独特生命构成尺度，
 * 不是恐怖空场或持续发光群体。领域层不认识 ArkWeb、Three.js 或具体 GLB，
 * 因而不能把主角路线、镜头或选择权交给渲染器。
 */
export const ABYSSAL_STILLNESS_VERSION: number = 1;

export type AbyssalStillnessPhase = 'ready' | 'descending' | 'settled';

export interface AbyssalStillnessProgram {
  version: number;
  id: string;
  sceneId: string;
  transitionDurationMs: number;
  minimumSettledVisibleSpecies: number;
  minimumSettledVisibleIndividuals: number;
  minimumSettledTerrainSubjects: number;
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;

function hasStableId(value: string): boolean {
  return typeof value === 'string' && STABLE_ID.test(value);
}

export function validateAbyssalStillnessProgram(program: AbyssalStillnessProgram): void {
  if (program.version !== ABYSSAL_STILLNESS_VERSION || !hasStableId(program.id) ||
      program.sceneId !== 'abyssal-stillness') {
    throw new Error('深渊静域程序缺少受支持版本、稳定身份或正确观察域。');
  }
  if (!Number.isInteger(program.transitionDurationMs) || program.transitionDurationMs < 3600 ||
      program.transitionDurationMs > 10000) {
    throw new Error('深渊静域抵达必须保留地形尺度与极慢显现节奏。');
  }
  if (!Number.isInteger(program.minimumSettledVisibleSpecies) ||
      !Number.isInteger(program.minimumSettledVisibleIndividuals) ||
      !Number.isInteger(program.minimumSettledTerrainSubjects) ||
      program.minimumSettledVisibleSpecies < 2 || program.minimumSettledVisibleSpecies > 3 ||
      program.minimumSettledVisibleIndividuals < 2 || program.minimumSettledVisibleIndividuals > 8 ||
      program.minimumSettledTerrainSubjects < 4 || program.minimumSettledTerrainSubjects > 18) {
    throw new Error('深渊静域的稀疏生命、地形或可见性下限无效。');
  }
}
