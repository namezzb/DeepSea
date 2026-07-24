import { LocalObservationSpace, LOCAL_OBSERVATION_VERSION } from '../../domain/LocalObservation';

/** 午夜带仍是有限观察域：保留轻微环视与靠近，不把深海变成自由飞行世界。 */
export const MIDNIGHT_FLOW_LOCAL_OBSERVATION: LocalObservationSpace = {
  version: LOCAL_OBSERVATION_VERSION,
  sceneId: 'midnight-flow',
  maximumOrbitDegrees: 24,
  initialDistance: 8.8,
  minimumDistance: 7.5,
  maximumDistance: 9.7,
  yawDegreesPerPixel: 0.095,
  distancePerPixel: 0.0048
};
