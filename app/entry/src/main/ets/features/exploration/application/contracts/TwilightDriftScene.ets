import {
  SceneDocument,
  SCENE_DOCUMENT_VERSION
} from '../../domain/SceneDocument';

/**
 * F-032 的场景合同只陈述可观察的暮光带生命与现象；玻璃质材质、GLB 或
 * Three.js 几何均留在 renderer adapter。它也不携带任何强制镜头命令。
 */
export const TWILIGHT_DRIFT_SCENE: SceneDocument = {
  version: SCENE_DOCUMENT_VERSION,
  id: 'twilight-drift',
  ecologicalZoneId: 'twilight-drift',
  species: [
    { id: 'glass-squid', scientificName: 'Cranchiidae' },
    { id: 'salp-chain', scientificName: 'Salpidae' },
    { id: 'hyperiid-drift', scientificName: 'Hyperiidea' }
  ],
  objects: [
    {
      id: 'twilight-drift.hero.glass-squid',
      kind: 'organism',
      speciesId: 'glass-squid',
      behavior: {
        motionProfile: 'jet-glide',
        minimumSpeed: 0.012,
        maximumSpeed: 0.052,
        routeVariantSeed: 402,
        encounterWeight: 0.78
      }
    },
    {
      id: 'twilight-drift.stream.salp-chain',
      kind: 'group',
      speciesId: 'salp-chain',
      behavior: {
        motionProfile: 'chain-drift',
        minimumSpeed: 0.008,
        maximumSpeed: 0.032,
        routeVariantSeed: 516,
        encounterWeight: 0.66
      }
    },
    {
      id: 'twilight-drift.group.hyperiid-drift',
      kind: 'group',
      speciesId: 'hyperiid-drift',
      behavior: {
        motionProfile: 'suspended-drift',
        minimumSpeed: 0.006,
        maximumSpeed: 0.024,
        routeVariantSeed: 631,
        encounterWeight: 0.34
      }
    }
  ],
  phenomena: [
    { id: 'twilight-drift.diminishing-light', kind: 'diminishing-light', intensity: 0.76 },
    { id: 'twilight-drift.marine-snow', kind: 'marine-snow', intensity: 0.62 }
  ],
  hotspots: [
    { id: 'twilight-drift.hotspot.glass-squid', targetObjectId: 'twilight-drift.hero.glass-squid', interaction: 'tap' },
    { id: 'twilight-drift.hotspot.salp-chain', targetObjectId: 'twilight-drift.stream.salp-chain', interaction: 'tap' }
  ],
  cameraPaths: [
    {
      id: 'twilight-drift.observe-current',
      mode: 'local-orbit',
      waypoints: [
        { id: 'twilight-drift.observe-current.near', position: [0, 0.18, 8.1], focusObjectId: 'twilight-drift.hero.glass-squid' }
      ]
    }
  ]
};
