import { TwilightDriftProgram, TWILIGHT_DRIFT_VERSION } from '../../domain/TwilightDrift';

/** 暮光程序只定义生态转折和可观测下限，不含强制镜头、自动选择或主角路线。 */
export const TWILIGHT_DRIFT: TwilightDriftProgram = {
  version: TWILIGHT_DRIFT_VERSION,
  id: 'twilight-drift.transition.v1',
  sceneId: 'twilight-drift',
  transitionDurationMs: 4200,
  minimumSettledVisibleSpecies: 2,
  minimumSettledVisibleIndividuals: 10,
  minimumSettledLifeStreamSubjects: 6
};
