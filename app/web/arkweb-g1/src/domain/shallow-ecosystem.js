const ASSET_ROOT = './assets/models';

/**
 * 光之浅海的领域目录。
 *
 * 这里描述“场景里有哪些真实物种、它们如何运动”，不包含 Three.js 对象。
 * 渲染层只能消费这些参数，不能在循环里偷偷发明第十一种“换色鱼”。
 */
export const SHALLOW_SPECIES = Object.freeze([
  {
    id: 'barramundi',
    name: '尖吻鲈',
    scientificName: 'Lates calcarifer',
    kind: 'fish',
    locomotion: 'subcarangiform',
    count: 1,
    model: `${ASSET_ROOT}/barramundi-fish.glb`,
    textures: {},
    useEmbeddedPbr: true,
    swim: {
      tailBeatsPerSecond: 1.22,
      amplitude: 0.048,
      bodyWave: 0.013,
      pectoralAmplitude: 0.024,
      tailSign: 1,
      gait: { propulsion: 'body-caudal', posteriorStart: -0.12, dutyCycle: 0.74, burstFrequencyHz: 0.18 }
    },
    route: { center: [0.28, 0.82, -0.22], span: [0.58, 0.18, 0.12], speed: 0.045, phase: 2.75, scale: 0.36 }
  },
  {
    id: 'common-dentex',
    name: '欧洲金头鲷',
    scientificName: 'Dentex dentex',
    kind: 'fish',
    locomotion: 'subcarangiform',
    count: 2,
    model: `${ASSET_ROOT}/shallow-species/common-dentex.glb`,
    textures: {
      baseColor: `${ASSET_ROOT}/shallow-species/common-dentex-base.webp`,
      normal: `${ASSET_ROOT}/shallow-species/common-dentex-normal.webp`
    },
    swim: {
      tailBeatsPerSecond: 1.7,
      amplitude: 0.046,
      bodyWave: 0.012,
      tailSign: -1,
      gait: { propulsion: 'body-caudal', posteriorStart: -0.1, dutyCycle: 0.78, burstFrequencyHz: 0.21 }
    },
    route: { center: [-0.18, 0.16, 0.05], span: [0.92, 0.25, 0.2], speed: 0.046, phase: 0.35, scale: 0.25 }
  },
  {
    id: 'damselfish',
    name: '雀鲷',
    scientificName: 'Pomacentridae',
    kind: 'fish',
    locomotion: 'labriform',
    count: 4,
    model: `${ASSET_ROOT}/shallow-species/damselfish.glb`,
    textures: { baseColor: `${ASSET_ROOT}/shallow-species/damselfish-base.webp` },
    swim: {
      tailBeatsPerSecond: 3.2,
      amplitude: 0.024,
      bodyWave: 0.006,
      pectoralAmplitude: 0.034,
      tailSign: -1,
      gait: { propulsion: 'pectoral', posteriorStart: 0.18, dutyCycle: 0.62, burstFrequencyHz: 0.29 }
    },
    route: { center: [0.54, 1.06, -0.18], span: [0.42, 0.27, 0.16], speed: 0.068, phase: 1.1, scale: 0.17 }
  },
  {
    id: 'european-anchovy',
    name: '欧洲鳀鱼',
    scientificName: 'Engraulis encrasicolus',
    kind: 'fish',
    locomotion: 'clupeiform',
    count: 6,
    model: `${ASSET_ROOT}/shallow-species/european-anchovy.glb`,
    textures: {
      baseColor: `${ASSET_ROOT}/shallow-species/european-anchovy-base.webp`,
      normal: `${ASSET_ROOT}/shallow-species/european-anchovy-normal.webp`
    },
    swim: {
      tailBeatsPerSecond: 3.8,
      amplitude: 0.058,
      bodyWave: 0.02,
      tailSign: -1,
      gait: { propulsion: 'body-caudal', posteriorStart: 0.04, dutyCycle: 0.93, burstFrequencyHz: 0.34 }
    },
    route: { center: [-0.18, 1.48, -0.62], span: [1.02, 0.2, 0.18], speed: 0.092, phase: 2.0, scale: 0.14 }
  },
  {
    id: 'european-pilchard',
    name: '欧洲沙丁鱼',
    scientificName: 'Sardina pilchardus',
    kind: 'fish',
    locomotion: 'clupeiform',
    count: 6,
    model: `${ASSET_ROOT}/shallow-species/european-pilchard.glb`,
    textures: {
      baseColor: `${ASSET_ROOT}/shallow-species/european-pilchard-base.webp`,
      normal: `${ASSET_ROOT}/shallow-species/european-pilchard-normal.webp`
    },
    swim: {
      tailBeatsPerSecond: 3.5,
      amplitude: 0.054,
      bodyWave: 0.018,
      tailSign: -1,
      gait: { propulsion: 'body-caudal', posteriorStart: 0.02, dutyCycle: 0.91, burstFrequencyHz: 0.31 }
    },
    route: { center: [-0.04, -0.38, -0.32], span: [1.04, 0.22, 0.18], speed: 0.084, phase: 3.4, scale: 0.145 }
  },
  {
    id: 'caribbean-reef-shark',
    name: '加勒比礁鲨',
    scientificName: 'Carcharhinus perezi',
    kind: 'fish',
    locomotion: 'subcarangiform',
    hero: true,
    count: 1,
    model: `${ASSET_ROOT}/shallow-species/caribbean-reef-shark.glb`,
    textures: {},
    useEmbeddedPbr: true,
    clipIndex: 0,
    animationPolicy: {
      fidelity: 'rigged-anatomical-reconstruction',
      propulsion: 'body-caudal',
      modelForwardAxis: '-x',
      minimumSkinnedMeshes: 2,
      minimumSkinJoints: 30,
      minimumAnimationTracks: 30,
      minimumClipDurationSeconds: 2
    },
    visualPolicy: {
      framing: 'full-silhouette',
      targetScreenWidthRatio: [0.42, 0.64]
    },
    // The foreground route is deliberately narrow: the first vertical slice
    // must show the complete nose-to-tail silhouette before adding more fauna.
    route: { center: [0.05, 0.48, 1.6], span: [0.22, 0.06, 0.02], speed: 0.022, phase: -0.35, scale: 1.42 }
  },
  {
    id: 'red-mullet',
    name: '红鲻鱼',
    scientificName: 'Mullus barbatus',
    kind: 'fish',
    locomotion: 'subcarangiform',
    count: 2,
    model: `${ASSET_ROOT}/shallow-species/red-mullet.glb`,
    textures: {
      baseColor: `${ASSET_ROOT}/shallow-species/red-mullet-base.webp`,
      normal: `${ASSET_ROOT}/shallow-species/red-mullet-normal.webp`
    },
    swim: {
      tailBeatsPerSecond: 2.0,
      amplitude: 0.044,
      bodyWave: 0.011,
      tailSign: -1,
      gait: { propulsion: 'body-caudal', posteriorStart: -0.08, dutyCycle: 0.72, burstFrequencyHz: 0.23 }
    },
    route: { center: [-0.3, -1.68, 0.62], span: [0.68, 0.12, 0.16], speed: 0.048, phase: 5.2, scale: 0.2 }
  },
  {
    id: 'sea-bass',
    name: '欧洲海鲈',
    scientificName: 'Dicentrarchus labrax',
    kind: 'fish',
    locomotion: 'subcarangiform',
    count: 2,
    model: `${ASSET_ROOT}/shallow-species/sea-bass.glb`,
    textures: {
      baseColor: `${ASSET_ROOT}/shallow-species/sea-bass-base.webp`,
      normal: `${ASSET_ROOT}/shallow-species/sea-bass-normal.webp`
    },
    swim: {
      tailBeatsPerSecond: 1.5,
      amplitude: 0.045,
      bodyWave: 0.012,
      tailSign: -1,
      gait: { propulsion: 'body-caudal', posteriorStart: -0.12, dutyCycle: 0.76, burstFrequencyHz: 0.2 }
    },
    route: { center: [-0.28, 0.8, -0.22], span: [0.88, 0.3, 0.2], speed: 0.044, phase: 0.8, scale: 0.24 }
  },
  {
    id: 'common-cuttlefish',
    name: '欧洲乌贼',
    scientificName: 'Sepia officinalis',
    kind: 'cephalopod',
    locomotion: 'fin-undulation',
    count: 1,
    model: `${ASSET_ROOT}/shallow-species/common-cuttlefish.glb`,
    textures: {
      baseColor: `${ASSET_ROOT}/shallow-species/common-cuttlefish-base.webp`
    },
    clipIndex: 0,
    route: { center: [0.58, 0.02, 0.34], span: [0.46, 0.2, 0.16], speed: 0.026, phase: 3.8, scale: 0.29 }
  },
  {
    id: 'loggerhead-sea-turtle',
    name: '赤蠵龟',
    scientificName: 'Caretta caretta',
    kind: 'reptile',
    locomotion: 'flipper-flight',
    count: 1,
    model: `${ASSET_ROOT}/shallow-species/loggerhead-sea-turtle.glb`,
    textures: {
      baseColor: `${ASSET_ROOT}/shallow-species/loggerhead-sea-turtle-base.webp`
    },
    clipIndex: 3,
    route: { center: [0.18, 1.88, -0.92], span: [0.86, 0.2, 0.24], speed: 0.016, phase: 1.7, scale: 0.38 }
  }
]);

export function validateShallowSpeciesCatalog(catalog = SHALLOW_SPECIES) {
  const ids = new Set(catalog.map((species) => species.id));
  const locomotionProfiles = new Set(catalog.map((species) => species.locomotion));
  const invalid = catalog.filter((species) => !species.name || !species.scientificName || !species.model || species.count < 1);
  const invalidProceduralFishGaits = catalog.filter((species) => species.kind === 'fish' && species.swim && (
    !species.swim?.gait ||
    !['body-caudal', 'pectoral'].includes(species.swim.gait.propulsion) ||
    species.swim.gait.posteriorStart < -0.5 || species.swim.gait.posteriorStart > 0.35 ||
    species.swim.gait.dutyCycle <= 0 || species.swim.gait.dutyCycle > 1 ||
    species.swim.gait.burstFrequencyHz <= 0
  ));
  const invalidAnimatedFish = catalog.filter((species) => species.kind === 'fish' && !species.swim && (
    species.animationPolicy?.fidelity !== 'rigged-anatomical-reconstruction' ||
    !['body-caudal', 'pectoral'].includes(species.animationPolicy?.propulsion) ||
    !['x', '-x'].includes(species.animationPolicy?.modelForwardAxis) ||
    species.animationPolicy?.minimumSkinnedMeshes < 1 ||
    species.animationPolicy?.minimumSkinJoints < 1 ||
    species.animationPolicy?.minimumAnimationTracks < 1 ||
    species.animationPolicy?.minimumClipDurationSeconds <= 0
  ));
  if (catalog.length < 10 || ids.size !== catalog.length || invalid.length > 0 ||
      invalidProceduralFishGaits.length > 0 || invalidAnimatedFish.length > 0) {
    throw new Error(
      `浅海物种目录无效：species=${catalog.length}, unique=${ids.size}, ` +
      `invalid=${invalid.length}, invalidProceduralFishGaits=${invalidProceduralFishGaits.length}, ` +
      `invalidAnimatedFish=${invalidAnimatedFish.length}`
    );
  }
  return {
    speciesCount: catalog.length,
    individualCount: catalog.reduce((total, species) => total + species.count, 0),
    locomotionProfiles: [...locomotionProfiles]
  };
}
