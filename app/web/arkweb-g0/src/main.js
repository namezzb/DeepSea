import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { KTX2Loader } from 'three/addons/loaders/KTX2Loader.js';
import './style.css';

const CHECK_KEYS = ['webgl2', 'glb', 'ktx2', 'bridge', 'nativeProbe'];
const state = {
  startedAt: Date.now(),
  checks: Object.fromEntries(CHECK_KEYS.map((key) => [key, 'pending'])),
  details: {},
  selectionCount: 0,
  nativeProbeCount: 0,
  lifecycle: 'initial',
  events: []
};

const nativeAckWaiters = new Map();

function waitForNativeAck(requestId, timeoutMs = 2400) {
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

const summary = document.querySelector('#gate-summary');
const detail = document.querySelector('#gate-detail');
const fpsBadge = document.querySelector('#fps-badge');
const hotspot = document.querySelector('#fish-hotspot');
const canvas = document.querySelector('#ocean-canvas');

function serializeError(error) {
  if (error instanceof Error) return `${error.name}: ${error.message}`;
  return String(error);
}

function addEvent(type, payload = {}) {
  state.events.push({ type, at: Date.now(), payload });
  if (state.events.length > 24) state.events.shift();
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
  } else if (values.every((value) => value === 'passed')) {
    summary.textContent = 'G0 载荷全部通过';
  } else {
    summary.textContent = '正在验证离线三维链路';
  }
}

function snapshot() {
  return {
    gate: 'F-002/G0',
    protocol: window.location.protocol,
    href: window.location.href,
    elapsedMs: Date.now() - state.startedAt,
    checks: { ...state.checks },
    details: { ...state.details },
    selectionCount: state.selectionCount,
    nativeProbeCount: state.nativeProbeCount,
    lifecycle: state.lifecycle,
    events: [...state.events]
  };
}

function publishReport(reason) {
  const report = { reason, ...snapshot() };
  console.info(`[DEEPSEA_G0] ${JSON.stringify(report)}`);
  return report;
}

if (new URLSearchParams(window.location.search).has('bridgeStub')) {
  let sequence = 0;
  window.deepSeaNative = {
    reportEvent: (payload) => JSON.stringify({ accepted: true, payload }),
    handshake: (payload) => {
      const response = { sequence: ++sequence, request: payload, source: 'ArkTS' };
      queueMicrotask(() => window.deepSeaGate.nativeAck(response));
    }
  };
}

let renderer;
let scene;
let camera;
let school;
let fishMaterial;
let pointerPulse = 0;

function initRenderer() {
  setCheck('webgl2', 'running', '正在创建 WebGL2 上下文');
  renderer = new THREE.WebGLRenderer({
    canvas,
    antialias: true,
    alpha: true,
    powerPreference: 'high-performance'
  });
  const gl = renderer.getContext();
  const isWebGL2 = typeof WebGL2RenderingContext !== 'undefined' && gl instanceof WebGL2RenderingContext;
  if (!isWebGL2) throw new Error(`需要 WebGL2，实际上下文为 ${gl?.constructor?.name ?? 'unknown'}`);

  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.setSize(window.innerWidth, window.innerHeight, false);
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.08;

  const debugInfo = gl.getExtension('WEBGL_debug_renderer_info');
  const gpu = debugInfo ? gl.getParameter(debugInfo.UNMASKED_RENDERER_WEBGL) : 'masked';
  state.details.webgl2 = `${gl.getParameter(gl.VERSION)} · ${gpu}`;
  setCheck('webgl2', 'passed', state.details.webgl2);
  addEvent('webgl2-ready', { gpu });

  scene = new THREE.Scene();
  scene.fog = new THREE.FogExp2(0x082738, 0.052);
  camera = new THREE.PerspectiveCamera(38, window.innerWidth / window.innerHeight, 0.1, 80);
  camera.position.set(0, 0.7, 10.5);

  scene.add(new THREE.HemisphereLight(0xb8ffff, 0x06121c, 2.7));
  const key = new THREE.DirectionalLight(0xbefcff, 4.6);
  key.position.set(-3, 8, 5);
  scene.add(key);
  const rim = new THREE.PointLight(0xff9b62, 11, 16, 2);
  rim.position.set(4, -1, 2);
  scene.add(rim);

  const floor = new THREE.Mesh(
    new THREE.CircleGeometry(14, 64),
    new THREE.MeshStandardMaterial({ color: 0x071a20, roughness: 0.96, metalness: 0.02 })
  );
  floor.rotation.x = -Math.PI / 2;
  floor.position.set(0, -3.7, -3.5);
  scene.add(floor);

  const particles = new THREE.BufferGeometry();
  const positions = new Float32Array(240 * 3);
  for (let index = 0; index < 240; index += 1) {
    positions[index * 3] = (Math.random() - 0.5) * 16;
    positions[index * 3 + 1] = (Math.random() - 0.5) * 12;
    positions[index * 3 + 2] = -Math.random() * 20 + 5;
  }
  particles.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  scene.add(new THREE.Points(
    particles,
    new THREE.PointsMaterial({ color: 0xa8ffff, size: 0.025, transparent: true, opacity: 0.42 })
  ));
}

function normalizeFishGeometry(geometry) {
  const copy = geometry.clone();
  copy.computeBoundingBox();
  const size = new THREE.Vector3();
  const center = new THREE.Vector3();
  copy.boundingBox.getSize(size);
  copy.boundingBox.getCenter(center);
  copy.translate(-center.x, -center.y, -center.z);
  const longest = Math.max(size.x, size.y, size.z);
  copy.scale(1 / longest, 1 / longest, 1 / longest);
  if (size.z >= size.x && size.z >= size.y) copy.rotateY(Math.PI / 2);
  if (size.y >= size.x && size.y >= size.z) copy.rotateZ(Math.PI / 2);
  return copy;
}

async function loadGlb() {
  setCheck('glb', 'running', '正在从 rawfile 读取 GLB');
  const loader = new GLTFLoader();
  const gltf = await loader.loadAsync('./assets/barramundi-fish.glb');
  let sourceMesh;
  gltf.scene.traverse((child) => {
    if (!sourceMesh && child.isMesh) sourceMesh = child;
  });
  if (!sourceMesh) throw new Error('GLB 中没有可渲染网格');

  const geometry = normalizeFishGeometry(sourceMesh.geometry);
  fishMaterial = sourceMesh.material.clone();
  fishMaterial.roughness = 0.34;
  fishMaterial.metalness = 0.18;
  fishMaterial.emissive = new THREE.Color(0x113f51);
  fishMaterial.emissiveIntensity = 0.38;

  const count = 24;
  school = new THREE.InstancedMesh(geometry, fishMaterial, count);
  school.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  school.frustumCulled = false;
  scene.add(school);
  state.fish = Array.from({ length: count }, (_, index) => ({
    phase: index * 0.73,
    radius: 2.1 + (index % 6) * 0.28,
    depth: -1.5 - (index % 5) * 0.7,
    height: -0.4 + (index % 4) * 0.38,
    speed: 0.14 + (index % 7) * 0.009,
    scale: 0.34 + (index % 5) * 0.045
  }));

  setCheck('glb', 'passed', `GLB 已解码 · ${count} 条实例鱼`);
  addEvent('glb-ready', { count });
}

async function loadKtx2() {
  setCheck('ktx2', 'running', '正在验证 KTX2/Basis 转码');
  const loader = new KTX2Loader();
  loader.setTranscoderPath('./assets/');
  loader.detectSupport(renderer);
  const texture = await loader.loadAsync('./assets/gate-texture.ktx2');
  texture.colorSpace = THREE.SRGBColorSpace;
  const textureSize = { width: texture.image.width, height: texture.image.height };
  texture.dispose();
  loader.dispose();

  setCheck('ktx2', 'passed', `${textureSize.width}×${textureSize.height} KTX2 已转码`);
  addEvent('ktx2-ready', textureSize);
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

  window.deepSeaNative.reportEvent(JSON.stringify({ type: 'gate-ready', report: snapshot() }));
  setCheck('bridge', 'passed', 'ArkWeb → ArkTS 三次异步握手顺序正确');
  addEvent('bridge-ready', { sequences });
}

async function reportSelection(instanceId) {
  state.selectionCount += 1;
  const requestId = `selection-${state.selectionCount}`;
  pointerPulse = 1;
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

function installPicking() {
  const raycaster = new THREE.Raycaster();
  const pointer = new THREE.Vector2();
  const pick = async (clientX, clientY) => {
    if (!school) return;
    const rect = canvas.getBoundingClientRect();
    pointer.x = ((clientX - rect.left) / rect.width) * 2 - 1;
    pointer.y = -((clientY - rect.top) / rect.height) * 2 + 1;
    raycaster.setFromCamera(pointer, camera);
    const hit = raycaster.intersectObject(school, false)[0];
    if (hit?.instanceId !== undefined) await reportSelection(hit.instanceId);
  };
  canvas.addEventListener('pointerup', (event) => pick(event.clientX, event.clientY));
  hotspot.addEventListener('click', () => reportSelection(0));
}

function animate() {
  const dummy = new THREE.Object3D();
  const forward = new THREE.Vector3(1, 0, 0);
  const tangent = new THREE.Vector3();
  let lastFrameAt = performance.now();
  let frameCount = 0;
  let totalFrames = 0;
  let fpsWindowAt = lastFrameAt;

  renderer.setAnimationLoop((now) => {
    const elapsed = (now - state.startedAt) / 1000;
    pointerPulse = Math.max(0, pointerPulse - (now - lastFrameAt) / 650);
    lastFrameAt = now;

    if (school && state.fish) {
      state.fish.forEach((fish, index) => {
        const angle = elapsed * fish.speed + fish.phase;
        dummy.position.set(
          Math.cos(angle) * fish.radius,
          fish.height + Math.sin(angle * 1.7 + fish.phase) * 0.38,
          fish.depth + Math.sin(angle * 0.8 + fish.phase) * 0.5
        );
        tangent.set(-Math.sin(angle), Math.cos(angle * 1.7 + fish.phase) * 0.2, Math.cos(angle * 0.8) * 0.12).normalize();
        dummy.quaternion.setFromUnitVectors(forward, tangent);
        dummy.rotateX(Math.sin(elapsed * 1.8 + fish.phase) * 0.055);
        dummy.scale.setScalar(fish.scale * (1 + pointerPulse * 0.12));
        dummy.updateMatrix();
        school.setMatrixAt(index, dummy.matrix);
      });
      school.instanceMatrix.needsUpdate = true;
      if (fishMaterial) fishMaterial.emissiveIntensity = 0.38 + pointerPulse * 0.9;
    }

    camera.position.x = Math.sin(elapsed * 0.08) * 0.25;
    camera.lookAt(0, 0, -3.2);
    renderer.render(scene, camera);

    frameCount += 1;
    totalFrames += 1;
    if (now - fpsWindowAt >= 1000) {
      const fps = Math.round((frameCount * 1000) / (now - fpsWindowAt));
      fpsBadge.textContent = `${fps} fps · frames ${totalFrames}`;
      state.details.fps = fps;
      frameCount = 0;
      fpsWindowAt = now;
    }
  });
}

window.deepSeaGate = {
  getReport: () => JSON.stringify(snapshot()),
  nativeAck: (response) => {
    const request = JSON.parse(response.request);
    const waiter = nativeAckWaiters.get(request.requestId);
    if (!waiter) {
      throw new Error(`收到未知 ArkTS 回执：${request.requestId}`);
    }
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
  setCheck('webgl2', 'passed', 'WebGL 上下文已恢复');
});

async function run() {
  try {
    initRenderer();
    installPicking();
    animate();
    const results = await Promise.allSettled([loadGlb(), loadKtx2(), verifyBridge()]);
    ['glb', 'ktx2', 'bridge'].forEach((key, index) => {
      const result = results[index];
      if (result.status === 'rejected') {
        const message = serializeError(result.reason);
        setCheck(key, 'failed', message);
        addEvent(`${key}-failed`, { message });
      }
    });
    publishReport('initial-gate-finished');
  } catch (error) {
    const message = serializeError(error);
    setCheck('webgl2', 'failed', message);
    addEvent('fatal', { message });
    publishReport('fatal');
  }
}

run();
