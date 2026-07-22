import {
  SceneDocument,
  SCENE_DOCUMENT_VERSION
} from '../../domain/SceneDocument';

/** 当前 G1 黄金切片的产品侧场景快照；不含 GLB 路径或 Three.js 参数。 */
export const LIGHT_SHALLOWS_SCENE: SceneDocument = {
  version: SCENE_DOCUMENT_VERSION,
  id: 'light-shallows',
  ecologicalZoneId: 'light-shallows',
  species: [
    { id: 'barramundi', scientificName: 'Lates calcarifer' },
    { id: 'common-dentex', scientificName: 'Dentex dentex' },
    { id: 'damselfish', scientificName: 'Pomacentridae' },
    { id: 'european-anchovy', scientificName: 'Engraulis encrasicolus' },
    { id: 'european-pilchard', scientificName: 'Sardina pilchardus' },
    { id: 'caribbean-reef-shark', scientificName: 'Carcharhinus perezi' },
    { id: 'red-mullet', scientificName: 'Mullus barbatus' },
    { id: 'sea-bass', scientificName: 'Dicentrarchus labrax' },
    { id: 'common-cuttlefish', scientificName: 'Sepia officinalis' },
    { id: 'loggerhead-sea-turtle', scientificName: 'Caretta caretta' }
  ],
  objects: [
    {
      id: 'light-shallows.hero.caribbean-reef-shark',
      kind: 'organism',
      speciesId: 'caribbean-reef-shark',
      behavior: { motionProfile: 'body-caudal', minimumSpeed: 0.02, maximumSpeed: 0.08, routeVariantSeed: 101, encounterWeight: 0.88 }
    },
    {
      id: 'light-shallows.school.european-anchovy',
      kind: 'group',
      speciesId: 'european-anchovy',
      behavior: { motionProfile: 'schooling', minimumSpeed: 0.04, maximumSpeed: 0.12, routeVariantSeed: 202, encounterWeight: 0.61 }
    },
    {
      id: 'light-shallows.group.damselfish',
      kind: 'group',
      speciesId: 'damselfish',
      behavior: { motionProfile: 'pectoral', minimumSpeed: 0.03, maximumSpeed: 0.09, routeVariantSeed: 303, encounterWeight: 0.42 }
    }
  ],
  phenomena: [
    { id: 'light-shallows.caustics', kind: 'caustics', intensity: 0.74 },
    { id: 'light-shallows.surface-current', kind: 'surface-current', intensity: 0.46 }
  ],
  hotspots: [
    { id: 'light-shallows.hotspot.hero-shark', targetObjectId: 'light-shallows.hero.caribbean-reef-shark', interaction: 'tap' },
    { id: 'light-shallows.hotspot.anchovy-school', targetObjectId: 'light-shallows.school.european-anchovy', interaction: 'tap' }
  ],
  cameraPaths: [
    {
      id: 'light-shallows.arrival',
      mode: 'arrival',
      waypoints: [
        { id: 'light-shallows.arrival.surface', position: [0, 0.6, 8], focusObjectId: 'light-shallows.school.european-anchovy' },
        { id: 'light-shallows.arrival.reef', position: [0, 0.25, 8], focusObjectId: 'light-shallows.hero.caribbean-reef-shark' }
      ]
    },
    {
      id: 'light-shallows.observe-hero',
      mode: 'local-orbit',
      waypoints: [
        { id: 'light-shallows.observe-hero.near', position: [0.15, 0.22, 6.8], focusObjectId: 'light-shallows.hero.caribbean-reef-shark' }
      ]
    }
  ]
};
