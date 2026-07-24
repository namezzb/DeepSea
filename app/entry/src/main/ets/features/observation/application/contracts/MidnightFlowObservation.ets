import {
  ObservationCatalog,
  OBSERVATION_FOCUS_VERSION
} from '../../domain/ObservationFocus';

export const MIDNIGHT_FLOW_OBSERVATION_CATALOG: ObservationCatalog = {
  version: OBSERVATION_FOCUS_VERSION,
  sceneId: 'midnight-flow',
  targets: [
    { id: 'midnight-flow.hero.deepwater-cephalopod', kind: 'hero' },
    { id: 'midnight-flow.group.luminous-drift', kind: 'group' },
    { id: 'midnight-flow.biological-light', kind: 'phenomenon' },
    { id: 'midnight-flow.near-black-water', kind: 'phenomenon' }
  ]
};
