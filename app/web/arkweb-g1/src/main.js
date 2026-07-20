import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { KTX2Loader } from 'three/addons/loaders/KTX2Loader.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import './style.css';

const CHECK_KEYS = ['webgl2', 'glb', 'ktx2', 'bridge', 'nativeProbe'];
const pageParams = new URLSearchParams(window.location.search);
const DIRECTION_PLATES = Object.freeze({
  photoreal: {
    variant: 'generated-photoreal-v1',
    path: './assets/visuals/shallows-photoreal-v1.webp',
    description: '项目自产高分辨率写实浅海导演底板'
  },
  design: {
    variant: 'design-reference',
    path: './assets/visuals/shallows-direction-plate.png',
    description: '项目自产 2.5D 默认导演底板'
  },
  seafan: {
    variant: 'nps-seafan-photo',
    path: './assets/visuals/nps-seafan-1800.webp',
    description: 'NPS 公共领域真实海扇摄影底板'
  }
});
const requestedPlate = pageParams.get('plate');
const directionPlate = requestedPlate && Object.hasOwn(DIRECTION_PLATES, requestedPlate)
  ? DIRECTION_PLATES[requestedPlate]
  : DIRECTION_PLATES.photoreal;
const state = {
  startedAt: Date.now(),
  checks: Object.fromEntries(CHECK_KEYS.map((key) => [key, 'pending'])),
  details: {},
  selectionCount: 0,
  nativeProbeCount: 0,
  lifecycle: 'initial',
  g1Ready: false,
  events: []
};

const nativeAckWaiters = new Map();
const summary = document.querySelector('#gate-summary');
const detail = document.querySelector('#gate-detail');
const fpsBadge = document.querySelector('#fps-badge');
const hotspot = document.querySelector('#fish-hotspot');
const gestureCopy = document.querySelector('.gesture-copy');
const observationCard = document.querySelector('#observation-card');
const cardClose = document.querySelector('#card-close');
const canvas = document.querySelector('#ocean-canvas');
const reefPlate = document.querySelector('.reef-plate');
const shallowsRoot = document.querySelector('#shallows-root');

let renderer;
let scene;
let camera;
let school;
let schoolMaterial;
let heroFish;
let heroMaterial;
let heroCoral;
let particles;
let rayMaterials = [];
let pointerPulse = 0;
let closeCardTimer;

function waitForNativeAck(requestId, timeoutMs = 3000) {
  return new Promise((resolve, reject) => {
    const timer = window.setTimeout(() => {
      nativeAckWaiters.delete(requestId);
      reject(new Error(`ArkTS 回执超时：${requestId}`));
    }, timeoutMs);
    nativeAckWaiters.set(requestId, {
      resolve: (response) => {
        window.clearTimeout(timer);
        nativeAckWaiters.delete(requestId);
        resolve(response);
      }
    });
  });
}

function serializeError(error) {
  return error instanceof Error ? `${error.name}: ${error.message}` : String(error);
}

function addEvent(type, payload = {}) {
  state.events.push({ type, at: Date.now(), payload });
  if (state.events.length > 30) state.events.shift();
}

function setCheck(key, value, message) {
  state.checks[key] = value;
  const item = document.querySelector(`[data-check="${key}"]`);
  if (item) item.dataset.state = value;
  if (message) {
    state.details[key] = message;
    detail.textContent = message;
  }
  updateSummary();
}

function updateSummary() {
  const values = Object.values(state.checks);
  if (values.includes('failed')) {
    summary.textContent = 'G0 未通过 · 查看真机日志';
  } else if (values.every((value) => value === 'passed') && state.g1Ready) {
    summary.textContent = 'G0 载荷全部通过 · G1 黄金切片已就绪';
  } else {
    summary.textContent = '正在验证离线三维链路';
  }
}

function snapshot() {
  return {
    gate: 'F-003/G1',
    protocol: window.location.protocol,
    href: window.location.href,
    elapsedMs: Date.now() - state.startedAt,
    checks: { ...state.checks },
    details: { ...state.details },
    g1Ready: state.g1Ready,
    selectionCount: state.selectionCount,
    nativeProbeCount: state.nativeProbeCount,
    lifecycle: state.lifecycle,
    rendering: {
      realtimeHeroFish: Boolean(heroFish),
      pbrCorals: Number(Boolean(heroCoral)),
      instancedFish: school?.count ?? 0,
      directionPlate: directionPlate.variant
    },
    events: [...state.events]
  };
}

function publishReport(reason) {
  const report = { reason, ...snapshot() };
  console.info(`[DEEPSEA_G1] ${JSON.stringify(report)}`);
  return report;
}

if (pageParams.has('bridgeStub')) {
  let sequence = 0;
  window.deepSeaNative = {
    reportEvent: (payload) => JSON.stringify({ accepted: true, payload }),
    handshake: (payload) => {
      const response = { sequence: ++sequence, request: payload, source: 'ArkTS' };
      queueMicrotask(() => window.deepSeaGate.nativeAck(response));
    }
  };
}

function makeSeededRandom(seed) {
  let value = seed >>> 0;
  return () => {
    value = (value * 1664525 + 1013904223) >>> 0;
    return value / 4294967296;
  };
}

function initRenderer() {
  setCheck('webgl2', 'running', '正在创建 WebGL2 上下文');
  renderer = new THREE.WebGLRenderer({
    canvas,
    antialias: true,
    alpha: true,
    premultipliedAlpha: true,
    powerPreference: 'high-performance'
  });
  const gl = renderer.getContext();
  const isWebGL2 = typeof WebGL2RenderingContext !== 'undefined' && gl instanceof WebGL2RenderingContext;
  if (!isWebGL2) throw new Error(`需要 WebGL2，实际上下文为 ${gl?.constructor?.name ?? 'unknown'}`);

  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.55));
  renderer.setSize(window.innerWidth, window.innerHeight, false);
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.02;

  const debugInfo = gl.getExtension('WEBGL_debug_renderer_info');
  const gpu = debugInfo ? gl.getParameter(debugInfo.UNMASKED_RENDERER_WEBGL) : 'masked';
  state.details.webgl2 = `${gl.getParameter(gl.VERSION)} · ${gpu}`;
  setCheck('webgl2', 'passed', state.details.webgl2);
  addEvent('webgl2-ready', { gpu });

  scene = new THREE.Scene();
  scene.fog = new THREE.FogExp2(0x062446, 0.068);
  camera = new THREE.PerspectiveCamera(42, window.innerWidth / window.innerHeight, 0.1, 60);
  camera.position.set(0, 0.25, 8);
  camera.lookAt(0, -0.25, 0);

  const pmrem = new THREE.PMREMGenerator(renderer);
  scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
  pmrem.dispose();

  scene.add(new THREE.HemisphereLight(0xa9ecff, 0x020713, 1.75));
  const sunlight = new THREE.DirectionalLight(0xc8f5ff, 3.8);
  sunlight.position.set(-2.8, 7.5, 5);
  scene.add(sunlight);
  const coralBounce = new THREE.PointLight(0xff8e63, 7.5, 9, 2);
  coralBounce.position.set(1.2, -1.2, 2.3);
  scene.add(coralBounce);

  createLightRays();
  createParticles();
}

function createLightRays() {
  const rayVertex = /* glsl */`
    varying vec2 vUv;
    void main() {
      vUv = uv;
      gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
    }
  `;
  const rayFragment = /* glsl */`
    uniform float uTime;
    uniform float uOpacity;
    varying vec2 vUv;
    float hash(vec2 p) {
      return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
    }
    void main() {
      float edge = smoothstep(0.0, .42, vUv.x) * smoothstep(0.0, .42, 1.0 - vUv.x);
      float taper = smoothstep(0.0, .18, vUv.y) * (1.0 - smoothstep(.72, 1.0, vUv.y));
      float grain = .72 + hash(floor(vUv * vec2(13.0, 47.0) + uTime * .08)) * .28;
      gl_FragColor = vec4(.45, .86, 1.0, edge * taper * grain * uOpacity);
    }
  `;
  const rays = [
    { x: -0.82, y: 1.9, w: 0.72, h: 7.5, z: -1.3, r: -0.16, o: 0.095 },
    { x: -0.18, y: 2.1, w: 0.48, h: 7.8, z: -1.1, r: -0.07, o: 0.075 },
    { x: 0.5, y: 2.0, w: 0.62, h: 7.2, z: -1.5, r: 0.12, o: 0.06 }
  ];
  rays.forEach((ray) => {
    const material = new THREE.ShaderMaterial({
      uniforms: { uTime: { value: 0 }, uOpacity: { value: ray.o } },
      vertexShader: rayVertex,
      fragmentShader: rayFragment,
      transparent: true,
      depthWrite: false,
      blending: THREE.AdditiveBlending,
      side: THREE.DoubleSide
    });
    const mesh = new THREE.Mesh(new THREE.PlaneGeometry(ray.w, ray.h), material);
    mesh.position.set(ray.x, ray.y, ray.z);
    mesh.rotation.z = ray.r;
    scene.add(mesh);
    rayMaterials.push(material);
  });
}

function createParticles() {
  const count = 360;
  const random = makeSeededRandom(8617);
  const positions = new Float32Array(count * 3);
  for (let index = 0; index < count; index += 1) {
    positions[index * 3] = (random() - 0.5) * 4.5;
    positions[index * 3 + 1] = (random() - 0.5) * 8.2;
    positions[index * 3 + 2] = random() * 4 - 1.5;
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  const material = new THREE.PointsMaterial({
    color: 0xa9f1ff,
    size: 0.018,
    transparent: true,
    opacity: 0.42,
    depthWrite: false,
    blending: THREE.AdditiveBlending
  });
  particles = new THREE.Points(geometry, material);
  scene.add(particles);
}

function firstMesh(root) {
  let source;
  root.traverse((child) => {
    if (!source && child.isMesh) source = child;
  });
  return source;
}

function countPbrCoralMeshes(root) {
  let count = 0;
  root.traverse((child) => {
    if (child.isMesh && child.material?.map && child.material?.normalMap && child.material?.aoMap) count += 1;
  });
  return count;
}

function normalizeFishGeometry(sourceGeometry) {
  const geometry = sourceGeometry.clone();
  geometry.computeBoundingBox();
  const size = new THREE.Vector3();
  const center = new THREE.Vector3();
  geometry.boundingBox.getSize(size);
  geometry.boundingBox.getCenter(center);
  geometry.translate(-center.x, -center.y, -center.z);
  const longest = Math.max(size.x, size.y, size.z);
  geometry.scale(1 / longest, 1 / longest, 1 / longest);
  if (size.z >= size.x && size.z >= size.y) geometry.rotateY(Math.PI / 2);
  if (size.y >= size.x && size.y >= size.z) geometry.rotateZ(Math.PI / 2);
  geometry.computeVertexNormals();
  return geometry;
}

function makeDeformingFishMaterial(sourceMaterial, mode) {
  const material = sourceMaterial.clone();
  material.roughness = mode === 'hero' ? 0.7 : 0.64;
  material.metalness = mode === 'hero' ? 0.01 : 0;
  material.emissive = new THREE.Color(mode === 'hero' ? 0x02090b : 0x081217);
  material.emissiveIntensity = mode === 'hero' ? 0.035 : 0.15;
  material.envMapIntensity = mode === 'hero' ? 0.38 : 0.36;
  material.transparent = mode !== 'hero';
  material.opacity = mode === 'hero' ? 1 : 0.82;
  material.depthWrite = mode === 'hero';
  // Preserve the photographed scales while grading the hero into the design's deep
  // underwater teal. An opaque depth-writing hero avoids the previous ghosted belly.
  if (material.color) material.color.multiply(new THREE.Color(mode === 'hero' ? 0x3f5f62 : 0xf1b09f));
  material.onBeforeCompile = (shader) => {
    shader.uniforms.uDeepSeaTime = { value: 0 };
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nuniform float uDeepSeaTime;')
      .replace('#include <begin_vertex>', `
        #include <begin_vertex>
        float tailWeight = smoothstep(0.02, 0.48, position.x);
        float spineWeight = smoothstep(-0.38, 0.48, position.x);
        float swim = sin(uDeepSeaTime * ${mode === 'hero' ? '3.1' : '2.65'} + position.x * 7.2);
        transformed.z += swim * tailWeight * ${mode === 'hero' ? '0.058' : '0.042'};
        transformed.y += cos(uDeepSeaTime * 1.45 + position.x * 4.5) * tailWeight * 0.008;
        transformed.z += sin(uDeepSeaTime * 0.72) * spineWeight * ${mode === 'hero' ? '0.018' : '0.011'};
      `);
    material.userData.shader = shader;
  };
  material.customProgramCacheKey = () => `deepsea-g1-fish-${mode}-v3`;
  return material;
}

function prepareCoral(gltf, options) {
  const content = gltf.scene.clone(true);
  content.traverse((child) => {
    if (!child.isMesh) return;
    const source = child.material;
    child.material = new THREE.MeshPhysicalMaterial({
      map: source?.map ?? null,
      normalMap: source?.normalMap ?? null,
      aoMap: source?.aoMap ?? null,
      color: options.color,
      roughness: options.roughness,
      metalness: 0.01,
      clearcoat: 0.14,
      clearcoatRoughness: 0.72,
      sheen: 0.32,
      sheenColor: new THREE.Color(options.sheen),
      emissive: new THREE.Color(options.emissive),
      emissiveIntensity: options.emissiveIntensity,
      envMapIntensity: 0.9,
      transparent: true,
      opacity: options.opacity,
      depthWrite: false
    });
    child.material.map && (child.material.map.colorSpace = THREE.SRGBColorSpace);
  });

  const initialBox = new THREE.Box3().setFromObject(content);
  const initialSize = initialBox.getSize(new THREE.Vector3());
  const scale = options.height / Math.max(initialSize.y, 0.001);
  content.scale.setScalar(scale);
  content.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(content);
  const center = box.getCenter(new THREE.Vector3());
  content.position.set(-center.x, -box.min.y, -center.z);

  const holder = new THREE.Group();
  holder.add(content);
  holder.position.set(...options.position);
  holder.rotation.set(...options.rotation);
  scene.add(holder);
  return holder;
}

function loadDirectionPlate() {
  return new Promise((resolve, reject) => {
    const image = new Image();
    image.onload = () => {
      reefPlate.dataset.variant = directionPlate.variant;
      shallowsRoot.dataset.plateVariant = directionPlate.variant;
      reefPlate.style.backgroundImage = `url('${image.src}')`;
      state.details.directionPlate = `${image.naturalWidth}×${image.naturalHeight} ${directionPlate.description}`;
      addEvent('direction-plate-ready', {
        variant: directionPlate.variant,
        width: image.naturalWidth,
        height: image.naturalHeight
      });
      resolve(image);
    };
    image.onerror = () => reject(new Error('2.5D 浅海构图底板加载失败'));
    image.src = directionPlate.path;
  });
}

async function loadSceneAssets() {
  setCheck('glb', 'running', '正在加载形变鱼与 PBR 前景珊瑚');
  const loader = new GLTFLoader();
  const textureLoader = new THREE.TextureLoader();
  const [fishGltf, heroFishGltf, coralGltf, heroBaseColor, heroNormal, heroRoughness] = await Promise.all([
    loader.loadAsync('./assets/models/barramundi-fish.glb'),
    loader.loadAsync('./assets/models/oceanviz-grouper.glb'),
    loader.loadAsync('./assets/models/smithsonian-corallium.glb'),
    textureLoader.loadAsync('./assets/models/oceanviz-grouper-base-color.png'),
    textureLoader.loadAsync('./assets/models/oceanviz-grouper-normal.png'),
    textureLoader.loadAsync('./assets/models/oceanviz-grouper-roughness.png'),
    loadDirectionPlate()
  ]);

  const sourceFish = firstMesh(fishGltf.scene);
  if (!sourceFish) throw new Error('Barramundi GLB 中没有可渲染网格');
  if (!sourceFish.material?.map || !sourceFish.material?.normalMap) {
    throw new Error('Barramundi GLB 的 baseColor 或 normal PBR 纹理未完成解码');
  }
  const coralPbrMeshes = countPbrCoralMeshes(coralGltf.scene);
  if (coralPbrMeshes < 1) {
    throw new Error('Smithsonian Corallium GLB 的 baseColor、normal 或 AO PBR 纹理未完成解码');
  }
  const sourceHeroFish = firstMesh(heroFishGltf.scene);
  if (!sourceHeroFish) throw new Error('OceanViz Grouper GLB 中没有可渲染网格');
  [heroBaseColor, heroNormal, heroRoughness].forEach((texture) => {
    texture.flipY = false;
  });
  heroBaseColor.colorSpace = THREE.SRGBColorSpace;
  const heroSourceMaterial = new THREE.MeshStandardMaterial({
    map: heroBaseColor,
    normalMap: heroNormal,
    roughnessMap: heroRoughness,
    color: 0xffffff,
    roughness: 0.56,
    metalness: 0,
    transparent: true,
    alphaTest: 0.025
  });
  const fishGeometry = normalizeFishGeometry(sourceFish.geometry);
  const heroFishGeometry = normalizeFishGeometry(sourceHeroFish.geometry);

  schoolMaterial = makeDeformingFishMaterial(sourceFish.material, 'school');
  const count = 21;
  school = new THREE.InstancedMesh(fishGeometry, schoolMaterial, count);
  school.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  school.frustumCulled = false;
  scene.add(school);

  const random = makeSeededRandom(43003);
  const palette = [0xe9a188, 0xd87969, 0xeab59d, 0x9fc3c2, 0xf0c2a0].map((value) => new THREE.Color(value));
  const groupDefinitions = [
    { direction: -1, phase: 0.35, speed: 0.026, y: 0.76, z: -0.72, spanX: 0.76, spanY: 0.34 },
    { direction: 1, phase: 0.3, speed: 0.022, y: -0.04, z: -0.46, spanX: 0.68, spanY: 0.38 },
    { direction: -1, phase: 0.55, speed: 0.019, y: -0.84, z: -0.22, spanX: 0.82, spanY: 0.32 }
  ];
  state.fish = Array.from({ length: count }, (_, index) => {
    const groupIndex = index % groupDefinitions.length;
    const group = groupDefinitions[groupIndex];
    return {
      groupIndex,
      direction: group.direction,
      groupPhase: group.phase,
      groupSpeed: group.speed,
      phaseOffset: (random() - 0.5) * 0.14,
      speedScale: 0.88 + random() * 0.24,
      groupY: group.y,
      groupZ: group.z,
      offsetX: (random() - 0.5) * group.spanX,
      offsetY: (random() - 0.5) * group.spanY,
      offsetZ: (random() - 0.5) * 0.42,
      lane: random(),
      scale: 0.09 + random() * 0.08,
      sway: random() * Math.PI * 2
    };
  });
  state.fish.forEach((fish, index) => {
    school.setColorAt(index, palette[Math.floor(fish.lane * palette.length) % palette.length]);
  });
  school.instanceColor.needsUpdate = true;

  heroMaterial = makeDeformingFishMaterial(heroSourceMaterial, 'hero');
  heroFish = new THREE.Mesh(heroFishGeometry, heroMaterial);
  heroFish.scale.setScalar(0.74);
  heroFish.position.set(-1.16, 0.62, -0.12);
  heroFish.renderOrder = 2;
  scene.add(heroFish);

  heroCoral = prepareCoral(coralGltf, {
    height: 1.58,
    position: [1.12, -3.08, 0.12],
    rotation: [-0.03, -0.34, 0.025],
    color: 0xd27a5d,
    roughness: 0.78,
    sheen: 0xd99a84,
    emissive: 0x170807,
    emissiveIntensity: 0.16,
    opacity: 0.58
  });

  setCheck('glb', 'passed', `3 个离线 GLB 已解码 · 1 条 OceanViz PBR 主角鱼 · ${count} 条实例鱼 · 1 组摄影测量 PBR 珊瑚`);
  addEvent('g1-assets-ready', {
    animatedHeroFish: 1,
    heroFishAsset: 'oceanviz-grouper',
    instancedFish: count,
    pbrCorals: 1,
    coralPbrMeshes
  });
}

async function loadKtx2() {
  setCheck('ktx2', 'running', '正在回归 KTX2/Basis 转码');
  const loader = new KTX2Loader();
  loader.setTranscoderPath('./assets/ktx2/');
  loader.detectSupport(renderer);
  const texture = await loader.loadAsync('./assets/ktx2/gate-texture.ktx2');
  const dimensions = { width: texture.image.width, height: texture.image.height };
  texture.dispose();
  loader.dispose();
  setCheck('ktx2', 'passed', `${dimensions.width}×${dimensions.height} KTX2 已转码`);
  addEvent('ktx2-ready', dimensions);
}

async function verifyBridge() {
  setCheck('bridge', 'running', '正在执行三次有序异步握手');
  if (!window.deepSeaNative?.handshake || !window.deepSeaNative?.reportEvent) {
    throw new Error('未发现 ArkTS 注入对象 deepSeaNative');
  }
  const sequences = [];
  for (let index = 1; index <= 3; index += 1) {
    const requestId = `gate-${index}`;
    const payload = JSON.stringify({ type: 'handshake', requestId, sequence: index, sentAt: Date.now() });
    const ack = waitForNativeAck(requestId);
    window.deepSeaNative.handshake(payload);
    const response = await ack;
    const request = JSON.parse(response.request);
    if (request.requestId !== requestId || request.sequence !== index || response.source !== 'ArkTS') {
      throw new Error(`异步回执对象错误：${JSON.stringify(response)}`);
    }
    sequences.push(response.sequence);
  }
  if (sequences[1] !== sequences[0] + 1 || sequences[2] !== sequences[1] + 1) {
    throw new Error(`异步返回顺序错误：${sequences.join(',')}`);
  }
  window.deepSeaNative.reportEvent(JSON.stringify({ type: 'g1-bridge-ready', report: snapshot() }));
  setCheck('bridge', 'passed', 'ArkWeb → ArkTS 三次异步握手顺序正确');
  addEvent('bridge-ready', { sequences });
}

function openObservationCard() {
  observationCard.classList.add('open');
  observationCard.setAttribute('aria-hidden', 'false');
  gestureCopy.style.opacity = '0';
  window.clearTimeout(closeCardTimer);
  closeCardTimer = window.setTimeout(closeObservationCard, 5200);
}

function closeObservationCard() {
  observationCard.classList.remove('open');
  observationCard.setAttribute('aria-hidden', 'true');
  gestureCopy.style.opacity = '';
}

async function reportSelection(instanceId) {
  state.selectionCount += 1;
  pointerPulse = 1;
  openObservationCard();
  const requestId = `selection-${state.selectionCount}`;
  addEvent('fish-selected', { instanceId, selectionCount: state.selectionCount });
  detail.textContent = `鱼群对象 ${instanceId} 已点选，等待 ArkTS 回执`;
  if (window.deepSeaNative?.handshake) {
    const ack = waitForNativeAck(requestId);
    window.deepSeaNative.handshake(JSON.stringify({
      type: 'selection',
      requestId,
      instanceId,
      sequence: state.selectionCount,
      sentAt: Date.now()
    }));
    const response = await ack;
    detail.textContent = `鱼群对象 ${instanceId} 已点选，ArkTS 回执 #${response.sequence}`;
    addEvent('selection-ack', { instanceId, sequence: response.sequence });
  }
}

function bindInteraction() {
  const raycaster = new THREE.Raycaster();
  const pointer = new THREE.Vector2();
  const pick = async (clientX, clientY) => {
    if (!heroFish || !school) return;
    const rect = canvas.getBoundingClientRect();
    pointer.x = ((clientX - rect.left) / rect.width) * 2 - 1;
    pointer.y = -((clientY - rect.top) / rect.height) * 2 + 1;
    raycaster.setFromCamera(pointer, camera);
    const hits = raycaster.intersectObjects([heroFish, school], false);
    if (hits.length) await reportSelection(hits[0].instanceId ?? 'hero');
  };
  canvas.addEventListener('pointerup', (event) => pick(event.clientX, event.clientY));
  hotspot.addEventListener('click', () => reportSelection('hero-hotspot'));
  cardClose.addEventListener('click', closeObservationCard);
}

function updateFish(time) {
  if (!school || !state.fish) return;
  const dummy = updateFish.dummy ??= new THREE.Object3D();
  state.fish.forEach((fish, index) => {
    const progress = (fish.groupPhase + fish.phaseOffset + time * fish.groupSpeed * fish.speedScale + 1) % 1;
    const groupX = fish.direction < 0 ? 1.72 - progress * 3.44 : -1.72 + progress * 3.44;
    const curvePhase = progress * Math.PI * 2 + fish.groupIndex * 1.7;
    const x = groupX + fish.offsetX + Math.sin(time * 0.34 + fish.sway) * 0.045;
    const y = fish.groupY + fish.offsetY + Math.sin(curvePhase) * 0.11 + Math.sin(time * 0.58 + fish.sway) * 0.05;
    const z = fish.groupZ + fish.offsetZ + Math.cos(curvePhase * 0.7) * 0.1 + Math.sin(time * 0.29 + fish.sway) * 0.06;
    dummy.position.set(x, y, z);
    dummy.rotation.set(
      Math.sin(time * 0.41 + fish.sway) * 0.018,
      fish.direction > 0 ? Math.PI : 0,
      Math.sin(curvePhase) * 0.032 + Math.sin(time * 0.52 + fish.sway) * 0.018
    );
    const pulse = pointerPulse * (0.7 + fish.lane * 0.3);
    dummy.scale.setScalar(fish.scale * (1 + pulse * 0.12));
    dummy.updateMatrix();
    school.setMatrixAt(index, dummy.matrix);
  });
  school.instanceMatrix.needsUpdate = true;
  if (schoolMaterial?.userData.shader) schoolMaterial.userData.shader.uniforms.uDeepSeaTime.value = time;
}

function updateHero(time) {
  if (!heroFish) return;
  const progress = (time * 0.018 + 0.2) % 1;
  heroFish.position.x = -1.14 - progress * 0.06;
  heroFish.position.y = 0.62 + Math.sin(time * 0.48) * 0.11;
  heroFish.position.z = -0.12 + Math.cos(time * 0.27) * 0.06;
  heroFish.rotation.z = Math.sin(time * 0.46) * 0.045;
  heroFish.rotation.y = Math.sin(time * 0.29) * 0.035;
  heroFish.scale.setScalar(0.74 + pointerPulse * 0.04);
  if (heroMaterial?.userData.shader) heroMaterial.userData.shader.uniforms.uDeepSeaTime.value = time;

  const projected = heroFish.position.clone().project(camera);
  const x = (projected.x * 0.5 + 0.5) * window.innerWidth;
  const y = (-projected.y * 0.5 + 0.5) * window.innerHeight;
  hotspot.style.left = `${x}px`;
  hotspot.style.top = `${y}px`;
  hotspot.classList.add('available');
  window.__heroScreen = { x, y };
}

function startRenderLoop() {
  const renderStartedAt = performance.now();
  let frameCount = 0;
  let fpsFrames = 0;
  let fpsStart = performance.now();
  renderer.setAnimationLoop((now) => {
    const time = (now - renderStartedAt) / 1000;
    pointerPulse = Math.max(0, pointerPulse - 0.018);
    updateFish(time);
    updateHero(time);
    if (heroCoral) heroCoral.rotation.z = Math.sin(time * 0.24) * 0.004;
    if (particles) {
      particles.rotation.y = Math.sin(time * 0.08) * 0.06;
      particles.position.y = Math.sin(time * 0.17) * 0.12;
    }
    rayMaterials.forEach((material, index) => {
      material.uniforms.uTime.value = time + index * 1.7;
    });
    camera.position.x = Math.sin(time * 0.12) * 0.08;
    camera.position.y = 0.25 + Math.sin(time * 0.09) * 0.06;
    camera.lookAt(0, -0.26, 0);
    renderer.render(scene, camera);

    frameCount += 1;
    fpsFrames += 1;
    if (now - fpsStart >= 1000) {
      const fps = Math.round((fpsFrames * 1000) / (now - fpsStart));
      fpsBadge.textContent = `${fps} fps · frames ${frameCount}`;
      state.details.fps = fps;
      fpsFrames = 0;
      fpsStart = now;
    }
  });
}

window.deepSeaGate = {
  getReport: () => JSON.stringify(snapshot()),
  nativeAck: (response) => {
    const request = JSON.parse(response.request);
    const waiter = nativeAckWaiters.get(request.requestId);
    if (!waiter) throw new Error(`收到未知 ArkTS 回执：${request.requestId}`);
    waiter.resolve(response);
    addEvent('native-ack', { requestId: request.requestId, sequence: response.sequence });
    return JSON.stringify({ accepted: true, sequence: response.sequence });
  },
  nativeProbe: (reason = 'native') => {
    state.nativeProbeCount += 1;
    setCheck('nativeProbe', 'passed', `ArkTS → ArkWeb 调用成功 · ${reason}`);
    addEvent('native-probe', { reason, count: state.nativeProbeCount });
    return JSON.stringify({ accepted: true, reason, count: state.nativeProbeCount, report: snapshot() });
  },
  lifecycle: (value) => {
    state.lifecycle = value;
    addEvent('lifecycle', { value });
    return JSON.stringify({ accepted: true, lifecycle: value });
  }
};

window.addEventListener('resize', () => {
  if (!renderer || !camera) return;
  camera.aspect = window.innerWidth / window.innerHeight;
  camera.updateProjectionMatrix();
  renderer.setSize(window.innerWidth, window.innerHeight, false);
});

canvas.addEventListener('webglcontextlost', (event) => {
  event.preventDefault();
  addEvent('webgl-context-lost');
  setCheck('webgl2', 'failed', 'WebGL 上下文丢失');
});

canvas.addEventListener('webglcontextrestored', () => {
  addEvent('webgl-context-restored');
  setCheck('webgl2', 'passed', state.details.webgl2);
});

async function boot() {
  try {
    initRenderer();
    bindInteraction();
    startRenderLoop();
    const results = await Promise.allSettled([loadSceneAssets(), loadKtx2(), verifyBridge()]);
    ['glb', 'ktx2', 'bridge'].forEach((key, index) => {
      const result = results[index];
      if (result.status === 'rejected') {
        const message = serializeError(result.reason);
        setCheck(key, 'failed', message);
        addEvent(`${key}-failed`, { message });
      }
    });
    state.g1Ready = results.every((result) => result.status === 'fulfilled');
    updateSummary();
    publishReport('initial-g1-finished');
  } catch (error) {
    const message = serializeError(error);
    setCheck('webgl2', 'failed', message);
    addEvent('fatal', { message });
    publishReport('fatal');
  }
}

boot();
