import { LocalObservationSpace, LOCAL_OBSERVATION_VERSION } from '../../domain/LocalObservation';

/** 深渊仍是有限观察域：保留轻微环视与靠近，不把尺度感改成自由飞行。 */
export const ABYSSAL_STILLNESS_LOCAL_OBSERVATION: LocalObservationSpace = {
  version: LOCAL_OBSERVATION_VERSION,
  sceneId: 'abyssal-stillness',
  maximumOrbitDegrees: 22,
  initialDistance: 9.4,
  minimumDistance: 8.1,
  maximumDistance: 10.6,
  yawDegreesPerPixel: 0.082,
  distancePerPixel: 0.0042
};
