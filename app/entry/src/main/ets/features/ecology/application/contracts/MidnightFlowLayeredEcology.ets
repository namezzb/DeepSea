import {
  EcologyCue,
  EcologyLayer,
  LayeredEcologyProgram,
  LAYERED_ECOLOGY_VERSION
} from '../../domain/LayeredEcology';

/** F-033 以可辨的暗水、稀疏光点与主角轮廓替代恐怖空场或全屏霓虹。 */
const MIDNIGHT_FLOW_LAYERS: EcologyLayer[] = [
  {
    id: 'midnight-flow.layer.distant-life',
    kind: 'distant-life',
    targetObjectId: 'midnight-flow.biological-light'
  },
  {
    id: 'midnight-flow.layer.controlled-school',
    kind: 'controlled-school',
    targetObjectId: 'midnight-flow.group.luminous-drift'
  },
  {
    id: 'midnight-flow.layer.hero-life',
    kind: 'hero-life',
    targetObjectId: 'midnight-flow.hero.deepwater-cephalopod'
  },
  {
    id: 'midnight-flow.layer.scene-direction',
    kind: 'scene-direction',
    targetObjectId: ''
  }
];

const MIDNIGHT_FLOW_CUES: EcologyCue[] = [
  {
    id: 'midnight-flow.cue.entry-pulse-variant',
    signal: 'entry',
    directive: 'vary-routes',
    targetObjectId: 'midnight-flow.group.luminous-drift',
    strength: 0.28,
    variantSeed: 1433
  },
  {
    id: 'midnight-flow.cue.dwell-near-cephalopod',
    signal: 'dwell',
    directive: 'present-nearby-life',
    targetObjectId: 'midnight-flow.hero.deepwater-cephalopod',
    strength: 0.34,
    variantSeed: 1547
  },
  {
    id: 'midnight-flow.cue.attention-pulse-yield',
    signal: 'attention',
    directive: 'limited-attention-avoidance',
    targetObjectId: 'midnight-flow.group.luminous-drift',
    strength: 0.22,
    variantSeed: 1661
  },
  {
    id: 'midnight-flow.cue.revisit-light-variant',
    signal: 'revisit',
    directive: 'vary-routes',
    targetObjectId: 'midnight-flow.group.luminous-drift',
    strength: 0.45,
    variantSeed: 1777
  },
  {
    id: 'midnight-flow.cue.revisit-dark-layer',
    signal: 'revisit',
    directive: 'shift-light',
    targetObjectId: '',
    strength: 0.18,
    variantSeed: 1889
  }
];

export const MIDNIGHT_FLOW_LAYERED_ECOLOGY: LayeredEcologyProgram = {
  version: LAYERED_ECOLOGY_VERSION,
  id: 'midnight-flow.ecology.v1',
  sceneId: 'midnight-flow',
  layers: MIDNIGHT_FLOW_LAYERS,
  cues: MIDNIGHT_FLOW_CUES
};
