import {
  GUIDED_FIRST_DESCENT_MAXIMUM_DURATION_MS,
  GUIDED_FIRST_DESCENT_MINIMUM_DURATION_MS,
  GUIDED_FIRST_DESCENT_VERSION,
  GuidedFirstDescentProgram
} from '../../domain/GuidedFirstDescent';

/**
 * 产品承诺的首潜路线。每段是建议观察窗而不是倒计时；用户可以提前继续下潜，
 * 也可以一直留在当前带内观察，不会由此错过后续生态带。
 */
export const GUIDED_FIRST_DESCENT: GuidedFirstDescentProgram = {
  version: GUIDED_FIRST_DESCENT_VERSION,
  id: 'journey.guided-first-descent.v1',
  minimumDurationMs: GUIDED_FIRST_DESCENT_MINIMUM_DURATION_MS,
  maximumDurationMs: GUIDED_FIRST_DESCENT_MAXIMUM_DURATION_MS,
  stages: [
    {
      id: 'journey.stage.light-shallows',
      zoneId: 'light-shallows',
      depthStartMeters: 0,
      depthEndMeters: 200,
      recommendedObservationWindowMs: 120000
    },
    {
      id: 'journey.stage.twilight-drift',
      zoneId: 'twilight-drift',
      depthStartMeters: 200,
      depthEndMeters: 1000,
      recommendedObservationWindowMs: 135000
    },
    {
      id: 'journey.stage.midnight-flow',
      zoneId: 'midnight-flow',
      depthStartMeters: 1000,
      depthEndMeters: 4000,
      recommendedObservationWindowMs: 150000
    },
    {
      id: 'journey.stage.abyssal-stillness',
      zoneId: 'abyssal-stillness',
      depthStartMeters: 4000,
      depthEndMeters: 6000,
      recommendedObservationWindowMs: 135000
    }
  ]
};
