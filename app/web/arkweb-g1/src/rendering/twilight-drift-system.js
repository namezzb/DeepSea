import * as THREE from 'three';

const VISIBLE_EPSILON = 0.08;

function clamp(value, minimum, maximum) {
  return Math.max(minimum, Math.min(maximum, value));
}

function transparentPhysicalMaterial({ color, emissive = 0x000000, opacity, roughness, transmission, thickness }) {
  const material = new THREE.MeshPhysicalMaterial({
    color,
    emissive,
    emissiveIntensity: 0.26,
    transparent: true,
    opacity: 0,
    roughness,
    metalness: 0,
    transmission,
    thickness,
    ior: 1.18,
    clearcoat: 0.22,
    clearcoatRoughness: 0.16,
    side: THREE.DoubleSide,
    depthWrite: false
  });
  material.userData.twilightBaseOpacity = opacity;
  return material;
}

function transparentBasicMaterial({ color, opacity, blending = THREE.NormalBlending }) {
  const material = new THREE.MeshBasicMaterial({
    color,
    transparent: true,
    opacity: 0,
    blending,
    depthWrite: false,
    side: THREE.DoubleSide,
    toneMapped: false
  });
  material.userData.twilightBaseOpacity = opacity;
  return material;
}

function setMaterialVisibility(material, progress) {
  if (!material || material.userData.twilightBaseOpacity === undefined) return;
  material.opacity = material.userData.twilightBaseOpacity * progress;
}

function attachSubject(mesh, speciesId) {
  mesh.userData.speciesId = speciesId;
  mesh.userData.twilightSubject = true;
  return mesh;
}

function createTentacle({ radius, length, phase, material }) {
  const curve = new THREE.CatmullRomCurve3([
    new THREE.Vector3(0, 0, 0),
    new THREE.Vector3(Math.sin(phase) * radius * 0.34, -length * 0.31, Math.cos(phase) * radius * 0.22),
    new THREE.Vector3(Math.sin(phase * 1.8) * radius * 0.68, -length * 0.7, Math.cos(phase * 1.34) * radius * 0.46),
    new THREE.Vector3(Math.sin(phase * 2.21) * radius * 0.46, -length, Math.cos(phase * 2.03) * radius * 0.7)
  ]);
  const tentacle = new THREE.Mesh(new THREE.TubeGeometry(curve, 22, radius * 0.045, 6, false), material);
  tentacle.userData.tentaclePhase = phase;
  return tentacle;
}

function createGlassSquid() {
  const root = new THREE.Group();
  root.name = 'twilight-glass-squid';
  const mantleMaterial = transparentPhysicalMaterial({
    color: 0x72d4e8,
    emissive: 0x0d3e66,
    opacity: 0.8,
    roughness: 0.18,
    transmission: 0.46,
    thickness: 0.34
  });
  const innerMaterial = transparentBasicMaterial({ color: 0xb9f9ff, opacity: 0.45, blending: THREE.AdditiveBlending });
  const darkMaterial = transparentBasicMaterial({ color: 0x071d34, opacity: 0.8 });
  const finMaterial = transparentPhysicalMaterial({
    color: 0x9feaf4,
    emissive: 0x0a3357,
    opacity: 0.48,
    roughness: 0.22,
    transmission: 0.36,
    thickness: 0.12
  });
  const mantle = attachSubject(new THREE.Mesh(new THREE.SphereGeometry(0.78, 36, 26), mantleMaterial), 'glass-squid');
  mantle.scale.set(0.62, 1.12, 0.62);
  mantle.rotation.z = 0.04;
  root.add(mantle);
  const inner = new THREE.Mesh(new THREE.SphereGeometry(0.32, 22, 16), innerMaterial);
  inner.scale.set(0.72, 1.48, 0.6);
  inner.position.y = 0.12;
  root.add(inner);
  const collar = new THREE.Mesh(new THREE.TorusGeometry(0.39, 0.035, 10, 32), finMaterial);
  collar.rotation.x = Math.PI / 2;
  collar.position.y = -0.52;
  root.add(collar);
  const finGeometry = new THREE.SphereGeometry(0.45, 26, 14, 0, Math.PI, 0, Math.PI / 2);
  [-1, 1].forEach((side) => {
    const fin = new THREE.Mesh(finGeometry, finMaterial);
    fin.scale.set(0.78, 0.36, 0.24);
    fin.position.set(side * 0.42, -0.1, 0.02);
    fin.rotation.z = side * 0.24;
    fin.userData.finSide = side;
    root.add(fin);
  });
  [-1, 1].forEach((side) => {
    const eye = new THREE.Mesh(new THREE.SphereGeometry(0.07, 16, 10), darkMaterial);
    eye.position.set(side * 0.19, 0.18, 0.47);
    root.add(eye);
  });
  const tentacles = [];
  for (let index = 0; index < 8; index += 1) {
    const tentacle = createTentacle({
      radius: 0.58,
      length: 1.6 + (index % 3) * 0.16,
      phase: (Math.PI * 2 * index) / 8,
      material: finMaterial
    });
    tentacle.position.y = -0.55;
    root.add(tentacle);
    tentacles.push(tentacle);
  }
  root.userData = {
    speciesId: 'glass-squid',
    mantle,
    inner,
    tentacles,
    fins: root.children.filter((child) => child.userData.finSide !== undefined),
    basePosition: new THREE.Vector3(-0.42, 0.06, -1.9),
    routeOffset: 0,
    presentationBoost: 0
  };
  root.position.copy(root.userData.basePosition);
  return { root, mantle, materials: [mantleMaterial, innerMaterial, darkMaterial, finMaterial] };
}

function createSalpChain() {
  const root = new THREE.Group();
  root.name = 'twilight-salp-chain';
  const bodyMaterial = transparentPhysicalMaterial({
    color: 0x8bd6d7,
    emissive: 0x154c61,
    opacity: 0.5,
    roughness: 0.26,
    transmission: 0.38,
    thickness: 0.16
  });
  const coreMaterial = transparentBasicMaterial({ color: 0xf0cf94, opacity: 0.22, blending: THREE.AdditiveBlending });
  const members = [];
  for (let index = 0; index < 9; index += 1) {
    const member = attachSubject(new THREE.Group(), 'salp-chain');
    const body = new THREE.Mesh(new THREE.CapsuleGeometry(0.16, 0.35, 8, 18), bodyMaterial);
    body.scale.set(0.84, 1, 0.84);
    const core = new THREE.Mesh(new THREE.TorusGeometry(0.115, 0.018, 8, 18), coreMaterial);
    core.rotation.x = Math.PI / 2;
    core.position.y = -0.02;
    member.add(body, core);
    member.position.set((index - 4) * 0.29, Math.sin(index * 0.78) * 0.18, Math.cos(index * 0.71) * 0.18);
    member.rotation.z = Math.sin(index * 0.92) * 0.28;
    member.userData.memberIndex = index;
    member.userData.baseY = member.position.y;
    root.add(member);
    members.push(member);
  }
  root.userData = {
    speciesId: 'salp-chain',
    members,
    basePosition: new THREE.Vector3(1.16, -0.3, -2.85),
    routeOffset: 0,
    presentationBoost: 0
  };
  root.position.copy(root.userData.basePosition);
  return { root, members, materials: [bodyMaterial, coreMaterial] };
}

function createHyperiidDrift() {
  const root = new THREE.Group();
  const bodyMaterial = transparentPhysicalMaterial({
    color: 0xa8dce6,
    emissive: 0x0d364e,
    opacity: 0.31,
    roughness: 0.34,
    transmission: 0.2,
    thickness: 0.09
  });
  const eyeMaterial = transparentBasicMaterial({ color: 0x12233f, opacity: 0.58 });
  const members = [];
  for (let index = 0; index < 7; index += 1) {
    const member = attachSubject(new THREE.Group(), 'hyperiid-drift');
    const body = new THREE.Mesh(new THREE.IcosahedronGeometry(0.115, 2), bodyMaterial);
    body.scale.set(0.52, 1.82, 0.52);
    const eye = new THREE.Mesh(new THREE.SphereGeometry(0.03, 10, 8), eyeMaterial);
    eye.position.z = 0.1;
    member.add(body, eye);
    member.position.set(
      (index % 3 - 1) * 0.52 + (index === 6 ? 0.3 : 0),
      (Math.floor(index / 3) - 1) * 0.45,
      (index % 2) * 0.35
    );
    member.userData.memberIndex = index;
    root.add(member);
    members.push(member);
  }
  root.userData = {
    speciesId: 'hyperiid-drift',
    members,
    basePosition: new THREE.Vector3(-1.46, 0.64, -3.6),
    routeOffset: 0
  };
  root.position.copy(root.userData.basePosition);
  return { root, members, materials: [bodyMaterial, eyeMaterial] };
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

/**
 * 暮光带的可观察生命系统。所有实体都有真实体积、材质与独立运动；可见性计数
 * 使用当前相机视锥，而不是用 UI 文案冒充生物已进入画面。
 */
export function createTwilightDriftSystem({ scene, camera }) {
  const root = new THREE.Group();
  root.name = 'twilight-drift-system';
  root.visible = false;
  const glassSquid = createGlassSquid();
  const salpChain = createSalpChain();
  const hyperiids = createHyperiidDrift();
  root.add(glassSquid.root, salpChain.root, hyperiids.root);
  scene.add(root);
  const allMaterials = [...glassSquid.materials, ...salpChain.materials, ...hyperiids.materials];
  const subjects = new Map([
    ['glass-squid', { node: glassSquid.root, members: [glassSquid.mantle] }],
    ['salp-chain', { node: salpChain.root, members: salpChain.members }],
    ['hyperiid-drift', { node: hyperiids.root, members: hyperiids.members }]
  ]);
  const intersectables = [glassSquid.mantle, ...salpChain.members, ...hyperiids.members];
  let transitionProgress = 0;
  let lastDirectiveId = '';
  let routeSeed = 0;

  function setTransitionProgress(nextProgress) {
    transitionProgress = clamp(nextProgress, 0, 1);
    root.visible = transitionProgress > 0.001;
    const eased = THREE.MathUtils.smootherstep(transitionProgress, 0, 1);
    allMaterials.forEach((material) => setMaterialVisibility(material, eased));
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
      subject.node.userData.routeOffset = directive.strength * 0.28;
    }
    if (directive.kind === 'vary-routes') {
      subject.node.userData.routeOffset = ((directive.variantSeed % 13) - 6) * 0.035;
    }
    return { appliedEntityCount: subject.members.length, heroRouteWriteCount: 0 };
  }

  function update(time) {
    if (transitionProgress <= 0.001) return;
    const hero = glassSquid.root;
    const heroBase = hero.userData.basePosition;
    const heroBoost = hero.userData.presentationBoost || 0;
    hero.position.set(
      heroBase.x + Math.sin(time * 0.17 + routeSeed * 0.01) * (0.38 + heroBoost * 0.21) + hero.userData.routeOffset,
      heroBase.y + Math.sin(time * 0.51) * 0.16,
      heroBase.z + Math.cos(time * 0.22) * 0.22 - heroBoost * 0.44
    );
    hero.rotation.set(Math.sin(time * 0.24) * 0.08, Math.sin(time * 0.18) * 0.42, Math.sin(time * 0.32) * 0.06);
    hero.userData.tentacles.forEach((tentacle) => {
      tentacle.rotation.z = Math.sin(time * 1.23 + tentacle.userData.tentaclePhase) * 0.21;
      tentacle.rotation.x = Math.cos(time * 0.87 + tentacle.userData.tentaclePhase) * 0.11;
    });
    hero.userData.fins.forEach((fin) => {
      fin.rotation.y = Math.sin(time * 1.44 + fin.userData.finSide) * 0.28;
    });
    glassSquid.root.userData.inner.scale.y = 1.42 + Math.sin(time * 1.05) * 0.08;

    const salp = salpChain.root;
    const salpBase = salp.userData.basePosition;
    const salpBoost = salp.userData.presentationBoost || 0;
    salp.position.set(
      salpBase.x + Math.sin(time * 0.13 + routeSeed * 0.008) * 0.5 + salp.userData.routeOffset,
      salpBase.y + Math.cos(time * 0.19) * 0.26,
      salpBase.z + Math.sin(time * 0.16) * 0.34 - salpBoost * 0.3
    );
    salp.rotation.set(Math.sin(time * 0.17) * 0.08, Math.sin(time * 0.11) * 0.2, Math.cos(time * 0.14) * 0.11);
    salp.userData.members.forEach((member) => {
      member.rotation.y = Math.sin(time * 0.74 + member.userData.memberIndex * 0.62) * 0.22;
      member.position.y = member.userData.baseY + Math.sin(time * 0.88 + member.userData.memberIndex) * 0.025;
    });

    const drift = hyperiids.root;
    const driftBase = drift.userData.basePosition;
    drift.position.set(
      driftBase.x + Math.cos(time * 0.1) * 0.34 + drift.userData.routeOffset,
      driftBase.y + Math.sin(time * 0.14) * 0.2,
      driftBase.z + Math.cos(time * 0.08) * 0.18
    );
    drift.userData.members.forEach((member) => {
      member.rotation.z = Math.sin(time * 0.58 + member.userData.memberIndex) * 0.18;
      member.rotation.y = Math.cos(time * 0.44 + member.userData.memberIndex) * 0.28;
    });
  }

  function report() {
    return {
      speciesCount: subjects.size,
      individualCount: 1 + salpChain.members.length + hyperiids.members.length,
      heroSpeciesId: 'glass-squid',
      transparentLifeforms: ['glass-squid', 'salp-chain', 'hyperiid-drift'],
      renderer: 'three-geometry-physical-material-v1',
      lastDirectiveId,
      transitionProgress: Number(transitionProgress.toFixed(3))
    };
  }

  setTransitionProgress(0);
  return {
    root,
    hero: { node: glassSquid.root },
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
