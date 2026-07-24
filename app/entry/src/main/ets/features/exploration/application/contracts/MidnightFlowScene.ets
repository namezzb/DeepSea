import {
  SceneDocument,
  SCENE_DOCUMENT_VERSION
} from '../../domain/SceneDocument';

/**
 * F-033 只陈述可观察的近黑水体、主角轮廓与发光现象。具体 GLB、PBR 材质和
 * Three.js 几何均留在 renderer adapter；它不携带强制镜头或自动点选命令。
 */
export const MIDNIGHT_FLOW_SCENE: SceneDocument = {
  version: SCENE_DOCUMENT_VERSION,
  id: 'midnight-flow',
  ecologicalZoneId: 'midnight-flow',
  species: [
    { id: 'deepwater-cephalopod', scientificName: 'Cephalopoda editorial silhouette' },
    { id: 'luminous-drift', scientificName: 'bioluminescent midwater editorial assemblage' }
  ],
  objects: [
    {
      id: 'midnight-flow.hero.deepwater-cephalopod',
      kind: 'organism',
      speciesId: 'deepwater-cephalopod',
      behavior: {
        motionProfile: 'quiet-fin-glide',
        minimumSpeed: 0.006,
        maximumSpeed: 0.022,
        routeVariantSeed: 1207,
        encounterWeight: 0.58
      }
    },
    {
      id: 'midnight-flow.group.luminous-drift',
      kind: 'group',
      speciesId: 'luminous-drift',
      behavior: {
        motionProfile: 'pulse-drift',
        minimumSpeed: 0.004,
        maximumSpeed: 0.018,
        routeVariantSeed: 1321,
        encounterWeight: 0.72
      }
    }
  ],
  phenomena: [
    { id: 'midnight-flow.biological-light', kind: 'biological-light', intensity: 0.54 },
    { id: 'midnight-flow.near-black-water', kind: 'near-black-water', intensity: 0.78 }
  ],
  hotspots: [
    {
      id: 'midnight-flow.hotspot.deepwater-cephalopod',
      targetObjectId: 'midnight-flow.hero.deepwater-cephalopod',
      interaction: 'tap'
    },
    {
      id: 'midnight-flow.hotspot.luminous-drift',
      targetObjectId: 'midnight-flow.group.luminous-drift',
      interaction: 'tap'
    }
  ],
  cameraPaths: [
    {
      id: 'midnight-flow.observe-current',
      mode: 'local-orbit',
      waypoints: [
        {
          id: 'midnight-flow.observe-current.near',
          position: [0, 0.12, 8.8],
          focusObjectId: 'midnight-flow.hero.deepwater-cephalopod'
        }
      ]
    }
  ]
};
