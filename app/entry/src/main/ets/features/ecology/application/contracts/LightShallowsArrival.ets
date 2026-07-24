import {
  LightShallowsArrivalProgram,
  LIGHT_SHALLOWS_ARRIVAL_VERSION
} from '../../domain/LightShallowsArrival';

/** F-031 的稳定策展合同；渲染器可以替换，但不能把开场直接做成静态满载水族箱。 */
export const LIGHT_SHALLOWS_ARRIVAL: LightShallowsArrivalProgram = {
  version: LIGHT_SHALLOWS_ARRIVAL_VERSION,
  id: 'light-shallows.arrival.v1',
  sceneId: 'light-shallows',
  showDistantHeroSilhouette: true,
  maximumQuietVisibleSpecies: 1,
  bloomDurationMs: 3400,
  minimumSettledVisibleSpecies: 3,
  minimumSettledVisibleIndividuals: 6,
  minimumSettledHabitatSubjects: 4
};
