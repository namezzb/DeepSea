import { AbyssalStillnessProgram, ABYSSAL_STILLNESS_VERSION } from '../../domain/AbyssalStillness';

/** 深渊程序只描述抵达节奏和稀疏对象下限，不描述自动镜头或惊吓行为。 */
export const ABYSSAL_STILLNESS: AbyssalStillnessProgram = {
  version: ABYSSAL_STILLNESS_VERSION,
  id: 'abyssal-stillness.transition.v1',
  sceneId: 'abyssal-stillness',
  transitionDurationMs: 5600,
  minimumSettledVisibleSpecies: 2,
  minimumSettledVisibleIndividuals: 3,
  minimumSettledTerrainSubjects: 6
};
