import {
  SceneDocument,
  SCENE_DOCUMENT_VERSION
} from '../../domain/SceneDocument';

/**
 * F-034 只陈述可观察的深渊地形、少量主角轮廓与压力脊现象。具体 GLB、PBR
 * 材质和 Three.js 几何均留在 renderer adapter；场景合同不携带强制镜头命令。
 */
export const ABYSSAL_STILLNESS_SCENE: SceneDocument = {
  version: SCENE_DOCUMENT_VERSION,
  id: 'abyssal-stillness',
  ecologicalZoneId: 'abyssal-stillness',
  species: [
    { id: 'abyssal-shark-silhouette', scientificName: 'Chondrichthyes editorial silhouette' },
    { id: 'distant-abyssal-life', scientificName: 'sparse abyssal editorial assemblage' }
  ],
  objects: [
    {
      id: 'abyssal-stillness.hero.abyssal-shark-silhouette',
      kind: 'organism',
      speciesId: 'abyssal-shark-silhouette',
      behavior: {
        motionProfile: 'slow-pressure-glide',
        minimumSpeed: 0.003,
        maximumSpeed: 0.011,
        routeVariantSeed: 1937,
        encounterWeight: 0.46
      }
    },
    {
      id: 'abyssal-stillness.group.distant-abyssal-life',
      kind: 'group',
      speciesId: 'distant-abyssal-life',
      behavior: {
        motionProfile: 'rare-drift',
        minimumSpeed: 0.001,
        maximumSpeed: 0.006,
        routeVariantSeed: 2053,
        encounterWeight: 0.28
      }
    }
  ],
  phenomena: [
    { id: 'abyssal-stillness.pressure-ridge', kind: 'pressure-ridge', intensity: 0.82 },
    { id: 'abyssal-stillness.marine-snow', kind: 'marine-snow', intensity: 0.3 }
  ],
  hotspots: [
    {
      id: 'abyssal-stillness.hotspot.abyssal-shark-silhouette',
      targetObjectId: 'abyssal-stillness.hero.abyssal-shark-silhouette',
      interaction: 'tap'
    },
    {
      id: 'abyssal-stillness.hotspot.pressure-ridge',
      targetObjectId: 'abyssal-stillness.pressure-ridge',
      interaction: 'tap'
    }
  ],
  cameraPaths: [
    {
      id: 'abyssal-stillness.observe-current',
      mode: 'local-orbit',
      waypoints: [
        {
          id: 'abyssal-stillness.observe-current.near',
          position: [0, 0.16, 9.4],
          focusObjectId: 'abyssal-stillness.hero.abyssal-shark-silhouette'
        }
      ]
    }
  ]
};
