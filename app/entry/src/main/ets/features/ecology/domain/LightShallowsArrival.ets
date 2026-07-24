/**
 * F-031 的产品规则：首次进入光之浅海时，生态从留白中逐步汇入。
 *
 * 领域层只表达叙事节奏和可见性下限；不认识 ArkUI、ArkWeb、Three.js、相机、
 * 手势实现或具体 GLB。由渲染适配器决定怎样让真实三维资产遵守这些规则。
 */
export const LIGHT_SHALLOWS_ARRIVAL_VERSION: number = 1;

export type LightShallowsArrivalPhase = 'quiet' | 'bloom' | 'settled';

export interface LightShallowsArrivalProgram {
  version: number;
  id: string;
  sceneId: string;
  showDistantHeroSilhouette: boolean;
  maximumQuietVisibleSpecies: number;
  bloomDurationMs: number;
  minimumSettledVisibleSpecies: number;
  minimumSettledVisibleIndividuals: number;
  minimumSettledHabitatSubjects: number;
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;

function hasStableId(value: string): boolean {
  return typeof value === 'string' && STABLE_ID.test(value);
}

/**
 * 留白阶段允许远处的主角剪影，但不能把完整水族箱提前塞进开场；盛放完成时
 * 必须有多物种、多个体和真实栖息地共同可见。该类型没有相机或自动选择字段，
 * 因而业务层无法把这条叙事节奏变成强制镜头或代替用户点选。
 */
export function validateLightShallowsArrivalProgram(program: LightShallowsArrivalProgram): void {
  if (program.version !== LIGHT_SHALLOWS_ARRIVAL_VERSION || !hasStableId(program.id) ||
      !hasStableId(program.sceneId) || program.sceneId !== 'light-shallows') {
    throw new Error('光之浅海到达程序缺少受支持版本、稳定身份或正确观察域。');
  }
  if (!program.showDistantHeroSilhouette || !Number.isInteger(program.maximumQuietVisibleSpecies) ||
      program.maximumQuietVisibleSpecies < 1 || program.maximumQuietVisibleSpecies > 2) {
    throw new Error('光之浅海开场必须保留远处主角剪影，且不得提前展示完整生态。');
  }
  if (!Number.isInteger(program.bloomDurationMs) || program.bloomDurationMs < 2200 ||
      program.bloomDurationMs > 8000) {
    throw new Error('光之浅海生态汇入时长必须保持为可感知但不拖沓的短时叙事节奏。');
  }
  if (!Number.isInteger(program.minimumSettledVisibleSpecies) ||
      !Number.isInteger(program.minimumSettledVisibleIndividuals) ||
      !Number.isInteger(program.minimumSettledHabitatSubjects) ||
      program.minimumSettledVisibleSpecies < 3 || program.minimumSettledVisibleSpecies > 10 ||
      program.minimumSettledVisibleIndividuals < 6 || program.minimumSettledVisibleIndividuals > 26 ||
      program.minimumSettledHabitatSubjects < 4 || program.minimumSettledHabitatSubjects > 56) {
    throw new Error('光之浅海生态汇入的生物或栖息地可见性下限无效。');
  }
}
