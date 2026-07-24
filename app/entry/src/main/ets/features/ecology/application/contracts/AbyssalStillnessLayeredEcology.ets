import {
  EcologyCue,
  EcologyLayer,
  LayeredEcologyProgram,
  LAYERED_ECOLOGY_VERSION
} from '../../domain/LayeredEcology';

/** F-034 以地形、海雪与极少生命保持“深、远、静”，不复制浅海或午夜密度。 */
const ABYSSAL_STILLNESS_LAYERS: EcologyLayer[] = [
  {
    id: 'abyssal-stillness.layer.distant-life',
    kind: 'distant-life',
    targetObjectId: 'abyssal-stillness.marine-snow'
  },
  {
    id: 'abyssal-stillness.layer.controlled-school',
    kind: 'controlled-school',
    targetObjectId: 'abyssal-stillness.group.distant-abyssal-life'
  },
  {
    id: 'abyssal-stillness.layer.hero-life',
    kind: 'hero-life',
    targetObjectId: 'abyssal-stillness.hero.abyssal-shark-silhouette'
  },
  {
    id: 'abyssal-stillness.layer.scene-direction',
    kind: 'scene-direction',
    // 场景导览只描述全局的环境编排；压力脊仍是可主动观察的 phenomenon，
    // 不能被伪造成生态对象或相机目标。
    targetObjectId: ''
  }
];

const ABYSSAL_STILLNESS_CUES: EcologyCue[] = [
  {
    id: 'abyssal-stillness.cue.entry-ridge-variant',
    signal: 'entry',
    directive: 'vary-routes',
    targetObjectId: 'abyssal-stillness.group.distant-abyssal-life',
    strength: 0.16,
    variantSeed: 2177
  },
  {
    id: 'abyssal-stillness.cue.dwell-near-silhouette',
    signal: 'dwell',
    directive: 'present-nearby-life',
    targetObjectId: 'abyssal-stillness.hero.abyssal-shark-silhouette',
    strength: 0.22,
    variantSeed: 2281
  },
  {
    id: 'abyssal-stillness.cue.attention-yield',
    signal: 'attention',
    directive: 'limited-attention-avoidance',
    targetObjectId: 'abyssal-stillness.group.distant-abyssal-life',
    strength: 0.12,
    variantSeed: 2399
  },
  {
    id: 'abyssal-stillness.cue.revisit-route',
    signal: 'revisit',
    directive: 'vary-routes',
    targetObjectId: 'abyssal-stillness.group.distant-abyssal-life',
    strength: 0.18,
    variantSeed: 2477
  },
  {
    id: 'abyssal-stillness.cue.revisit-terrain-shift',
    signal: 'revisit',
    directive: 'shift-light',
    targetObjectId: '',
    strength: 0.16,
    variantSeed: 2591
  }
];

export const ABYSSAL_STILLNESS_LAYERED_ECOLOGY: LayeredEcologyProgram = {
  version: LAYERED_ECOLOGY_VERSION,
  id: 'abyssal-stillness.ecology.v1',
  sceneId: 'abyssal-stillness',
  layers: ABYSSAL_STILLNESS_LAYERS,
  cues: ABYSSAL_STILLNESS_CUES
};
