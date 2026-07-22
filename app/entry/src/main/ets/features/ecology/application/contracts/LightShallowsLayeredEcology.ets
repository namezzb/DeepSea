import {
  EcologyCue,
  EcologyLayer,
  LayeredEcologyProgram,
  LAYERED_ECOLOGY_VERSION
} from '../../domain/LayeredEcology';

/** F-030 只通过稳定对象 ID 描述浅海策展，不导入 exploration 的内部渲染对象。 */
const LIGHT_SHALLOWS_LAYERS: EcologyLayer[] = [
  { id: 'light-shallows.layer.distant-life', kind: 'distant-life', targetObjectId: 'light-shallows.caustics' },
  { id: 'light-shallows.layer.controlled-school', kind: 'controlled-school', targetObjectId: 'light-shallows.school.european-anchovy' },
  { id: 'light-shallows.layer.hero-life', kind: 'hero-life', targetObjectId: 'light-shallows.hero.caribbean-reef-shark' },
  { id: 'light-shallows.layer.scene-direction', kind: 'scene-direction', targetObjectId: '' }
];

const LIGHT_SHALLOWS_CUES: EcologyCue[] = [
  {
    id: 'light-shallows.cue.entry-route-variant',
    signal: 'entry',
    directive: 'vary-routes',
    targetObjectId: 'light-shallows.school.european-anchovy',
    strength: 0.34,
    variantSeed: 211
  },
  {
    id: 'light-shallows.cue.dwell-nearby-life',
    signal: 'dwell',
    directive: 'present-nearby-life',
    targetObjectId: 'light-shallows.school.european-anchovy',
    strength: 0.46,
    variantSeed: 317
  },
  {
    id: 'light-shallows.cue.attention-school-avoidance',
    signal: 'attention',
    directive: 'limited-attention-avoidance',
    targetObjectId: 'light-shallows.school.european-anchovy',
    strength: 0.28,
    variantSeed: 431
  },
  {
    id: 'light-shallows.cue.revisit-route-variant',
    signal: 'revisit',
    directive: 'vary-routes',
    targetObjectId: 'light-shallows.school.european-anchovy',
    strength: 0.52,
    variantSeed: 557
  },
  {
    id: 'light-shallows.cue.revisit-light-shift',
    signal: 'revisit',
    directive: 'shift-light',
    targetObjectId: '',
    strength: 0.22,
    variantSeed: 631
  }
];

export const LIGHT_SHALLOWS_LAYERED_ECOLOGY: LayeredEcologyProgram = {
  version: LAYERED_ECOLOGY_VERSION,
  id: 'light-shallows.ecology.v1',
  sceneId: 'light-shallows',
  layers: LIGHT_SHALLOWS_LAYERS,
  cues: LIGHT_SHALLOWS_CUES
};
