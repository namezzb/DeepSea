import {
  EcologyCue,
  EcologyLayer,
  LayeredEcologyProgram,
  LAYERED_ECOLOGY_VERSION
} from '../../domain/LayeredEcology';

/** F-032 以慢速漂浮和逐渐退去的光替代浅海的密集群游。 */
const TWILIGHT_DRIFT_LAYERS: EcologyLayer[] = [
  { id: 'twilight-drift.layer.distant-life', kind: 'distant-life', targetObjectId: 'twilight-drift.group.hyperiid-drift' },
  { id: 'twilight-drift.layer.controlled-school', kind: 'controlled-school', targetObjectId: 'twilight-drift.stream.salp-chain' },
  { id: 'twilight-drift.layer.hero-life', kind: 'hero-life', targetObjectId: 'twilight-drift.hero.glass-squid' },
  { id: 'twilight-drift.layer.scene-direction', kind: 'scene-direction', targetObjectId: '' }
];

const TWILIGHT_DRIFT_CUES: EcologyCue[] = [
  {
    id: 'twilight-drift.cue.entry-chain-variant',
    signal: 'entry',
    directive: 'vary-routes',
    targetObjectId: 'twilight-drift.stream.salp-chain',
    strength: 0.31,
    variantSeed: 719
  },
  {
    id: 'twilight-drift.cue.dwell-near-glass-squid',
    signal: 'dwell',
    directive: 'present-nearby-life',
    targetObjectId: 'twilight-drift.hero.glass-squid',
    strength: 0.42,
    variantSeed: 823
  },
  {
    id: 'twilight-drift.cue.attention-chain-yield',
    signal: 'attention',
    directive: 'limited-attention-avoidance',
    targetObjectId: 'twilight-drift.stream.salp-chain',
    strength: 0.24,
    variantSeed: 937
  },
  {
    id: 'twilight-drift.cue.revisit-current-variant',
    signal: 'revisit',
    directive: 'vary-routes',
    targetObjectId: 'twilight-drift.stream.salp-chain',
    strength: 0.5,
    variantSeed: 1049
  },
  {
    id: 'twilight-drift.cue.revisit-light-recession',
    signal: 'revisit',
    directive: 'shift-light',
    targetObjectId: '',
    strength: 0.27,
    variantSeed: 1151
  }
];

export const TWILIGHT_DRIFT_LAYERED_ECOLOGY: LayeredEcologyProgram = {
  version: LAYERED_ECOLOGY_VERSION,
  id: 'twilight-drift.ecology.v1',
  sceneId: 'twilight-drift',
  layers: TWILIGHT_DRIFT_LAYERS,
  cues: TWILIGHT_DRIFT_CUES
};
