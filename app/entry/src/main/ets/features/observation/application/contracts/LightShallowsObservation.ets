import {
  ObservationCatalog,
  OBSERVATION_FOCUS_VERSION
} from '../../domain/ObservationFocus';

/** 光之浅海的可观察目标目录；物种事实与观察卡文案仍由后续 knowledge/F-041 负责。 */
export const LIGHT_SHALLOWS_OBSERVATION_CATALOG: ObservationCatalog = {
  version: OBSERVATION_FOCUS_VERSION,
  sceneId: 'light-shallows',
  targets: [
    { id: 'light-shallows.hero.caribbean-reef-shark', kind: 'hero' },
    { id: 'light-shallows.school.european-anchovy', kind: 'group' },
    { id: 'light-shallows.group.damselfish', kind: 'group' },
    { id: 'light-shallows.caustics', kind: 'phenomenon' },
    { id: 'light-shallows.surface-current', kind: 'phenomenon' }
  ]
};
