import * as THREE from 'three';
import { clone as cloneSkeleton } from 'three/addons/utils/SkeletonUtils.js';

const VISIBLE_EPSILON = 0.08;
const HERO_MODEL = './assets/models/shallow-species/common-cuttlefish.glb';
const HERO_ALBEDO = './assets/models/shallow-species/common-cuttlefish-base.webp';

function clamp(value, minimum, maximum) {
  return Math.max(minimum, Math.min(maximum, value));
}

function setMaterialVisibility(material, progress) {
  if (material.userData.midnightBaseOpacity === undefined) return;
  material.opacity = material.userData.midnightBaseOpacity * progress;
  material.emissiveIntensity = material.userData.midnightBaseEmission * (0.42 + progress * 0.58);
}

function projectedPoint(node, camera, width, height) {
  const point = new THREE.Vector3();
  node.getWorldPosition(point);
  point.project(camera);
  if (point.z < -1 || point.z > 1) return null;
  return {
    x: (point.x * 0.5 + 0.5) * width,
    y: (-point.y * 0.5 + 0.5) * height,
    depth: point.z
  };
}

function isVisibleInCamera(node, camera) {
  const frustum = new THREE.Frustum();
  const matrix = new THREE.Matrix4();
  camera.updateMatrixWorld();
  matrix.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse);
  frustum.setFromProjectionMatrix(matrix);
  const point = new THREE.Vector3();
  node.getWorldPosition(point);
  return frustum.containsPoint(point);
}

function normalizeAnimatedModel(root) {
  root.updateMatrixWorld(true);
  const sourceBox = new THREE.Box3().setFromObject(root);
  const sourceSize = sourceBox.getSize(new THREE.Vector3());
  const longest = Math.max(sourceSize.x, sourceSize.y, sourceSize.z, 0.001);
  root.scale.setScalar(1 / longest);
  if (sourceSize.z >= sourceSize.x && sourceSize.z >= sourceSize.y) root.rotation.y = Math.PI / 2;
  if (sourceSize.y >= sourceSize.x && sourceSize.y >= sourceSize.z) root.rotation.z = Math.PI / 2;
  root.updateMatrixWorld(true);
  const centered = new THREE.Box3().setFromObject(root).getCenter(new THREE.Vector3());
  root.position.sub(centered);
  root.updateMatrixWorld(true);
}

function countRig(root) {
  const bones = new Set();
  let meshes = 0;
  root.traverse((child) => {
    if (child.isSkinnedMesh) {
      meshes += 1;
      child.skeleton?.bones.forEach((bone) => bones.add(bone.uuid));
    }
  });
  return { skinnedMeshCount: meshes, jointCount: bones.size };
}

function makeHeroMaterial(source, texture) {
  const material = source?.isMeshStandardMaterial ? source.clone() : new THREE.MeshStandardMaterial();
  material.map = texture;
  material.color.set(0x294151);
  material.roughness = 0.44;
  material.metalness = 0;
  material.envMapIntensity = 0.42;
  material.emissive.set(0x0b283a);
  material.emissiveIntensity = 0.72;
  material.transparent = true;
  material.opacity = 0;
  material.depthWrite = true;
  material.side = THREE.DoubleSide;
  material.userData.midnightBaseOpacity = 0.98;
  material.userData.midnightBaseEmission = 0.72;
  material.needsUpdate = true;
  return material;
}

async function createRiggedCephalopod({ loader, textureLoader }) {
  const [gltf, texture] = await Promise.all([
    loader.loadAsync(HERO_MODEL),
    textureLoader.loadAsync(HERO_ALBEDO)
  ]);
  texture.flipY = false;
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.anisotropy = 4;
  const visual = cloneSkeleton(gltf.scene);
  normalizeAnimatedModel(visual);
  const materials = [];
  const intersectables = [];
  visual.traverse((child) => {
    if (!child.isMesh && !child.isSkinnedMesh) return;
    const sourceMaterials = Array.isArray(child.material) ? child.material : [child.material];
    const nextMaterials = sourceMaterials.map((source) => makeHeroMaterial(source, texture));
    child.material = Array.isArray(child.material) ? nextMaterials : nextMaterials[0];
    child.userData.speciesId = 'deepwater-cephalopod';
    child.userData.midnightSubject = true;
    materials.push(...nextMaterials);
    intersectables.push(child);
  });
  const root = new THREE.Group();
  root.name = 'midnight-flow-rigged-cephalopod';
  root.add(visual);
  root.position.set(-0.52, 0.1, -2.7);
  root.userData.basePosition = root.position.clone();
  root.userData.routeOffset = 0;
  root.userData.presentationBoost = 0;
  const mixer = new THREE.AnimationMixer(visual);
  const clip = gltf.animations[0] ?? null;
  if (clip) {
    const action = mixer.clipAction(clip);
    action.timeScale = 0.66;
    action.play();
  }
  const rig = countRig(visual);
  return { root, visual, mixer, materials, intersectables, rig, animationClipCount: gltf.animations.length };
}

function glowMaterial(color, opacity, size = 1) {
  const material = new THREE.MeshBasicMaterial({
    color,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    toneMapped: false,
    side: THREE.DoubleSide
  });
  material.userData.midnightBaseOpacity = opacity;
  material.userData.midnightBaseEmission = size;
  return material;
}

function createLuminousDrift() {
  const root = new THREE.Group();
  root.name = 'midnight-flow-luminous-drift';
  root.position.set(0.94, -0.26, -3.6);
  root.userData.basePosition = root.position.clone();
  root.userData.routeOffset = 0;
  root.userData.presentationBoost = 0;
  const members = [];
  const materials = [];
  const intersectables = [];
  const layout = [
    [-0.78, 0.42, 0.26], [-0.44, 0.14, -0.08], [-0.1, -0.19, 0.16],
    [0.23, 0.2, -0.18], [0.57, -0.12, 0.09], [0.83, 0.31, -0.1], [0.42, 0.53, 0.18]
  ];
  layout.forEach((position, index) => {
    const member = new THREE.Group();
    member.name = `midnight-luminous-drift-${index + 1}`;
    member.position.set(position[0], position[1], position[2]);
    member.userData.speciesId = 'luminous-drift';
    member.userData.memberIndex = index;
    member.userData.baseY = position[1];
    const coreMaterial = glowMaterial(index % 2 === 0 ? 0x9eeeff : 0x6bb3ff, 0.46 + (index % 3) * 0.06, 1);
    const haloMaterial = glowMaterial(0x2c8fb4, 0.16 + (index % 2) * 0.04, 0.4);
    const core = new THREE.Mesh(new THREE.SphereGeometry(0.075 + (index % 3) * 0.012, 18, 12), coreMaterial);
    const halo = new THREE.Mesh(new THREE.TorusGeometry(0.15 + (index % 3) * 0.02, 0.009, 8, 30), haloMaterial);
    halo.rotation.x = Math.PI / 2 + index * 0.17;
    core.userData.speciesId = 'luminous-drift';
    halo.userData.speciesId = 'luminous-drift';
    member.add(core, halo);
    root.add(member);
    members.push(member);
    materials.push(coreMaterial, haloMaterial);
    intersectables.push(core, halo);
  });
  return { root, members, materials, intersectables };
}

/**
 * 午夜主角复用已随包、已验证的骨骼 PBR GLB，而不是将一张贴图贴进暗场；群体
 * 与光点则是独立三维网格。物种标签明确保留为策展化头足类轮廓，避免把浅海
 * 原始模型误称为某一未建模核验的深海物种。
 */
export async function loadMidnightFlowSystem({ scene, camera, loader }) {
  const root = new THREE.Group();
  root.name = 'midnight-flow-system';
  root.visible = false;
  const textureLoader = new THREE.TextureLoader();
  const hero = await createRiggedCephalopod({ loader, textureLoader });
  const luminousDrift = createLuminousDrift();
  const keyLight = new THREE.PointLight(0x75c8ff, 0, 8, 2.1);
  keyLight.position.set(-0.8, 0.8, 1.2);
  const rimLight = new THREE.PointLight(0x3d83b8, 0, 7, 2.4);
  rimLight.position.set(1.2, -0.4, -1.8);
  root.add(hero.root, luminousDrift.root, keyLight, rimLight);
  scene.add(root);
  const allMaterials = [...hero.materials, ...luminousDrift.materials];
  const subjects = new Map([
    ['deepwater-cephalopod', { node: hero.root, members: [hero.root] }],
    ['luminous-drift', { node: luminousDrift.root, members: luminousDrift.members }]
  ]);
  const intersectables = [...hero.intersectables, ...luminousDrift.intersectables];
  let transitionProgress = 0;
  let routeSeed = 0;
  let lastDirectiveId = '';
  let previousTime = 0;

  function setTransitionProgress(nextProgress) {
    transitionProgress = clamp(nextProgress, 0, 1);
    root.visible = transitionProgress > 0.001;
    const eased = THREE.MathUtils.smootherstep(transitionProgress, 0, 1);
    allMaterials.forEach((material) => setMaterialVisibility(material, eased));
    keyLight.intensity = 1.7 * eased;
    rimLight.intensity = 1.05 * eased;
  }

  function visibleCountForSpecies(speciesId) {
    if (transitionProgress < VISIBLE_EPSILON) return 0;
    const subject = subjects.get(speciesId);
    if (!subject) return 0;
    return subject.members.filter((member) => isVisibleInCamera(member, camera)).length;
  }

  function representativePositionForSpecies(speciesId) {
    const subject = subjects.get(speciesId);
    if (!subject) return null;
    const position = new THREE.Vector3();
    subject.node.getWorldPosition(position);
    return position;
  }

  function screenPointForSpecies(speciesId, width, height) {
    const subject = subjects.get(speciesId);
    if (!subject || transitionProgress < VISIBLE_EPSILON) return null;
    return projectedPoint(subject.node, camera, width, height);
  }

  function candidatesAtScreenPoint(x, y, width, height) {
    if (transitionProgress < VISIBLE_EPSILON) return [];
    const candidates = [];
    subjects.forEach((subject, speciesId) => {
      const point = projectedPoint(subject.node, camera, width, height);
      if (!point) return;
      const distance = Math.hypot(point.x - x, point.y - y) / Math.max(width, height);
      if (distance <= 0.34) candidates.push({ speciesId, proximity: Number(distance.toFixed(4)) });
    });
    return candidates.sort((left, right) => left.proximity - right.proximity);
  }

  function applyEcologyDirective(directive) {
    lastDirectiveId = directive.directiveId;
    routeSeed = directive.variantSeed;
    const subject = subjects.get(directive.speciesId);
    if (!subject) return { appliedEntityCount: 0, heroRouteWriteCount: 0 };
    if (directive.kind === 'present-nearby-life') {
      subject.node.userData.presentationBoost = clamp(directive.strength, 0, 1);
    }
    if (directive.kind === 'limited-attention-avoidance') {
      subject.node.userData.routeOffset = directive.strength * 0.2;
    }
    if (directive.kind === 'vary-routes') {
      subject.node.userData.routeOffset = ((directive.variantSeed % 11) - 5) * 0.026;
    }
    return { appliedEntityCount: subject.members.length, heroRouteWriteCount: 0 };
  }

  function update(time) {
    if (transitionProgress <= 0.001) return;
    const delta = previousTime === 0 ? 0 : Math.min(0.05, Math.max(0, time - previousTime));
    previousTime = time;
    hero.mixer.update(delta);
    const heroBase = hero.root.userData.basePosition;
    const heroBoost = hero.root.userData.presentationBoost || 0;
    hero.root.position.set(
      heroBase.x + Math.sin(time * 0.13 + routeSeed * 0.011) * (0.32 + heroBoost * 0.16) + hero.root.userData.routeOffset,
      heroBase.y + Math.sin(time * 0.42) * 0.12,
      heroBase.z + Math.cos(time * 0.16) * 0.19 - heroBoost * 0.28
    );
    hero.root.rotation.set(Math.sin(time * 0.17) * 0.04, -0.28 + Math.sin(time * 0.12) * 0.22, Math.sin(time * 0.23) * 0.05);

    const driftBase = luminousDrift.root.userData.basePosition;
    const driftBoost = luminousDrift.root.userData.presentationBoost || 0;
    luminousDrift.root.position.set(
      driftBase.x + Math.sin(time * 0.09 + routeSeed * 0.008) * 0.28 + luminousDrift.root.userData.routeOffset,
      driftBase.y + Math.cos(time * 0.15) * 0.16,
      driftBase.z + Math.sin(time * 0.11) * 0.16 - driftBoost * 0.18
    );
    luminousDrift.members.forEach((member) => {
      const index = member.userData.memberIndex;
      member.position.y = member.userData.baseY + Math.sin(time * (0.55 + index * 0.03) + index) * 0.055;
      member.rotation.y = Math.sin(time * 0.4 + index) * 0.42;
      member.children.forEach((child, childIndex) => {
        if (child.material?.userData?.midnightBaseOpacity !== undefined) {
          const pulse = 0.68 + Math.sin(time * (0.75 + index * 0.05) + index * 0.92 + childIndex) * 0.22;
          child.material.opacity = child.material.userData.midnightBaseOpacity * transitionProgress * pulse;
        }
      });
    });
  }

  function report() {
    return {
      speciesCount: subjects.size,
      individualCount: 1 + luminousDrift.members.length,
      heroSpeciesId: 'deepwater-cephalopod',
      renderer: 'three-rigged-pbr-glb-and-geometry-v1',
      riggedHero: {
        asset: 'models/shallow-species/common-cuttlefish.glb',
        skinnedMeshCount: hero.rig.skinnedMeshCount,
        jointCount: hero.rig.jointCount,
        animationClipCount: hero.animationClipCount,
        editorialBoundary: 'deepwater-cephalopod-silhouette-not-species-identification'
      },
      lastDirectiveId,
      transitionProgress: Number(transitionProgress.toFixed(3))
    };
  }

  setTransitionProgress(0);
  return {
    root,
    hero: { node: hero.root },
    intersectables,
    setTransitionProgress,
    update,
    visibleCountForSpecies,
    representativePositionForSpecies,
    screenPointForSpecies,
    candidatesAtScreenPoint,
    applyEcologyDirective,
    report
  };
}
