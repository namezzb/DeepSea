import { LocalObservationSpace, LOCAL_OBSERVATION_VERSION } from '../../domain/LocalObservation';

/** F-012 只引用跨 feature 的稳定场景 ID，不导入 exploration 的内部实现。 */
export const LIGHT_SHALLOWS_LOCAL_OBSERVATION: LocalObservationSpace = {
  version: LOCAL_OBSERVATION_VERSION,
  sceneId: 'light-shallows',
  maximumOrbitDegrees: 24,
  initialDistance: 8,
  minimumDistance: 6.6,
  maximumDistance: 8.6,
  yawDegreesPerPixel: 0.12,
  distancePerPixel: 0.006
};
