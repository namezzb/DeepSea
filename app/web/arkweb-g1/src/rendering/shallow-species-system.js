import * as THREE from 'three';
import { LoopSubdivision } from 'three-subdivide';
import { clone as cloneSkeleton } from 'three/addons/utils/SkeletonUtils.js';
import { SHALLOW_SPECIES, validateShallowSpeciesCatalog } from '../domain/shallow-ecosystem.js';

const X_AXIS = new THREE.Vector3(1, 0, 0);
const NEGATIVE_X_AXIS = new THREE.Vector3(-1, 0, 0);
const MAX_CRUISE_VERTICAL_SLOPE = 0.325;
const TAU = Math.PI * 2;
const ECOLOGY_OFFSET_LIMITS = Object.freeze({ x: 0.24, y: 0.10, z: 0.12 });
const FISH_GEOMETRY_REFINEMENT = Object.freeze({
  algorithm: 'loop-subdivision',
  iterations: 1,
  maxSourceTriangles: 1000,
  split: true,
  uvSmooth: false,
  preserveEdges: true,
  weight: 0.72
});
const UNDERWATER_FISH_OPTICS = Object.freeze({
  model: 'view-dependent-albedo-scatter-v1',
  hero: Object.freeze({
    roughness: 0.82,
    envMapIntensity: 0.38,
    fillStrength: 0.34,
    rimStrength: 0.18,
    specularCompression: 1.65
  }),
  schooling: Object.freeze({
    roughness: 0.64,
    envMapIntensity: 0.58,
    fillStrength: 0.17,
    rimStrength: 0.1,
    specularCompression: 0.6
  }),
  scatterColor: 0x73b4bd
});

function firstMesh(root) {
  let source;
  root.traverse((child) => {
    if (!source && child.isMesh) source = child;
  });
  return source;
}

function promoteAttributeToFloat32(geometry, name) {
  const source = geometry.getAttribute(name);
  if (!source || source.array instanceof Float32Array) return false;
  const values = new Float32Array(source.count * source.itemSize);
  const readers = [
    (index) => source.getX(index),
    (index) => source.getY(index),
    (index) => source.getZ(index),
    (index) => source.getW(index)
  ];
  for (let index = 0; index < source.count; index += 1) {
    for (let component = 0; component < source.itemSize; component += 1) {
      values[index * source.itemSize + component] = readers[component](index);
    }
  }
  geometry.setAttribute(name, new THREE.Float32BufferAttribute(values, source.itemSize));
  return true;
}

function normalizeGeometry(sourceGeometry) {
  const geometry = sourceGeometry.clone();
  // Matrix transforms write through BufferAttribute setters. Promoting first
  // prevents normalized integer positions from clamping transformed values to
  // [-1, 1] and collapsing a quantized GLB into a cube.
  promoteAttributeToFloat32(geometry, 'position');
  geometry.computeBoundingBox();
  const size = geometry.boundingBox.getSize(new THREE.Vector3());
  const center = geometry.boundingBox.getCenter(new THREE.Vector3());
  geometry.translate(-center.x, -center.y, -center.z);
  const longest = Math.max(size.x, size.y, size.z);
  geometry.scale(1 / longest, 1 / longest, 1 / longest);
  if (size.z >= size.x && size.z >= size.y) geometry.rotateY(Math.PI / 2);
  if (size.y >= size.x && size.y >= size.z) geometry.rotateZ(Math.PI / 2);
  geometry.computeVertexNormals();
  geometry.computeBoundingSphere();
  return geometry;
}

function triangleCount(geometry) {
  return geometry.index
    ? geometry.index.count / 3
    : geometry.attributes.position.count / 3;
}

function prepareStaticGeometry(sourceGeometry, species, sourceMaterial = null) {
  const sourceTriangles = triangleCount(sourceGeometry);
  let geometry = normalizeGeometry(sourceGeometry);
  const sourceHasUv = Boolean(geometry.getAttribute('uv'));
  const shouldRefine = species.kind === 'fish' && !species.hero &&
    sourceTriangles <= FISH_GEOMETRY_REFINEMENT.maxSourceTriangles;
  const startedAt = performance.now();
  if (shouldRefine) {
    const refined = LoopSubdivision.modify(
      geometry,
      FISH_GEOMETRY_REFINEMENT.iterations,
      { ...FISH_GEOMETRY_REFINEMENT }
    );
    geometry.dispose();
    geometry = refined;
    geometry.computeBoundingBox();
    geometry.computeBoundingSphere();
  }
  return {
    parts: [{ geometry, sourceMaterial }],
    sourceTriangles,
    renderedTriangles: triangleCount(geometry),
    refinementMs: shouldRefine ? performance.now() - startedAt : 0,
    refined: shouldRefine,
    sourceUvPreserved: !shouldRefine || (sourceHasUv && Boolean(geometry.getAttribute('uv')))
  };
}

function prepareStaticModel(root, species) {
  root.updateMatrixWorld(true);
  const minimumComponentTriangles = species.modelPolicy?.minimumComponentTriangles ?? 0;
  const sources = [];
  root.traverse((child) => {
    if (child.isMesh && triangleCount(child.geometry) >= minimumComponentTriangles) {
      sources.push(child);
    }
  });
  if (sources.length === 0) {
    throw new Error(`${species.name} GLB 中没有符合阈值的鱼体网格`);
  }

  const modelBox = new THREE.Box3();
  sources.forEach((source) => {
    source.geometry.computeBoundingBox();
    const partBox = source.geometry.boundingBox.clone().applyMatrix4(source.matrixWorld);
    modelBox.union(partBox);
  });
  const size = modelBox.getSize(new THREE.Vector3());
  const center = modelBox.getCenter(new THREE.Vector3());
  const longest = Math.max(size.x, size.y, size.z, 0.001);
  const sourceTriangles = sources.reduce((sum, source) => sum + triangleCount(source.geometry), 0);
  const quantizedPositionSource = sources.some(
    (source) => !(source.geometry.getAttribute('position').array instanceof Float32Array)
  );
  const startedAt = performance.now();
  const parts = sources.map((source) => {
    const geometry = source.geometry.clone();
    promoteAttributeToFloat32(geometry, 'position');
    geometry.applyMatrix4(source.matrixWorld);
    geometry.translate(-center.x, -center.y, -center.z);
    geometry.scale(1 / longest, 1 / longest, 1 / longest);
    if (size.z >= size.x && size.z >= size.y) geometry.rotateY(Math.PI / 2);
    if (size.y >= size.x && size.y >= size.z) geometry.rotateZ(Math.PI / 2);
    geometry.computeVertexNormals();
    geometry.computeBoundingBox();
    geometry.computeBoundingSphere();
    return { geometry, sourceMaterial: source.material };
  });
  const normalizedBox = new THREE.Box3();
  parts.forEach((part) => normalizedBox.union(part.geometry.boundingBox));
  const normalizedDimensions = normalizedBox.getSize(new THREE.Vector3());
  const sortedDimensions = normalizedDimensions.toArray().sort((left, right) => right - left);
  return {
    parts,
    sourceTriangles,
    renderedTriangles: parts.reduce((sum, part) => sum + triangleCount(part.geometry), 0),
    refinementMs: performance.now() - startedAt,
    refined: false,
    sourceUvPreserved: parts.every((part) => Boolean(part.geometry.getAttribute('uv'))),
    photogrammetry: species.modelPolicy?.fidelity === 'photogrammetry-scan',
    quantizedPositionSource,
    floatPositionBake: parts.every(
      (part) => part.geometry.getAttribute('position').array instanceof Float32Array
    ),
    normalizedDimensions: normalizedDimensions.toArray().map((value) => Number(value.toFixed(3))),
    elongationRatio: Number((sortedDimensions[0] / Math.max(sortedDimensions[1], 0.001)).toFixed(3))
  };
}

function normalizeAnimatedModel(root) {
  root.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(root);
  const size = box.getSize(new THREE.Vector3());
  const longest = Math.max(size.x, size.y, size.z);
  root.scale.setScalar(1 / Math.max(longest, 0.001));
  if (size.z >= size.x && size.z >= size.y) root.rotation.y = Math.PI / 2;
  if (size.y >= size.x && size.y >= size.z) root.rotation.z = Math.PI / 2;
  // Center only after scale and axis normalization. Translating by the source
  // center first leaves the translation unscaled in Object3D's T*R*S matrix,
  // which can put a correctly routed SkinnedMesh visibly outside its entity.
  root.updateMatrixWorld(true);
  const normalizedCenter = new THREE.Box3().setFromObject(root).getCenter(new THREE.Vector3());
  root.position.sub(normalizedCenter);
  root.updateMatrixWorld(true);
  const normalizedDimensions = new THREE.Box3().setFromObject(root).getSize(new THREE.Vector3());
  return {
    normalizedDimensions: normalizedDimensions.toArray().map((value) => Number(value.toFixed(3)))
  };
}

async function loadTextureSet(textureLoader, definition) {
  const entries = await Promise.all(Object.entries(definition).map(async ([key, url]) => {
    const texture = await textureLoader.loadAsync(url);
    texture.flipY = false;
    texture.wrapS = THREE.ClampToEdgeWrapping;
    texture.wrapT = THREE.ClampToEdgeWrapping;
    texture.anisotropy = 4;
    if (key === 'baseColor') texture.colorSpace = THREE.SRGBColorSpace;
    return [key, texture];
  }));
  return Object.fromEntries(entries);
}

function makePbrMaterial(textures, options = {}, sourceMaterial = null) {
  const material = sourceMaterial?.isMeshStandardMaterial
    ? sourceMaterial.clone()
    : new THREE.MeshStandardMaterial();
  if (textures.baseColor) material.map = textures.baseColor;
  else if (sourceMaterial?.map) material.map = sourceMaterial.map;
  if (textures.normal) material.normalMap = textures.normal;
  else if (sourceMaterial?.normalMap) material.normalMap = sourceMaterial.normalMap;
  if (textures.roughness) material.roughnessMap = textures.roughness;
  else if (sourceMaterial?.roughnessMap) material.roughnessMap = sourceMaterial.roughnessMap;
  if (!sourceMaterial) material.color.set(options.color ?? 0xd6e2df);
  else if (!sourceMaterial.isMeshStandardMaterial && sourceMaterial.color) material.color.copy(sourceMaterial.color);
  if (sourceMaterial && options.tint) material.color.multiply(new THREE.Color(options.tint));
  material.roughness = options.roughness ?? material.roughness ?? 0.62;
  material.metalness = 0;
  material.envMapIntensity = options.envMapIntensity ?? 0.58;
  material.emissive = new THREE.Color(options.emissive ?? 0x010709);
  material.emissiveIntensity = options.emissiveIntensity ?? 0.03;
  if (options.emissiveFromBaseColor && material.map) material.emissiveMap = material.map;
  material.transparent = false;
  material.opacity = 1;
  material.alphaTest = 0.018;
  material.depthWrite = true;
  material.side = THREE.DoubleSide;
  material.needsUpdate = true;
  return material;
}

function makeSwimmingMaterial(textures, species, phase, sourceMaterial = null) {
  const optics = species.hero ? UNDERWATER_FISH_OPTICS.hero : UNDERWATER_FISH_OPTICS.schooling;
  const material = makePbrMaterial(textures, {
    color: species.hero ? 0x718b89 : 0xe8efeb,
    tint: species.hero ? 0xe8efeb : null,
    roughness: optics.roughness,
    envMapIntensity: optics.envMapIntensity,
    // Emission is only a very small safety floor. Directional underwater fill
    // is injected below after the PBR lighting pass, where it can preserve the
    // source albedo and respond to view angle instead of flattening the fish.
    emissive: species.hero ? 0x102d34 : 0x0a2228,
    emissiveIntensity: species.hero ? 0.055 : 0.035,
    emissiveFromBaseColor: true
  }, sourceMaterial);
  material.name = `species:${species.id}:swim`;
  material.userData.underwaterOptics = {
    model: UNDERWATER_FISH_OPTICS.model,
    albedoDriven: true,
    viewDependent: true,
    fillStrength: optics.fillStrength,
    rimStrength: optics.rimStrength,
    specularCompression: optics.specularCompression,
    roughness: optics.roughness,
    envMapIntensity: optics.envMapIntensity
  };
  const { tailBeatsPerSecond, amplitude, bodyWave, tailSign, gait } = species.swim;
  const pectoralAmplitude = species.swim.pectoralAmplitude ?? (
    species.locomotion === 'labriform' ? 0.028 : species.locomotion === 'clupeiform' ? 0.008 : 0.014
  );
  material.onBeforeCompile = (shader) => {
    shader.uniforms.uDeepSeaTime = { value: 0 };
    shader.uniforms.uTailBeatsPerSecond = { value: tailBeatsPerSecond };
    shader.uniforms.uSwimAmplitude = { value: amplitude };
    shader.uniforms.uBodyWave = { value: bodyWave };
    shader.uniforms.uSwimPhase = { value: phase };
    shader.uniforms.uTailSign = { value: tailSign };
    shader.uniforms.uPosteriorStart = { value: gait.posteriorStart };
    shader.uniforms.uPectoralPropulsion = { value: gait.propulsion === 'pectoral' ? 1 : 0 };
    shader.uniforms.uPectoralAmplitude = { value: pectoralAmplitude };
    shader.uniforms.uTailEffort = { value: 1 };
    shader.uniforms.uPectoralEffort = { value: 1 };
    shader.uniforms.uUnderwaterScatterColor = { value: new THREE.Color(UNDERWATER_FISH_OPTICS.scatterColor) };
    shader.uniforms.uUnderwaterFillStrength = { value: optics.fillStrength };
    shader.uniforms.uUnderwaterRimStrength = { value: optics.rimStrength };
    shader.uniforms.uUnderwaterSpecularCompression = { value: optics.specularCompression };
    const uniforms = `
      uniform float uDeepSeaTime;
      uniform float uTailBeatsPerSecond;
      uniform float uSwimAmplitude;
      uniform float uBodyWave;
      uniform float uSwimPhase;
      uniform float uTailSign;
      uniform float uPosteriorStart;
      uniform float uPectoralPropulsion;
      uniform float uPectoralAmplitude;
      uniform float uTailEffort;
      uniform float uPectoralEffort;

      float deepSeaBendAngle(float axial) {
        float posterior = smoothstep(uPosteriorStart, 0.5, axial);
        posterior *= posterior;
        float beat = uDeepSeaTime * uTailBeatsPerSecond * 6.28318530718;
        float travellingWave = sin(beat + uSwimPhase - axial * 8.2);
        float bodyWave = sin(beat * 0.39 + uSwimPhase - axial * 3.4);
        float bodyWeight = smoothstep(-0.44, 0.36, axial);
        return travellingWave * uSwimAmplitude * uTailEffort * 3.6 * posterior
          + bodyWave * uBodyWave * uTailEffort * 3.8 * bodyWeight;
      }
    `;
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', `#include <common>${uniforms}`)
      .replace('#include <beginnormal_vertex>', `
        #include <beginnormal_vertex>
        float deepSeaNormalAxial = position.x * uTailSign;
        float deepSeaNormalAngle = deepSeaBendAngle(deepSeaNormalAxial);
        float deepSeaNormalCos = cos(deepSeaNormalAngle);
        float deepSeaNormalSin = sin(deepSeaNormalAngle);
        float deepSeaNormalX = objectNormal.x * uTailSign;
        float deepSeaNormalZ = objectNormal.z;
        objectNormal.x = (deepSeaNormalCos * deepSeaNormalX - deepSeaNormalSin * deepSeaNormalZ) * uTailSign;
        objectNormal.z = deepSeaNormalSin * deepSeaNormalX + deepSeaNormalCos * deepSeaNormalZ;
      `)
      .replace('#include <begin_vertex>', `
        #include <begin_vertex>
        float deepSeaAxial = position.x * uTailSign;
        float deepSeaBend = deepSeaBendAngle(deepSeaAxial);
        float deepSeaBendCos = cos(deepSeaBend);
        float deepSeaBendSin = sin(deepSeaBend);
        float deepSeaHingeDistance = max(deepSeaAxial - uPosteriorStart, 0.0);
        float deepSeaBentAxial = uPosteriorStart
          + deepSeaBendCos * deepSeaHingeDistance
          - deepSeaBendSin * position.z;
        float deepSeaBentLateral = deepSeaBendSin * deepSeaHingeDistance
          + deepSeaBendCos * position.z;
        transformed.x = deepSeaBentAxial * uTailSign;
        transformed.z = deepSeaBentLateral;
        float deepSeaBeat = uDeepSeaTime * uTailBeatsPerSecond * 6.28318530718;
        float deepSeaPectoralMask = smoothstep(0.055, 0.105, abs(position.z));
        deepSeaPectoralMask *= 1.0 - smoothstep(-0.08, 0.18, deepSeaAxial);
        float deepSeaPectoralBeat = sin(deepSeaBeat * 0.46 + uSwimPhase + sign(position.z) * 0.72);
        float deepSeaFinLift = mix(0.72, 1.12, uPectoralPropulsion);
        transformed.y += deepSeaPectoralBeat * uPectoralAmplitude * uPectoralEffort
          * deepSeaFinLift * deepSeaPectoralMask;
        transformed.z += sign(position.z) * cos(deepSeaBeat * 0.46 + uSwimPhase)
          * uPectoralAmplitude * uPectoralEffort * 0.24 * deepSeaPectoralMask;
      `);
    const opticalUniforms = `
      uniform vec3 uUnderwaterScatterColor;
      uniform float uUnderwaterFillStrength;
      uniform float uUnderwaterRimStrength;
      uniform float uUnderwaterSpecularCompression;
    `;
    shader.fragmentShader = shader.fragmentShader
      .replace('#include <common>', `#include <common>${opticalUniforms}`)
      .replace(
        'vec3 outgoingLight = totalDiffuse + totalSpecular + totalEmissiveRadiance;',
        `
          float deepSeaDiffuseLuminance = dot(totalDiffuse, vec3(0.2126, 0.7152, 0.0722));
          float deepSeaShadowMask = 1.0 - smoothstep(0.055, 0.48, deepSeaDiffuseLuminance);
          float deepSeaNdotV = saturate(dot(geometryNormal, geometryViewDir));
          float deepSeaRimMask = pow(1.0 - deepSeaNdotV, 2.35);
          vec3 deepSeaScatterAlbedo = mix(
            diffuseColor.rgb,
            sqrt(max(diffuseColor.rgb, vec3(0.0))),
            0.28
          );
          vec3 deepSeaScatterSource = mix(
            deepSeaScatterAlbedo,
            uUnderwaterScatterColor,
            0.16 + deepSeaShadowMask * 0.2
          );
          vec3 deepSeaScatteredRadiance = deepSeaScatterSource * (
            uUnderwaterFillStrength * mix(0.55, 1.0, deepSeaShadowMask)
            + uUnderwaterRimStrength * deepSeaRimMask
          );
          vec3 deepSeaControlledSpecular = totalSpecular / (
            vec3(1.0) + totalSpecular * uUnderwaterSpecularCompression
          );
          vec3 outgoingLight = totalDiffuse + deepSeaControlledSpecular + totalEmissiveRadiance
            + deepSeaScatteredRadiance;
        `
      );
    material.userData.shader = shader;
  };
  material.customProgramCacheKey = () => `deepsea-species-${species.id}-v6`;
  return material;
}

function configureAnimatedMaterials(root, textures, species) {
  const materials = [];
  root.traverse((child) => {
    if (child.isMesh || child.isSkinnedMesh) {
      const sourceMaterials = Array.isArray(child.material) ? child.material : [child.material];
      const configured = sourceMaterials.map((sourceMaterial, materialIndex) => {
        const material = makePbrMaterial(textures, {
          color: 0xd4dfd8,
          roughness: species.hero ? 0.63 : 0.64,
          envMapIntensity: species.hero ? 0.62 : 0.58,
          emissive: species.hero ? 0x061a1e : 0x010709,
          emissiveIntensity: species.hero ? 0.04 : 0.03,
          emissiveFromBaseColor: species.hero
        }, species.useEmbeddedPbr ? sourceMaterial : null);
        material.name = `species:${species.id}:skinned:${child.name || 'mesh'}:${materialIndex}`;
        materials.push(material);
        return material;
      });
      child.material = Array.isArray(child.material) ? configured : configured[0];
      child.castShadow = false;
      child.receiveShadow = false;
    }
  });
  return materials;
}

function collectRenderableStats(root) {
  const bones = new Set();
  let triangles = 0;
  let meshPartCount = 0;
  let texturedMeshPartCount = 0;
  let skinnedMeshCount = 0;
  let sourceUvPreserved = true;
  root.traverse((child) => {
    if (!child.isMesh && !child.isSkinnedMesh) return;
    meshPartCount += 1;
    triangles += triangleCount(child.geometry);
    sourceUvPreserved = sourceUvPreserved && Boolean(child.geometry.getAttribute('uv'));
    const materials = Array.isArray(child.material) ? child.material : [child.material];
    if (materials.some((material) => Boolean(material?.map))) texturedMeshPartCount += 1;
    if (child.isSkinnedMesh) {
      skinnedMeshCount += 1;
      child.skeleton?.bones.forEach((bone) => bones.add(bone.uuid));
    }
  });
  return {
    triangles,
    meshPartCount,
    texturedMeshPartCount,
    skinnedMeshCount,
    skinJointCount: bones.size,
    sourceUvPreserved
  };
}

function deterministicUnit(seed, salt) {
  const value = Math.sin((seed + salt * 31) * 12.9898 + salt * 78.233) * 43758.5453;
  return value - Math.floor(value);
}

function updateEcologyOffset(entity, time, delta) {
  const ecology = entity.ecology;
  if (ecology.expiresAt > 0 && time >= ecology.expiresAt) {
    ecology.targetOffset.set(0, 0, 0);
    ecology.expiresAt = 0;
  }
  const response = 1 - Math.exp(-delta * 1.35);
  ecology.routePhaseOffset = THREE.MathUtils.lerp(
    ecology.routePhaseOffset,
    ecology.targetRoutePhaseOffset,
    response
  );
  ecology.offset.lerp(ecology.targetOffset, response);
  ecology.offset.x = THREE.MathUtils.clamp(ecology.offset.x, -ECOLOGY_OFFSET_LIMITS.x, ECOLOGY_OFFSET_LIMITS.x);
  ecology.offset.y = THREE.MathUtils.clamp(ecology.offset.y, -ECOLOGY_OFFSET_LIMITS.y, ECOLOGY_OFFSET_LIMITS.y);
  ecology.offset.z = THREE.MathUtils.clamp(ecology.offset.z, -ECOLOGY_OFFSET_LIMITS.z, ECOLOGY_OFFSET_LIMITS.z);
}

/**
 * F-031 只改写真实渲染实体的入场呈现，不改 route、mixer 或 camera。主角在
 * 留白阶段保留远处剪影，其他生物从画面边缘以不同节奏进入；到达完成后所有
 * 实体恢复其既有的真实游动路线与 PBR/骨骼动画。
 */
function arrivalRevealForEntity(entity, progress) {
  const speciesOrder = SHALLOW_SPECIES.findIndex((species) => species.id === entity.species.id);
  const ordinal = Math.max(0, speciesOrder) * 3 + entity.index;
  const start = entity.species.hero ? 0 : 0.08 + (ordinal % 8) * 0.075;
  const end = entity.species.hero ? 0.44 : Math.min(0.96, start + 0.42 + (ordinal % 3) * 0.055);
  const bloom = THREE.MathUtils.smoothstep(progress, start, end);
  return entity.species.hero ? 0.14 + bloom * 0.86 : bloom;
}

function arrivalInflowOffset(species, index) {
  if (species.hero) return new THREE.Vector3(-0.16, 0.18, -2.05);
  const side = deterministicUnit(species.id.length * 173, index + 1) >= 0.5 ? 1 : -1;
  return new THREE.Vector3(
    side * (1.7 + deterministicUnit(species.id.length * 97, index + 3) * 0.78),
    (deterministicUnit(species.id.length * 67, index + 5) - 0.5) * 0.55,
    0.56 + deterministicUnit(species.id.length * 43, index + 7) * 0.82
  );
}

function setMaterialArrivalOpacity(material, reveal) {
  if (!material) return;
  const baseOpacity = material.userData.arrivalBaseOpacity ?? material.opacity ?? 1;
  const baseTransparent = material.userData.arrivalBaseTransparent ?? material.transparent;
  const baseDepthWrite = material.userData.arrivalBaseDepthWrite ?? material.depthWrite;
  material.userData.arrivalBaseOpacity = baseOpacity;
  material.userData.arrivalBaseTransparent = baseTransparent;
  material.userData.arrivalBaseDepthWrite = baseDepthWrite;
  const opacity = THREE.MathUtils.clamp(baseOpacity * reveal, 0, baseOpacity);
  const transparent = baseTransparent || opacity < baseOpacity - 0.004;
  const depthWrite = baseDepthWrite && opacity > 0.92;
  if (material.transparent !== transparent || material.depthWrite !== depthWrite) {
    material.transparent = transparent;
    material.depthWrite = depthWrite;
    material.needsUpdate = true;
  }
  material.opacity = opacity;
}

function applyArrivalPresentation(entity, progress) {
  const reveal = arrivalRevealForEntity(entity, progress);
  entity.arrival.reveal = reveal;
  entity.arrival.offset.copy(entity.arrival.inflowOffset).multiplyScalar(1 - reveal);
  entity.node.visible = reveal > 0.018;
  entity.materials.forEach((material) => setMaterialArrivalOpacity(material, reveal));
  if (entity.arrival.baseScale) {
    entity.node.scale.copy(entity.arrival.baseScale).multiplyScalar(0.72 + reveal * 0.28);
  }
}

function isArrivalVisible(entity) {
  return entity.node.visible && entity.arrival.reveal >= 0.08;
}

function makeEntity(species, index, visual, materialOrMaterials, mixer) {
  const node = new THREE.Group();
  node.name = `${species.id}-${index + 1}`;
  node.userData.speciesId = species.id;
  node.userData.speciesName = species.name;
  node.add(visual);
  const phase = species.route.phase + index * 0.16;
  const materials = Array.isArray(materialOrMaterials) ? materialOrMaterials : [materialOrMaterials];
  return {
    species,
    index,
    node,
    visual,
    material: materials[0] ?? null,
    materials,
    mixer,
    phase,
    previous: new THREE.Vector3(),
    position: new THREE.Vector3(),
    nextPosition: new THREE.Vector3(),
    tangent: new THREE.Vector3(),
    previousTangent: new THREE.Vector3(),
    baseQuaternion: new THREE.Quaternion(),
    bankQuaternion: new THREE.Quaternion(),
    targetQuaternion: new THREE.Quaternion(),
    forwardAxis: species.animationPolicy?.modelForwardAxis === '-x' ? NEGATIVE_X_AXIS : X_AXIS,
    orientationInitialized: false,
    animated: false,
    skinnedMeshCount: 0,
    skinJointCount: 0,
    animationTrackCount: 0,
    clipDurationSeconds: 0,
    triangleCount: 0,
    sourceTriangleCount: 0,
    meshPartCount: 0,
    texturedMeshPartCount: 0,
    geometryRefined: false,
    geometryRefinementMs: 0,
    sourceUvPreserved: false,
    swimClock: phase / Math.PI,
    tailEffort: 1,
    pectoralEffort: 1,
    minimumObservedTailEffort: 1,
    maximumObservedTailEffort: 1,
    minimumObservedPectoralEffort: 1,
    maximumObservedPectoralEffort: 1,
    maximumObservedBankRadians: 0,
    burstActive: true,
    burstCoastTransitions: 0,
    distanceTravelled: 0,
    visibleFrames: 0,
    ecology: {
      routePhaseOffset: 0,
      targetRoutePhaseOffset: 0,
      offset: new THREE.Vector3(),
      targetOffset: new THREE.Vector3(),
      expiresAt: 0,
      commandCount: 0,
      lastDirectiveId: ''
    },
    arrival: {
      reveal: 1,
      offset: new THREE.Vector3(),
      inflowOffset: new THREE.Vector3(),
      baseScale: null
    }
  };
}

function sampleRoute(entity, time, offset, target) {
  const { species, phase } = entity;
  const { center, span, speed } = species.route;
  // A school shares one direction and a tight phase window. The slow secondary
  // term gives natural cruise/coast variation without reversing the route.
  const cruise = time * speed + Math.sin(time * speed * 3 + phase) * 0.11;
  const t = cruise + phase + offset;
  const rank = entity.index - (species.count - 1) * 0.5;
  const schoolX = Math.sin(rank * 1.7 + phase) * 0.045;
  const schoolY = rank * 0.055;
  const schoolZ = Math.cos(rank * 1.3 + phase) * 0.045;
  if (species.hero) {
    target.set(
      center[0] + Math.sin(t * 2.0) * span[0] + schoolX,
      center[1] + Math.sin(t * 1.37 + 0.6) * span[1] + schoolY,
      center[2] + Math.cos(t * 1.11) * span[2] + schoolZ
    );
    return target;
  }
  target.set(
    center[0] + Math.sin(t) * span[0] + schoolX,
    center[1] + Math.sin(t * 1.91 + phase * 0.23) * span[1] + schoolY,
    center[2] + Math.cos(t * 1.33 + phase * 0.17) * span[2] + schoolZ
  );
  return target;
}

export async function loadShallowSpeciesSystem({ scene, camera, loader, textureLoader }) {
  const catalogReport = validateShallowSpeciesCatalog();
  // 与浅海栖息地一样，鱼群必须作为一个真实渲染单元进入/退出跨带转场。
  // 子节点仍保留各自的游姿和 F-031 入场显隐，但根节点负责跨生态带的整体可见性。
  const root = new THREE.Group();
  root.name = 'light-shallows-species-system';
  scene.add(root);
  const entities = [];
  const intersectables = [];
  const arrival = {
    progress: 1
  };

  await Promise.all(SHALLOW_SPECIES.map(async (species) => {
    const [gltf, textures] = await Promise.all([
      loader.loadAsync(species.model),
      loadTextureSet(textureLoader, species.textures)
    ]);
    const source = firstMesh(gltf.scene);
    if (!source) throw new Error(`${species.name} GLB 中没有可渲染网格`);
    const sourceStats = collectRenderableStats(gltf.scene);
    const animated = gltf.animations.length > 0 && sourceStats.skinnedMeshCount > 0;
    const selectedClip = animated
      ? gltf.animations[Math.min(species.clipIndex ?? 0, gltf.animations.length - 1)]
      : null;
    // Static fish of one species share a single refined geometry. Subdivision
    // is paid once during loading instead of once per school member, and each
    // entity keeps its own material uniforms for independent swim phases.
    const preparedGeometry = animated
      ? null
      : species.modelPolicy?.meshSelection === 'all-significant'
        ? prepareStaticModel(gltf.scene, species)
        : prepareStaticGeometry(source.geometry, species, source.material);

    for (let index = 0; index < species.count; index += 1) {
      let visual;
      let material;
      let materials;
      let mixer;
      let normalizedAnimatedModel = null;
      if (animated) {
        visual = cloneSkeleton(gltf.scene);
        normalizedAnimatedModel = normalizeAnimatedModel(visual);
        materials = configureAnimatedMaterials(visual, textures, species);
        material = materials[0];
        mixer = new THREE.AnimationMixer(visual);
        const action = mixer.clipAction(selectedClip);
        action.timeScale = species.kind === 'reptile' ? 0.72 : 0.9;
        action.play();
      } else {
        const phase = index * 1.73 + species.id.length;
        materials = preparedGeometry.parts.map((part) => makeSwimmingMaterial(
          textures,
          species,
          phase,
          species.useEmbeddedPbr ? part.sourceMaterial : null
        ));
        if (preparedGeometry.parts.length === 1) {
          visual = new THREE.Mesh(preparedGeometry.parts[0].geometry, materials[0]);
        } else {
          visual = new THREE.Group();
          preparedGeometry.parts.forEach((part, partIndex) => {
            visual.add(new THREE.Mesh(part.geometry, materials[partIndex]));
          });
        }
        material = materials[0];
      }

      const entity = makeEntity(species, index, visual, materials, mixer);
      const renderedStats = animated ? collectRenderableStats(visual) : null;
      entity.animated = animated;
      entity.sourceTriangleCount = preparedGeometry?.sourceTriangles ?? sourceStats.triangles;
      entity.triangleCount = preparedGeometry?.renderedTriangles ?? renderedStats.triangles;
      entity.meshPartCount = preparedGeometry?.parts.length ?? renderedStats.meshPartCount;
      entity.texturedMeshPartCount = animated
        ? renderedStats.texturedMeshPartCount
        : materials.filter((candidate) => Boolean(candidate?.map)).length;
      entity.skinnedMeshCount = renderedStats?.skinnedMeshCount ?? 0;
      entity.skinJointCount = renderedStats?.skinJointCount ?? 0;
      entity.animationTrackCount = selectedClip?.tracks.length ?? 0;
      entity.clipDurationSeconds = selectedClip?.duration ?? 0;
      entity.geometryRefined = Boolean(preparedGeometry?.refined);
      entity.geometryRefinementMs = index === 0 ? preparedGeometry?.refinementMs ?? 0 : 0;
      entity.sourceUvPreserved = preparedGeometry
        ? Boolean(preparedGeometry.sourceUvPreserved)
        : renderedStats.sourceUvPreserved;
      entity.quantizedPositionSource = Boolean(preparedGeometry?.quantizedPositionSource);
      entity.floatPositionBake = Boolean(preparedGeometry?.floatPositionBake);
      entity.normalizedDimensions = preparedGeometry?.normalizedDimensions ??
        normalizedAnimatedModel?.normalizedDimensions ?? null;
      entity.elongationRatio = preparedGeometry?.elongationRatio ?? 0;
      entity.node.scale.setScalar(species.route.scale * (0.94 + index * 0.045));
      entity.arrival.baseScale = entity.node.scale.clone();
      entity.arrival.inflowOffset.copy(arrivalInflowOffset(species, index));
      entity.node.traverse((child) => {
        if (child.isMesh || child.isSkinnedMesh) intersectables.push(child);
      });
      root.add(entity.node);
      entities.push(entity);
    }
  }));

  entities.sort((left, right) => {
    const a = SHALLOW_SPECIES.findIndex((species) => species.id === left.species.id);
    const b = SHALLOW_SPECIES.findIndex((species) => species.id === right.species.id);
    return a - b || left.index - right.index;
  });

  const hero = entities.find((entity) => entity.species.hero);
  let previousTime = 0;

  return {
    root,
    hero,
    intersectables,
    /**
     * F-030 只能叠加有界、确定性的展示偏移到非主角群体。
     * 绝不写 hero 的 route、scale、mixer 或相机；完整鲨鱼构图是 G1 锚点。
     */
    applyEcologyDirective({ kind, speciesId, strength, variantSeed, directiveId }) {
      const selected = entities.filter((entity) => entity.species.id === speciesId && !entity.species.hero);
      const normalizedStrength = THREE.MathUtils.clamp(strength, 0, 1);
      selected.forEach((entity) => {
        const ecology = entity.ecology;
        if (kind === 'vary-routes') {
          ecology.targetRoutePhaseOffset = (deterministicUnit(variantSeed, entity.index + 1) - 0.5) *
            normalizedStrength * 0.82;
        } else if (kind === 'present-nearby-life') {
          const side = deterministicUnit(variantSeed, entity.index + 3) >= 0.5 ? 1 : -1;
          ecology.targetOffset.set(
            side * (0.12 + normalizedStrength * 0.16),
            (deterministicUnit(variantSeed, entity.index + 5) - 0.5) * 0.12,
            0.045 + normalizedStrength * 0.075
          );
          ecology.expiresAt = previousTime + 7.2;
        } else if (kind === 'limited-attention-avoidance') {
          const side = deterministicUnit(variantSeed, entity.index + 7) >= 0.5 ? 1 : -1;
          ecology.targetOffset.set(
            side * (0.075 + normalizedStrength * 0.12),
            (deterministicUnit(variantSeed, entity.index + 11) - 0.5) * 0.08,
            0.025 + normalizedStrength * 0.05
          );
          ecology.expiresAt = previousTime + 2.4;
        }
        ecology.commandCount += 1;
        ecology.lastDirectiveId = directiveId;
      });
      return {
        kind,
        speciesId,
        appliedEntityCount: selected.length,
        routeVariantId: kind === 'vary-routes'
          ? `light-shallows.route.visit-${Math.max(1, Math.floor(variantSeed / 7919))}.seed-${variantSeed}`
          : '',
        heroRouteWriteCount: 0,
        offsetLimits: { ...ECOLOGY_OFFSET_LIMITS }
      };
    },
    /** F-031：接收统一的到达进度，实际位置/材质变化仍完全留在 Three.js adapter 内。 */
    setArrivalProgress(progress) {
      arrival.progress = THREE.MathUtils.clamp(progress, 0, 1);
      entities.forEach((entity) => applyArrivalPresentation(entity, arrival.progress));
    },
    arrivalReport() {
      const visible = entities.filter((entity) => {
        if (!isArrivalVisible(entity)) return false;
        const projected = entity.node.position.clone().project(camera);
        return Math.abs(projected.x) <= 0.94 && Math.abs(projected.y) <= 0.9 &&
          projected.z >= -1 && projected.z <= 1;
      });
      return {
        progress: Number(arrival.progress.toFixed(4)),
        visibleSpeciesCount: new Set(visible.map((entity) => entity.species.id)).size,
        visibleIndividualCount: visible.length,
        heroSilhouetteVisible: Boolean(hero && isArrivalVisible(hero))
      };
    },
    visibleCountForSpecies(speciesId) {
      return entities.filter((entity) => {
        if (entity.species.id !== speciesId || !isArrivalVisible(entity)) return false;
        const projected = entity.node.position.clone().project(camera);
        return Math.abs(projected.x) <= 0.92 && Math.abs(projected.y) <= 0.88 && projected.z >= -1 && projected.z <= 1;
      }).length;
    },
    /**
     * 仅返回真实投影进点击邻域的物种候选。具体 objectId、主角优先级和
     * 信息路径由 ArkTS/F-040 决定，渲染器不把 Three.js 实例当产品对象。
     */
    candidatesAtScreenPoint(x, y, viewportWidth, viewportHeight) {
      if (!(viewportWidth > 0) || !(viewportHeight > 0)) return [];
      const closestBySpecies = new Map();
      entities.forEach((entity) => {
        if (!isArrivalVisible(entity)) return;
        const projected = entity.node.position.clone().project(camera);
        if (projected.z < -1 || projected.z > 1 || Math.abs(projected.x) > 1.08 || Math.abs(projected.y) > 1.08) return;
        const screenX = (projected.x * 0.5 + 0.5) * viewportWidth;
        const screenY = (-projected.y * 0.5 + 0.5) * viewportHeight;
        const distancePx = Math.hypot(screenX - x, screenY - y);
        const neighborhoodPx = entity.species.hero ? 170 : 118;
        if (distancePx > neighborhoodPx) return;
        const candidate = {
          speciesId: entity.species.id,
          proximity: Number((distancePx / neighborhoodPx).toFixed(4))
        };
        const previous = closestBySpecies.get(candidate.speciesId);
        if (!previous || candidate.proximity < previous.proximity) {
          closestBySpecies.set(candidate.speciesId, candidate);
        }
      });
      return [...closestBySpecies.values()].sort((left, right) => left.proximity - right.proximity);
    },
    /**
     * 返回一个真实、当前在画面里的个体投影点，供无障碍 hit target 跟随实体。
     * 这不是稳定坐标或 ArkTS 选择捷径；点击仍经过同一 object-hit 候选归属链路。
     */
    screenPointForSpecies(speciesId, viewportWidth, viewportHeight) {
      if (!(viewportWidth > 0) || !(viewportHeight > 0)) return null;
      let closest = null;
      entities.forEach((entity) => {
        if (entity.species.id !== speciesId || !isArrivalVisible(entity)) return;
        const projected = entity.node.position.clone().project(camera);
        if (projected.z < -1 || projected.z > 1 || Math.abs(projected.x) > 0.92 || Math.abs(projected.y) > 0.88) return;
        const centerDistance = projected.x * projected.x + projected.y * projected.y;
        if (closest === null || centerDistance < closest.centerDistance) {
          closest = {
            x: (projected.x * 0.5 + 0.5) * viewportWidth,
            y: (-projected.y * 0.5 + 0.5) * viewportHeight,
            centerDistance
          };
        }
      });
      return closest === null ? null : { x: closest.x, y: closest.y };
    },
    /** 供短时聚焦读取的实时世界位置；不暴露 Entity 或 Object3D 到 ArkTS。 */
    representativePositionForSpecies(speciesId) {
      const visible = entities.filter((entity) => {
        if (entity.species.id !== speciesId || !isArrivalVisible(entity)) return false;
        const projected = entity.node.position.clone().project(camera);
        return projected.z >= -1 && projected.z <= 1;
      });
      const source = visible.length > 0 ? visible : entities.filter((entity) => entity.species.id === speciesId);
      if (source.length === 0) return null;
      const position = new THREE.Vector3();
      source.forEach((entity) => position.add(entity.node.position));
      return position.multiplyScalar(1 / source.length);
    },
    update(time) {
      const delta = Math.min(Math.max(time - previousTime, 0), 0.05);
      previousTime = time;
      entities.forEach((entity) => {
        updateEcologyOffset(entity, time, delta);
        const routedTime = time + entity.ecology.routePhaseOffset;
        sampleRoute(entity, routedTime, 0, entity.position).add(entity.ecology.offset);
        sampleRoute(entity, routedTime, 0.018, entity.nextPosition).add(entity.ecology.offset);
        applyArrivalPresentation(entity, arrival.progress);
        entity.position.add(entity.arrival.offset);
        entity.nextPosition.add(entity.arrival.offset);
        entity.tangent.subVectors(entity.nextPosition, entity.position).normalize();
        if (entity.species.kind === 'fish') {
          const horizontal = Math.hypot(entity.tangent.x, entity.tangent.z);
          if (horizontal > 0.0001) {
            entity.tangent.y = THREE.MathUtils.clamp(
              entity.tangent.y,
              -horizontal * MAX_CRUISE_VERTICAL_SLOPE,
              horizontal * MAX_CRUISE_VERTICAL_SLOPE
            );
            entity.tangent.normalize();
          }
        }
        const signedTurn = entity.previousTangent.lengthSq() > 0
          ? entity.previousTangent.z * entity.tangent.x - entity.previousTangent.x * entity.tangent.z
          : 0;
        entity.previousTangent.copy(entity.tangent);
        entity.baseQuaternion.setFromUnitVectors(entity.forwardAxis, entity.tangent);
        const bank = THREE.MathUtils.clamp(signedTurn * 22, -0.28, 0.28);
        entity.maximumObservedBankRadians = Math.max(entity.maximumObservedBankRadians, Math.abs(bank));
        entity.bankQuaternion.setFromAxisAngle(entity.forwardAxis, bank);
        entity.targetQuaternion.copy(entity.baseQuaternion).multiply(entity.bankQuaternion);
        entity.node.position.copy(entity.position);
        const turnDemand = entity.orientationInitialized
          ? entity.node.quaternion.angleTo(entity.targetQuaternion) / Math.PI
          : 0;
        if (!entity.orientationInitialized) {
          entity.node.quaternion.copy(entity.targetQuaternion);
          entity.orientationInitialized = true;
        } else {
          const turnResponse = entity.species.hero ? 2.8 : 3.8;
          entity.node.quaternion.slerp(entity.targetQuaternion, 1 - Math.exp(-delta * turnResponse));
        }
        const projected = entity.node.position.clone().project(camera);
        if (Math.abs(projected.x) <= 0.94 && Math.abs(projected.y) <= 0.94 && projected.z >= -1 && projected.z <= 1) {
          entity.visibleFrames += 1;
        }
        const frameDistance = entity.previous.lengthSq() > 0
          ? entity.position.distanceTo(entity.previous)
          : 0;
        entity.distanceTravelled += frameDistance;
        entity.previous.copy(entity.position);
        const compiledSwimmingMaterials = entity.materials.filter((candidate) => candidate?.userData.shader);
        if (compiledSwimmingMaterials.length > 0) {
          const { gait } = entity.species.swim;
          const nominalSpeed = Math.max(
            entity.species.route.speed * Math.max(...entity.species.route.span),
            0.001
          );
          const measuredSpeed = delta > 0 && frameDistance > 0 ? frameDistance / delta : nominalSpeed;
          const speedRatio = THREE.MathUtils.clamp(measuredSpeed / nominalSpeed, 0, 2.1);
          const gaitPulse = 0.5 + 0.5 * Math.sin(
            time * gait.burstFrequencyHz * TAU + entity.phase * 1.17 +
            Math.sin(time * 0.11 + entity.phase) * 0.72
          );
          const coastThreshold = 1 - gait.dutyCycle;
          const burstEnvelope = THREE.MathUtils.smoothstep(
            gaitPulse,
            Math.max(0, coastThreshold - 0.1),
            Math.min(1, coastThreshold + 0.12)
          );
          const burstActive = burstEnvelope >= 0.42;
          if (burstActive !== entity.burstActive) entity.burstCoastTransitions += 1;
          entity.burstActive = burstActive;
          const pectoralPropulsion = gait.propulsion === 'pectoral';
          const targetTailEffort = pectoralPropulsion
            ? THREE.MathUtils.clamp(0.14 + speedRatio * 0.08 + turnDemand * 0.62 + burstEnvelope * 0.13, 0.12, 0.72)
            : THREE.MathUtils.clamp(
              (0.3 + speedRatio * 0.34 + Math.min(turnDemand, 0.5) * 0.4) *
                (0.38 + burstEnvelope * 0.78),
              0.18,
              1.35
            );
          const targetPectoralEffort = pectoralPropulsion
            ? THREE.MathUtils.clamp(0.48 + speedRatio * 0.2 + turnDemand * 0.55 + burstEnvelope * 0.34, 0.34, 1.35)
            : THREE.MathUtils.clamp(0.26 + turnDemand * 0.66 + (1 - burstEnvelope) * 0.18, 0.22, 0.96);
          const gaitResponse = 1 - Math.exp(-delta * (burstActive ? 4.2 : 2.1));
          entity.tailEffort = THREE.MathUtils.lerp(entity.tailEffort, targetTailEffort, gaitResponse);
          entity.pectoralEffort = THREE.MathUtils.lerp(
            entity.pectoralEffort,
            targetPectoralEffort,
            gaitResponse
          );
          const cadence = pectoralPropulsion
            ? Math.max(entity.tailEffort, entity.pectoralEffort * 0.56)
            : entity.tailEffort;
          entity.swimClock += delta * cadence;
          entity.minimumObservedTailEffort = Math.min(entity.minimumObservedTailEffort, entity.tailEffort);
          entity.maximumObservedTailEffort = Math.max(entity.maximumObservedTailEffort, entity.tailEffort);
          entity.minimumObservedPectoralEffort = Math.min(
            entity.minimumObservedPectoralEffort,
            entity.pectoralEffort
          );
          entity.maximumObservedPectoralEffort = Math.max(
            entity.maximumObservedPectoralEffort,
            entity.pectoralEffort
          );
          compiledSwimmingMaterials.forEach((compiledMaterial) => {
            compiledMaterial.userData.shader.uniforms.uDeepSeaTime.value = entity.swimClock;
            compiledMaterial.userData.shader.uniforms.uTailEffort.value = entity.tailEffort;
            compiledMaterial.userData.shader.uniforms.uPectoralEffort.value = entity.pectoralEffort;
          });
        }
        entity.mixer?.update(delta);
      });
    },
    report() {
      const movingSpecies = new Set(entities.filter((entity) => entity.distanceTravelled > 0.002).map((entity) => entity.species.id));
      const visibleSpecies = new Set(entities.filter((entity) => entity.visibleFrames > 0).map((entity) => entity.species.id));
      const proceduralFishSpecies = SHALLOW_SPECIES.filter((species) => species.kind === 'fish' && species.swim);
      const animatedRepresentatives = entities.filter((entity) => entity.index === 0 && entity.animated);
      const riggedFishSpecies = SHALLOW_SPECIES.filter(
        (species) => species.kind === 'fish' && species.animationPolicy
      );
      const refinedRepresentatives = entities.filter((entity) => entity.index === 0 && entity.geometryRefined);
      const refinedEntities = entities.filter((entity) => entity.geometryRefined);
      const photogrammetryRepresentatives = entities.filter(
        (entity) => entity.index === 0 && entity.species.modelPolicy?.fidelity === 'photogrammetry-scan'
      );
      const sharedGeometryPerSpecies = refinedEntities.every((entity) => {
        const representative = refinedRepresentatives.find((candidate) => candidate.species.id === entity.species.id);
        return representative?.visual.geometry === entity.visual.geometry;
      });
      return {
        ...catalogReport,
        species: SHALLOW_SPECIES.map(({ id, name, scientificName, locomotion, count }) => ({
          id, name, scientificName, locomotion, count
        })),
        skinnedSpecies: animatedRepresentatives.map((entity) => entity.species.id),
        heroSpeciesId: hero?.species.id ?? null,
        heroTriangleCount: hero?.triangleCount ?? 0,
        embeddedPbrHero: Boolean(hero?.species.useEmbeddedPbr),
        riggedHero: hero?.animated ? {
          id: hero.species.id,
          scientificName: hero.species.scientificName,
          fidelity: hero.species.animationPolicy?.fidelity ?? null,
          renderedTriangles: hero.triangleCount,
          skinnedMeshCount: hero.skinnedMeshCount,
          skinJointCount: hero.skinJointCount,
          animationTrackCount: hero.animationTrackCount,
          clipDurationSeconds: Number(hero.clipDurationSeconds.toFixed(3)),
          texturedMeshPartCount: hero.texturedMeshPartCount,
          preservesSourceUv: hero.sourceUvPreserved,
          normalizedDimensions: hero.normalizedDimensions,
          framing: hero.species.visualPolicy?.framing ?? null,
          targetScreenWidthRatio: hero.species.visualPolicy?.targetScreenWidthRatio ?? null
        } : null,
        proceduralFinMotionSpeciesCount: proceduralFishSpecies.length,
        baseColorBackscatterSpeciesCount: proceduralFishSpecies.length,
        underwaterOptics: {
          model: UNDERWATER_FISH_OPTICS.model,
          albedoDrivenSpeciesCount: proceduralFishSpecies.length,
          viewDependentScatterSpeciesCount: proceduralFishSpecies.length,
          heroFillStrength: UNDERWATER_FISH_OPTICS.hero.fillStrength,
          heroRimStrength: UNDERWATER_FISH_OPTICS.hero.rimStrength,
          heroSpecularCompression: UNDERWATER_FISH_OPTICS.hero.specularCompression,
          heroRoughness: UNDERWATER_FISH_OPTICS.hero.roughness,
          heroEnvMapIntensity: UNDERWATER_FISH_OPTICS.hero.envMapIntensity
        },
        biomechanicalGait: {
          travelingWaveSpeciesCount: proceduralFishSpecies.length + riggedFishSpecies.length,
          bodyCaudalSpeciesCount: SHALLOW_SPECIES.filter(
            (species) => species.swim?.gait.propulsion === 'body-caudal'
          ).length + riggedFishSpecies.filter(
            (species) => species.animationPolicy.propulsion === 'body-caudal'
          ).length,
          pectoralPropulsionSpeciesCount: SHALLOW_SPECIES.filter(
            (species) => species.swim?.gait.propulsion === 'pectoral'
          ).length + riggedFishSpecies.filter(
            (species) => species.animationPolicy.propulsion === 'pectoral'
          ).length,
          burstCoastSpeciesCount: proceduralFishSpecies.length,
          burstCoastTransitionCount: entities.reduce(
            (sum, entity) => sum + entity.burstCoastTransitions,
            0
          ),
          lengthPreservingCrossSectionBend: true,
          normalAwareBend: true,
          maximumObservedBankDegrees: Number(THREE.MathUtils.radToDeg(
            Math.max(...entities.map((entity) => entity.maximumObservedBankRadians))
          ).toFixed(2))
        },
        photogrammetryFish: {
          species: SHALLOW_SPECIES.filter(
            (species) => species.modelPolicy?.fidelity === 'photogrammetry-scan'
          ).map(({ id, name, scientificName }) => ({ id, name, scientificName })),
          speciesCount: SHALLOW_SPECIES.filter(
            (species) => species.modelPolicy?.fidelity === 'photogrammetry-scan'
          ).length,
          renderedTriangles: entities.filter(
            (entity) => entity.index === 0 && entity.species.modelPolicy?.fidelity === 'photogrammetry-scan'
          ).reduce((sum, entity) => sum + entity.triangleCount, 0),
          meshPartCount: entities.filter(
            (entity) => entity.index === 0 && entity.species.modelPolicy?.fidelity === 'photogrammetry-scan'
          ).reduce((sum, entity) => sum + entity.meshPartCount, 0),
          texturedMeshPartCount: entities.filter(
            (entity) => entity.index === 0 && entity.species.modelPolicy?.fidelity === 'photogrammetry-scan'
          ).reduce((sum, entity) => sum + entity.texturedMeshPartCount, 0),
          preservesSourceUv: entities.filter(
            (entity) => entity.index === 0 && entity.species.modelPolicy?.fidelity === 'photogrammetry-scan'
          ).every((entity) => entity.sourceUvPreserved),
          quantizedPositionSource: photogrammetryRepresentatives.some(
            (entity) => entity.quantizedPositionSource
          ),
          floatPositionBake: photogrammetryRepresentatives.every(
            (entity) => entity.floatPositionBake
          ),
          minimumElongationRatio: photogrammetryRepresentatives.length > 0
            ? Number(Math.min(
              ...photogrammetryRepresentatives.map((entity) => entity.elongationRatio)
            ).toFixed(3))
            : 0,
          normalizedDimensions: photogrammetryRepresentatives.map((entity) => ({
            id: entity.species.id,
            dimensions: entity.normalizedDimensions
          }))
        },
        geometryRefinement: {
          algorithm: FISH_GEOMETRY_REFINEMENT.algorithm,
          iterations: FISH_GEOMETRY_REFINEMENT.iterations,
          refinedFishSpeciesCount: refinedRepresentatives.length,
          sourceTriangles: refinedRepresentatives.reduce((sum, entity) => sum + entity.sourceTriangleCount, 0),
          renderedTriangles: refinedRepresentatives.reduce((sum, entity) => sum + entity.triangleCount, 0),
          drawTriangles: refinedEntities.reduce((sum, entity) => sum + entity.triangleCount, 0),
          minimumRenderedTriangles: Math.min(...refinedRepresentatives.map((entity) => entity.triangleCount)),
          preparationMs: Number(refinedRepresentatives
            .reduce((sum, entity) => sum + entity.geometryRefinementMs, 0).toFixed(1)),
          sharedGeometryPerSpecies,
          preservesSourceUv: refinedRepresentatives.every((entity) => entity.sourceUvPreserved)
        },
        smoothedSteering: true,
        speedCoupledTailCadence: true,
        tailCadenceMultiplierRange: [0.12, 1.35],
        observedTailCadenceMultiplierRange: [
          Number(Math.min(...entities.filter((entity) => entity.species.swim)
            .map((entity) => entity.minimumObservedTailEffort)).toFixed(3)),
          Number(Math.max(...entities.filter((entity) => entity.species.swim)
            .map((entity) => entity.maximumObservedTailEffort)).toFixed(3))
        ],
        observedPectoralEffortRange: [
          Number(Math.min(...entities.filter((entity) => entity.species.swim)
            .map((entity) => entity.minimumObservedPectoralEffort)).toFixed(3)),
          Number(Math.max(...entities.filter((entity) => entity.species.swim)
            .map((entity) => entity.maximumObservedPectoralEffort)).toFixed(3))
        ],
        fixedBodyScale: true,
        ecology: {
          deterministicRouteVariants: true,
          directedSpecies: [...new Set(entities.filter((entity) => entity.ecology.commandCount > 0)
            .map((entity) => entity.species.id))],
          commandCount: entities.reduce((sum, entity) => sum + entity.ecology.commandCount, 0),
          heroRouteWriteCount: 0,
          offsetLimits: { ...ECOLOGY_OFFSET_LIMITS }
        },
        arrival: {
          progress: Number(arrival.progress.toFixed(4)),
          visibleSpeciesCount: new Set(entities.filter((entity) => {
            if (!isArrivalVisible(entity)) return false;
            const projected = entity.node.position.clone().project(camera);
            return Math.abs(projected.x) <= 0.94 && Math.abs(projected.y) <= 0.9 &&
              projected.z >= -1 && projected.z <= 1;
          }).map((entity) => entity.species.id)).size,
          heroSilhouetteVisible: Boolean(hero && isArrivalVisible(hero))
        },
        movingSpeciesCount: movingSpecies.size,
        visibleSpeciesCount: visibleSpecies.size,
        schoolDirectionPolicy: 'coherent-per-species',
        maxFishCruisePitchDegrees: Number(
          THREE.MathUtils.radToDeg(Math.atan(MAX_CRUISE_VERTICAL_SLOPE)).toFixed(1)
        ),
        tailBeatRangeHz: [
          Math.min(...SHALLOW_SPECIES.filter((species) => species.swim).map((species) => species.swim.tailBeatsPerSecond)),
          Math.max(...SHALLOW_SPECIES.filter((species) => species.swim).map((species) => species.swim.tailBeatsPerSecond))
        ],
        totalDistance: Number(entities.reduce((sum, entity) => sum + entity.distanceTravelled, 0).toFixed(3))
      };
    }
  };
}
