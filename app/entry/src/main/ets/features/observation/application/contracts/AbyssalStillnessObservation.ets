import {
  ObservationCatalog,
  OBSERVATION_FOCUS_VERSION
} from '../../domain/ObservationFocus';

export const ABYSSAL_STILLNESS_OBSERVATION_CATALOG: ObservationCatalog = {
  version: OBSERVATION_FOCUS_VERSION,
  sceneId: 'abyssal-stillness',
  targets: [
    { id: 'abyssal-stillness.hero.abyssal-shark-silhouette', kind: 'hero' },
    { id: 'abyssal-stillness.group.distant-abyssal-life', kind: 'group' },
    { id: 'abyssal-stillness.pressure-ridge', kind: 'phenomenon' },
    { id: 'abyssal-stillness.marine-snow', kind: 'phenomenon' }
  ]
};
