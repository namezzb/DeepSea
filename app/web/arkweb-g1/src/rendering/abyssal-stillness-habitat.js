import * as THREE from 'three';

const PARTICLE_COUNT = 180;
const VISIBLE_EPSILON = 0.08;

function clamp(value, minimum, maximum) {
  return Math.max(minimum, Math.min(maximum, value));
}

function materialWithBaseOpacity(material, opacity) {
  material.transparent = true;
  material.opacity = 0;
  material.userData.abyssalBaseOpacity = opacity;
  return material;
}

function setOpacity(material, progress) {
  if (material?.userData?.abyssalBaseOpacity === undefined) return;
  const opacity = material.userData.abyssalBaseOpacity * progress;
  material.opacity = opacity;
  if (material.uniforms?.uOpacity) material.uniforms.uOpacity.value = opacity;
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

function normalizePhenomenonId(phenomenonId) {
  if (typeof phenomenonId !== 'string') return '';
  return phenomenonId.replace(/^abyssal-stillness[.:]/, '');
}

function createSlowParticles() {
  const positions = new Float32Array(PARTICLE_COUNT * 3);
  const restingPositions = new Float32Array(PARTICLE_COUNT * 3);
  const phases = new Float32Array(PARTICLE_COUNT);
  for (let index = 0; index < PARTICLE_COUNT; index += 1) {
    const offset = index * 3;
    const x = (((index * 43) % 211) / 211 - 0.5) * 17;
    const y = (((index * 79) % 193) / 193 - 0.5) * 11;
    const z = -1.5 - ((index * 61) % 227) / 227 * 18;
    positions[offset] = x;
    positions[offset + 1] = y;
    positions[offset + 2] = z;
    restingPositions[offset] = x;
    restingPositions[offset + 1] = y;
    restingPositions[offset + 2] = z;
    phases[index] = ((index * 23) % 71) / 71;
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  const material = materialWithBaseOpacity(new THREE.PointsMaterial({
    color: 0xb4c6ca,
    size: 0.023,
    sizeAttenuation: true,
    blending: THREE.NormalBlending,
    depthWrite: false,
    toneMapped: false
  }), 0.34);
  const points = new THREE.Points(geometry, material);
  points.name = 'abyssal-stillness-slow-particles';
  return { points, material, positions, restingPositions, phases };
}

function createBroadTerrain() {
  const geometry = new THREE.PlaneGeometry(34, 30, 72, 64);
  const positions = geometry.attributes.position;
  for (let index = 0; index < positions.count; index += 1) {
    const x = positions.getX(index);
    const z = positions.getY(index);
    const undulation = Math.sin(x * 0.34) * 0.22 + Math.cos(z * 0.28) * 0.19;
    const basin = -0.34 * Math.exp(-((x * x) + (z * z * 0.42)) / 74);
    const remoteRidge = Math.sin((x - z) * 0.16) * 0.14;
    positions.setZ(index, undulation + basin + remoteRidge);
  }
  positions.needsUpdate = true;
  geometry.computeVertexNormals();
  const material = materialWithBaseOpacity(new THREE.MeshStandardMaterial({
    color: 0x0d2027,
    roughness: 0.94,
    metalness: 0,
    side: THREE.DoubleSide,
    depthWrite: true
  }), 0.98);
  const terrain = new THREE.Mesh(geometry, material);
  terrain.name = 'abyssal-stillness-broad-seafloor';
  terrain.rotation.x = -Math.PI / 2;
  terrain.position.set(0, -3.05, -8.2);
  terrain.receiveShadow = false;
  return { terrain, material };
}

function createPressureRidges() {
  const root = new THREE.Group();
  root.name = 'abyssal-stillness-pressure-ridge';
  root.position.set(0.7, -2.28, -5.4);
  const pieces = [];
  const materials = [];
  const intersectables = [];
  const layout = [
    [-1.24, -0.08, -0.62, 1.42, 0.46, 0.62, -0.18],
    [-0.7, 0.08, -0.18, 1.18, 0.7, 0.54, 0.12],
    [-0.1, -0.02, 0.12, 1.78, 0.52, 0.7, -0.08],
    [0.54, 0.12, -0.12, 1.3, 0.8, 0.55, 0.16],
    [1.12, -0.11, 0.36, 1.58, 0.42, 0.68, -0.2],
    [1.64, 0.07, -0.42, 0.98, 0.62, 0.46, 0.1]
  ];
  layout.forEach((entry, index) => {
    const material = materialWithBaseOpacity(new THREE.MeshStandardMaterial({
      color: index % 2 === 0 ? 0x1b3740 : 0x142b34,
      roughness: 0.88,
      metalness: 0.02,
      side: THREE.DoubleSide,
      depthWrite: true
    }), 0.82 + (index % 2) * 0.08);
    const piece = new THREE.Mesh(new THREE.DodecahedronGeometry(0.72, 1), material);
    piece.name = 'abyssal-pressure-ridge-' + String(index + 1);
    piece.position.set(entry[0], entry[1], entry[2]);
    piece.scale.set(entry[3], entry[4], entry[5]);
    piece.rotation.set(index * 0.12, entry[6], index * -0.08);
    piece.userData.terrainSubjectIndex = index;
    root.add(piece);
    pieces.push(piece);
    materials.push(material);
    intersectables.push(piece);
  });
  return { root, pieces, materials, intersectables };
}

/**
 * 深渊静域不是一张黑图：反向深水穹顶、起伏的宽阔海底、六段压力脊、极慢
 * 海雪与低强度照明共同形成远、深、静的三维空间。它不写用户相机、不自动选物，
 * 也不把热液喷口或连续发光群体塞进这一层。
 */
export function createAbyssalStillnessHabitat({ scene, camera = null }) {
  const root = new THREE.Group();
  root.name = 'abyssal-stillness-habitat';
  root.visible = false;
  const materials = [];

  const domeMaterial = materialWithBaseOpacity(new THREE.ShaderMaterial({
    uniforms: {
      uTime: { value: 0 },
      uOpacity: { value: 0 },
      uLightShift: { value: 0 }
    },
    vertexShader: [
      'varying vec3 vPosition;',
      'void main() {',
      '  vPosition = position;',
      '  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);',
      '}'
    ].join('\n'),
    fragmentShader: [
      'uniform float uTime;',
      'uniform float uOpacity;',
      'uniform float uLightShift;',
      'varying vec3 vPosition;',
      'void main() {',
      '  float vertical = clamp((vPosition.y + 22.0) / 44.0, 0.0, 1.0);',
      '  vec3 floorDark = vec3(0.001, 0.004, 0.007);',
      '  vec3 waterDark = vec3(0.006, 0.018, 0.025);',
      '  vec3 residual = vec3(0.018, 0.043, 0.052);',
      '  vec3 color = mix(floorDark, waterDark, smoothstep(0.08, 0.68, vertical));',
      '  color = mix(color, residual, smoothstep(0.71, 1.0, vertical) * (0.28 - uLightShift * 0.1));',
      '  float current = sin(vPosition.x * 0.09 + uTime * 0.012) * 0.002;',
      '  current += cos(vPosition.z * 0.075 - uTime * 0.009) * 0.002;',
      '  gl_FragColor = vec4(color + current, uOpacity);',
      '}'
    ].join('\n'),
    side: THREE.BackSide,
    transparent: true,
    depthWrite: false,
    toneMapped: false
  }), 1);
  const dome = new THREE.Mesh(new THREE.SphereGeometry(48, 48, 30), domeMaterial);
  dome.name = 'abyssal-stillness-water-volume';
  root.add(dome);
  materials.push(domeMaterial);

  const terrain = createBroadTerrain();
  root.add(terrain.terrain);
  materials.push(terrain.material);

  const ridges = createPressureRidges();
  root.add(ridges.root);
  materials.push(...ridges.materials);

  const particles = createSlowParticles();
  const snowAnchor = new THREE.Group();
  snowAnchor.name = 'abyssal-stillness-marine-snow';
  snowAnchor.position.set(-0.08, 0.52, -6.4);
  snowAnchor.add(particles.points);
  root.add(snowAnchor);
  materials.push(particles.material);

  const hemisphere = new THREE.HemisphereLight(0x66818a, 0x071014, 0);
  hemisphere.position.set(0, 5, 0);
  const terrainLight = new THREE.DirectionalLight(0x9db2ad, 0);
  terrainLight.position.set(-2.2, 4.5, 1.8);
  root.add(hemisphere, terrainLight);
  scene.add(root);

  const phenomena = new Map([
    ['pressure-ridge', { node: ridges.root, members: ridges.pieces }],
    ['marine-snow', { node: snowAnchor, members: [particles.points] }]
  ]);
  const intersectables = [terrain.terrain, ...ridges.intersectables];
  let transitionProgress = 0;
  let visibilityProgress = 0;
  let lightShift = 0;
  let lastDirectiveId = '';

  function setTransitionProgress(nextProgress) {
    transitionProgress = clamp(nextProgress, 0, 1);
    visibilityProgress = THREE.MathUtils.smootherstep(transitionProgress, 0, 1);
    root.visible = transitionProgress > 0.001;
    materials.forEach((material) => setOpacity(material, visibilityProgress));
    hemisphere.intensity = 0.68 * visibilityProgress;
    terrainLight.intensity = 0.92 * visibilityProgress;
  }

  function representativePositionForPhenomenon(phenomenonId) {
    const phenomenon = phenomena.get(normalizePhenomenonId(phenomenonId));
    if (!phenomenon) return null;
    const position = new THREE.Vector3();
    phenomenon.node.getWorldPosition(position);
    return position;
  }

  function screenPointForPhenomenon(phenomenonId, width, height) {
    if (transitionProgress < VISIBLE_EPSILON || !camera) return null;
    const phenomenon = phenomena.get(normalizePhenomenonId(phenomenonId));
    if (!phenomenon) return null;
    return projectedPoint(phenomenon.node, camera, width, height);
  }

  function candidatesAtScreenPoint(x, y, width, height) {
    if (transitionProgress < VISIBLE_EPSILON || !camera) return [];
    const candidates = [];
    phenomena.forEach((phenomenon, phenomenonId) => {
      const point = projectedPoint(phenomenon.node, camera, width, height);
      if (!point) return;
      const distance = Math.hypot(point.x - x, point.y - y) / Math.max(width, height);
      if (distance <= 0.36) {
        candidates.push({
          phenomenonId,
          targetId: 'abyssal-stillness.' + phenomenonId,
          proximity: Number(distance.toFixed(4))
        });
      }
    });
    return candidates.sort((left, right) => left.proximity - right.proximity);
  }

  function applyEcologyDirective(directive) {
    lastDirectiveId = directive?.directiveId ?? '';
    if (directive?.kind === 'shift-light') lightShift = clamp(directive.strength, 0, 1);
    return {
      appliedEntityCount: ridges.pieces.length + 1,
      cameraWriteCount: 0,
      autoSelectionWriteCount: 0,
      heroRouteWriteCount: 0
    };
  }

  function update(time) {
    if (transitionProgress <= 0.001) return;
    domeMaterial.uniforms.uTime.value = time;
    domeMaterial.uniforms.uLightShift.value = lightShift;
    terrainLight.intensity = (0.92 - lightShift * 0.22) * visibilityProgress;
    hemisphere.intensity = (0.68 - lightShift * 0.16) * visibilityProgress;

    ridges.pieces.forEach((piece) => {
      const phase = piece.userData.terrainSubjectIndex * 0.71;
      piece.rotation.y += 0.00026 + Math.sin(time * 0.035 + phase) * 0.00014;
    });
    // `particles` 是运行时包装对象；几何挂在真实的 Points 节点上。深渊
    // 转场一开始就会调用这里，因此必须在没有任何对象选择的情况下安全更新海雪。
    const position = particles.points.geometry.attributes.position;
    for (let index = 0; index < PARTICLE_COUNT; index += 1) {
      const offset = index * 3;
      const phase = particles.phases[index];
      position.setX(index, particles.restingPositions[offset] + Math.sin(time * 0.045 + phase * 8) * 0.12);
      position.setY(index, particles.restingPositions[offset + 1] - ((time * 0.035 + phase) % 1) * 0.46);
      position.setZ(index, particles.restingPositions[offset + 2] + Math.cos(time * 0.028 + phase * 9) * 0.08);
    }
    position.needsUpdate = true;
    particles.points.rotation.y = Math.sin(time * 0.018) * 0.045;
  }

  function report() {
    return {
      terrainSubjectCount: 1 + ridges.pieces.length,
      pressureRidgeSubjectCount: ridges.pieces.length,
      marineSnowParticleCount: PARTICLE_COUNT,
      phenomenonIds: [...phenomena.keys()],
      renderer: 'three-displaced-terrain-ridges-and-slow-particles-v1',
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
    intersectables,
    setTransitionProgress,
    update,
    applyEcologyDirective,
    representativePositionForPhenomenon,
    screenPointForPhenomenon,
    candidatesAtScreenPoint,
    arrivalReport: () => ({ habitatSubjectCount: 1 + ridges.pieces.length, terrainSubjectCount: 1 + ridges.pieces.length }),
    report
  };
}
