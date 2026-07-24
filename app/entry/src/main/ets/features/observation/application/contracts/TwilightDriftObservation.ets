import {
  ObservationCatalog,
  OBSERVATION_FOCUS_VERSION
} from '../../domain/ObservationFocus';

export const TWILIGHT_DRIFT_OBSERVATION_CATALOG: ObservationCatalog = {
  version: OBSERVATION_FOCUS_VERSION,
  sceneId: 'twilight-drift',
  targets: [
    { id: 'twilight-drift.hero.glass-squid', kind: 'hero' },
    { id: 'twilight-drift.stream.salp-chain', kind: 'group' },
    { id: 'twilight-drift.group.hyperiid-drift', kind: 'group' },
    { id: 'twilight-drift.diminishing-light', kind: 'phenomenon' },
    { id: 'twilight-drift.marine-snow', kind: 'phenomenon' }
  ]
};
