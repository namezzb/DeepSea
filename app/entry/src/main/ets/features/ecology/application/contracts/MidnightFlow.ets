import { MidnightFlowProgram, MIDNIGHT_FLOW_VERSION } from '../../domain/MidnightFlow';

/** 午夜程序只定义水体递变及可观测下限，不含强制镜头、自动选择或主角路线。 */
export const MIDNIGHT_FLOW: MidnightFlowProgram = {
  version: MIDNIGHT_FLOW_VERSION,
  id: 'midnight-flow.transition.v1',
  sceneId: 'midnight-flow',
  transitionDurationMs: 4800,
  minimumSettledVisibleSpecies: 2,
  minimumSettledVisibleIndividuals: 8,
  minimumSettledBioluminescentSubjects: 7
};
