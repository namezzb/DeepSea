import * as THREE from 'three';
import { clone as cloneSkeleton } from 'three/addons/utils/SkeletonUtils.js';

const VISIBLE_EPSILON = 0.08;
const HERO_MODEL = './assets/models/shallow-species/caribbean-reef-shark.glb';

function clamp(value, minimum, maximum) {
  return Math.max(minimum, Math.min(maximum, value));
}

function projectedPoint(node, camera, width, height) {
  node.updateWorldMatrix(true, false);
  camera.updateMatrixWorld();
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
  node.updateWorldMatrix(true, false);
  camera.updateMatrixWorld();
  const frustum = new THREE.Frustum();
  const matrix = new THREE.Matrix4();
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
  let skinnedMeshCount = 0;
  root.traverse((child) => {
    if (!child.isSkinnedMesh) return;
    skinnedMeshCount += 1;
    child.skeleton?.bones.forEach((bone) => bones.add(bone.uuid));
  });
  return { skinnedMeshCount, jointCount: bones.size };
}

function makeAbyssalPbrMaterial(source) {
  const material = source?.isMeshStandardMaterial
    ? source.clone()
    : new THREE.MeshStandardMaterial({
      color: 0x537886,
      roughness: 0.52,
      metalness: 0
    });
  material.color.multiply(new THREE.Color(0.36, 0.5, 0.58));
  material.roughness = clamp(material.roughness || 0.52, 0.34, 0.78);
  material.metalness = clamp(material.metalness || 0, 0, 0.12);
  material.envMapIntensity = Math.min(material.envMapIntensity || 0.45, 0.42);
  material.emissive.set(0x031116);
  material.emissiveIntensity = 0.2;
  material.transparent = true;
  material.opacity = 0;
  material.depthWrite = true;
  material.side = THREE.DoubleSide;
  material.userData.abyssalBaseOpacity = 0.97;
  material.needsUpdate = true;
  return material;
}

function makeSparseLifeMaterial(color, opacity) {
  const material = new THREE.MeshPhysicalMaterial({
    color,
    emissive: 0x021116,
    emissiveIntensity: 0.08,
    roughness: 0.38,
    metalness: 0,
    clearcoat: 0.18,
    clearcoatRoughness: 0.34,
    transparent: true,
    opacity: 0,
    side: THREE.DoubleSide,
    depthWrite: true
  });
  material.userData.abyssalBaseOpacity = opacity;
  return material;
}

function setMaterialVisibility(material, progress) {
  if (material?.userData?.abyssalBaseOpacity === undefined) return;
  material.opacity = material.userData.abyssalBaseOpacity * progress;
}

async function createRiggedEditorialShark({ loader }) {
  const gltf = await loader.loadAsync(HERO_MODEL);
  const visual = cloneSkeleton(gltf.scene);
  normalizeAnimatedModel(visual);
  const materials = [];
  const intersectables = [];
  visual.traverse((child) => {
    if (!child.isMesh && !child.isSkinnedMesh) return;
    const sourceMaterials = Array.isArray(child.material) ? child.material : [child.material];
    const nextMaterials = sourceMaterials.map((source) => makeAbyssalPbrMaterial(source));
    child.material = Array.isArray(child.material) ? nextMaterials : nextMaterials[0];
    child.userData.speciesId = 'abyssal-shark-silhouette';
    child.userData.abyssalSubject = true;
    materials.push(...nextMaterials);
    intersectables.push(child);
  });
  visual.rotation.y += Math.PI * 0.1;

  const root = new THREE.Group();
  root.name = 'abyssal-stillness-rigged-editorial-shark-silhouette';
  root.add(visual);
  root.position.set(-0.64, 0.12, -3.5);
  root.scale.setScalar(2.3);
  root.userData.speciesId = 'abyssal-shark-silhouette';

  const mixer = new THREE.AnimationMixer(visual);
  const clip = gltf.animations[0] ?? null;
  if (clip) {
    const action = mixer.clipAction(clip);
    action.timeScale = 0.22;
    action.play();
  }
  return {
    root,
    visual,
    mixer,
    materials,
    intersectables,
    rig: countRig(visual),
    animationClipCount: gltf.animations.length
  };
}

function createDistantAbyssalLife() {
  const root = new THREE.Group();
  root.name = 'abyssal-stillness-distant-life';
  root.position.set(1.02, -0.1, -4.8);
  root.userData.speciesId = 'distant-abyssal-life';
  const members = [];
  const materials = [];
  const intersectables = [];
  const layout = [
    [-0.36, 0.21, 0.12, 0.72],
    [0.42, -0.18, -0.22, 0.54]
  ];
  layout.forEach((entry, index) => {
    const member = new THREE.Group();
    member.name = 'abyssal-distant-life-' + String(index + 1);
    member.position.set(entry[0], entry[1], entry[2]);
    member.scale.setScalar(entry[3]);
    member.rotation.set(index * 0.12, index === 0 ? -0.44 : 0.56, index * -0.08);
    member.userData.speciesId = 'distant-abyssal-life';
    member.userData.memberIndex = index;
    member.userData.baseY = entry[1];
    member.userData.baseRotationY = member.rotation.y;

    const bodyMaterial = makeSparseLifeMaterial(index === 0 ? 0x476b77 : 0x304f61, 0.62 - index * 0.1);
    const finMaterial = makeSparseLifeMaterial(0x668792, 0.34 - index * 0.04);
    const body = new THREE.Mesh(new THREE.CapsuleGeometry(0.16, 0.5, 7, 18), bodyMaterial);
    body.scale.set(0.82, 1.45, 0.72);
    body.rotation.z = Math.PI / 2;
    body.userData.speciesId = 'distant-abyssal-life';
    const dorsal = new THREE.Mesh(new THREE.ConeGeometry(0.12, 0.28, 5), finMaterial);
    dorsal.position.set(0.1, 0.18, 0);
    dorsal.rotation.z = -Math.PI / 2;
    dorsal.userData.speciesId = 'distant-abyssal-life';
    const tail = new THREE.Mesh(new THREE.ConeGeometry(0.14, 0.34, 4), finMaterial);
    tail.position.set(-0.42, 0, 0);
    tail.rotation.z = Math.PI / 2;
    tail.userData.speciesId = 'distant-abyssal-life';
    member.add(body, dorsal, tail);
    root.add(member);
    members.push(member);
    materials.push(bodyMaterial, finMaterial);
    intersectables.push(body, dorsal, tail);
  });
  return { root, members, materials, intersectables };
}

/**
 * 深渊静域的主角直接克隆已随包的 Caribbean reef shark 骨骼 PBR GLB，保留其
 * 皮肤、材质和动画。它在本层只被诚实标注为“鲨形剪影”的策展视觉，不是深海
 * 物种识别；另两只远处生命亦是三维策展轮廓而非伪造的物种名。
 */
export async function loadAbyssalStillnessSystem({ scene, camera, loader }) {
  const root = new THREE.Group();
  root.name = 'abyssal-stillness-system';
  root.visible = false;

  const hero = await createRiggedEditorialShark({ loader });
  const distantLife = createDistantAbyssalLife();
  const keyLight = new THREE.PointLight(0x9ab7bf, 0, 9, 2);
  keyLight.position.set(-1.2, 1.1, 1.5);
  const rimLight = new THREE.PointLight(0x3f6c80, 0, 10, 2);
  rimLight.position.set(1.8, -0.4, -2.4);
  root.add(hero.root, distantLife.root, keyLight, rimLight);
  scene.add(root);

  const subjects = new Map([
    ['abyssal-shark-silhouette', { node: hero.root, members: [hero.root] }],
    ['distant-abyssal-life', { node: distantLife.root, members: distantLife.members }]
  ]);
  const allMaterials = [...hero.materials, ...distantLife.materials];
  const intersectables = [...hero.intersectables, ...distantLife.intersectables];
  let transitionProgress = 0;
  let visibilityProgress = 0;
  let previousTime = 0;
  let ecologicalEmphasis = 0;
  let lastDirectiveId = '';

  function setTransitionProgress(nextProgress) {
    transitionProgress = clamp(nextProgress, 0, 1);
    visibilityProgress = THREE.MathUtils.smootherstep(transitionProgress, 0, 1);
    root.visible = transitionProgress > 0.001;
    allMaterials.forEach((material) => setMaterialVisibility(material, visibilityProgress));
    keyLight.intensity = 1.45 * visibilityProgress;
    rimLight.intensity = 0.82 * visibilityProgress;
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
    lastDirectiveId = directive?.directiveId ?? '';
    ecologicalEmphasis = clamp(directive?.strength ?? 0, 0, 1);
    const subject = subjects.get(directive?.speciesId);
    return {
      appliedEntityCount: subject?.members.length ?? 0,
      cameraWriteCount: 0,
      autoSelectionWriteCount: 0,
      heroRouteWriteCount: 0
    };
  }

  function update(time) {
    if (transitionProgress <= 0.001) return;
    const delta = previousTime === 0 ? 0 : Math.min(0.05, Math.max(0, time - previousTime));
    previousTime = time;
    hero.mixer.update(delta);

    const distantLift = 0.04 + ecologicalEmphasis * 0.035;
    distantLife.root.position.y = -0.1 + Math.sin(time * 0.075) * distantLift;
    distantLife.root.rotation.y = Math.sin(time * 0.045) * 0.12;
    distantLife.members.forEach((member) => {
      const phase = member.userData.memberIndex * 1.9;
      member.position.y = member.userData.baseY + Math.sin(time * 0.16 + phase) * 0.035;
      member.rotation.y = member.userData.baseRotationY + Math.sin(time * 0.12 + phase) * 0.08;
      member.children.forEach((child) => {
        if (!child.material?.userData?.abyssalBaseOpacity) return;
        const pulse = 0.84 + Math.sin(time * 0.24 + phase) * 0.05;
        child.material.opacity = child.material.userData.abyssalBaseOpacity * visibilityProgress * pulse;
      });
    });
  }

  function report() {
    return {
      speciesCount: subjects.size,
      individualCount: 1 + distantLife.members.length,
      heroSpeciesId: 'abyssal-shark-silhouette',
      renderer: 'three-rigged-pbr-glb-and-sparse-geometry-v1',
      riggedHero: {
        asset: 'models/shallow-species/caribbean-reef-shark.glb',
        skinnedMeshCount: hero.rig.skinnedMeshCount,
        jointCount: hero.rig.jointCount,
        animationClipCount: hero.animationClipCount,
        editorialBoundary: 'editorial-shark-shaped-silhouette-not-species-identification',
        sourceAssetSpeciesId: 'caribbean-reef-shark'
      },
      sparseLife: {
        speciesId: 'distant-abyssal-life',
        individualCount: distantLife.members.length,
        editorialBoundary: 'procedural-distant-life-silhouettes-not-species-identification'
      },
      forcedCameraWriteCount: 0,
      autoSelectionWriteCount: 0,
      heroRouteWriteCount: 0,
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
