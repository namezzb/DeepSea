import { LocalObservationSpace, LOCAL_OBSERVATION_VERSION } from '../../domain/LocalObservation';

/** 暮光带仍是有限观察域：允许轻微环视与靠近，不把中层水体变成自由飞行世界。 */
export const TWILIGHT_DRIFT_LOCAL_OBSERVATION: LocalObservationSpace = {
  version: LOCAL_OBSERVATION_VERSION,
  sceneId: 'twilight-drift',
  maximumOrbitDegrees: 28,
  initialDistance: 8.1,
  minimumDistance: 6.9,
  maximumDistance: 8.9,
  yawDegreesPerPixel: 0.11,
  distancePerPixel: 0.0054
};
