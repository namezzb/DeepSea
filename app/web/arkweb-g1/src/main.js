import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { KTX2Loader } from 'three/addons/loaders/KTX2Loader.js';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';
import { FXAAShader } from 'three/addons/shaders/FXAAShader.js';
import { loadShallowSpeciesSystem } from './rendering/shallow-species-system.js';
import { loadShallowHabitat } from './rendering/shallow-habitat.js';
import { createLayeredEcologyDirector } from './rendering/shallow-ecology-director.js';
import './style.css';

const CHECK_KEYS = ['webgl2', 'glb', 'ktx2', 'bridge', 'nativeProbe'];
const MAX_RENDER_PIXEL_RATIO = 1.7;
const FRAME_WINDOW_MS = 10000;
const MAX_ACTIVE_FRAME_DELTA_MS = 250;
const MAX_FRAME_WINDOWS = 120;
const FIRST_DESCENT_MINIMUM_VERTICAL_DISTANCE_PX = 96;
const FIRST_DESCENT_MAXIMUM_HORIZONTAL_RATIO = 0.45;
const LOCAL_OBSERVATION_VERSION = 1;
const LOCAL_OBSERVATION_DRAG_THRESHOLD_PX = 12;
const LOCAL_OBSERVATION_BOUNDARY_EVENT_INTERVAL_MS = 420;
const OBSERVATION_FOCUS_VERSION = 1;
const OBSERVATION_FOCUS_DRAG_CANCEL_THRESHOLD_PX = 12;
const OBSERVATION_CARD_VERSION = 1;
const OBSERVATION_CARD_SWIPE_DISMISS_THRESHOLD_PX = 42;
const SCIENCE_SHEET_VERSION = 1;
const G2_GRAPHICS_BUDGET = Object.freeze({
  rendererPixelRatioCap: MAX_RENDER_PIXEL_RATIO,
  targetSpecies: 10,
  targetIndividuals: 26,
  particles: 360,
  postProcessing: ['RenderPass', 'FXAA'],
  habitat: {
    gorgonians: 13,
    seagrass: 42,
    parallaxLayers: 4
  },
  fallbackOrder: ['远景生命密度', '粒子', '后处理', '非主角资产级别']
});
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
  firstDescent: {
    phase: 'initial'
  },
  localObservation: {
    phase: 'inactive',
    sceneId: '',
    space: null,
    pose: null,
    viewRevision: 0,
    boundaryEventCount: 0,
    lastBoundaryEventAt: 0
  },
  observationFocus: {
    phase: 'idle',
    requestId: '',
    sceneId: '',
    targetId: '',
    targetKind: '',
    startedAt: 0,
    scanDurationMs: 0,
    followDurationMs: 0,
    maximumZoomDelta: 0,
    zoomDistanceDelta: 0,
    zoomGestureCount: 0,
    pinchInputSource: '',
    completionReported: false
  },
  observationCard: {
    phase: 'hidden',
    card: null,
    presentedViewRevision: 0,
    presentedPose: null
  },
  scienceSheet: {
    phase: 'hidden',
    sheet: null,
    presentedViewRevision: 0,
    presentedPose: null
  },
  ecology: {
    phase: 'unconfigured',
    programId: '',
    visitId: '',
    visitOrdinal: 0,
    rendererAttached: false
  },
  events: []
};

const nativeAckWaiters = new Map();
const summary = document.querySelector('#gate-summary');
const detail = document.querySelector('#gate-detail');
const fpsBadge = document.querySelector('#fps-badge');
const ecosystemContract = document.querySelector('#ecosystem-contract');
const habitatContract = document.querySelector('#habitat-contract');
const motionContract = document.querySelector('#motion-contract');
const performanceContract = document.querySelector('#performance-contract');
const hotspot = document.querySelector('#fish-hotspot');
const gestureCopy = document.querySelector('.gesture-copy');
const observationFocus = document.querySelector('#observation-focus');
const observationCard = document.querySelector('#observation-card');
const observationCardPanel = document.querySelector('#observation-card-panel');
const observationCardEnvironment = document.querySelector('#observation-card-environment');
const observationCardName = document.querySelector('#observation-card-name');
const observationCardFeature = document.querySelector('#observation-card-feature');
const observationCardQuestion = document.querySelector('#observation-card-question > span:last-child');
const observationCardScience = document.querySelector('#observation-card-science');
const observationCardQuestionAction = document.querySelector('#observation-card-question-action');
const scienceSheet = document.querySelector('#science-sheet');
const scienceSheetPanel = document.querySelector('#science-sheet-panel');
const scienceSheetTarget = document.querySelector('#science-sheet-target');
const scienceSheetScientificName = document.querySelector('#science-sheet-scientific-name');
const scienceSheetTypicalDepth = document.querySelector('#science-sheet-typical-depth');
const scienceSheetSourceName = document.querySelector('#science-sheet-source-name');
const scienceSheetUpdatedAt = document.querySelector('#science-sheet-updated-at');
const scienceSheetReviewStatus = document.querySelector('#science-sheet-review-status');
const scienceSheetSourceLink = document.querySelector('#science-sheet-source-link');
const scienceSheetSourceUrl = document.querySelector('#science-sheet-source-url');
const scienceSheetEditorialContext = document.querySelector('#science-sheet-editorial-context');
const scienceSheetClose = document.querySelector('#science-sheet-close');
const canvas = document.querySelector('#ocean-canvas');
const reefPlate = document.querySelector('.reef-plate');
const shallowsRoot = document.querySelector('#shallows-root');
const firstDescentGuide = document.querySelector('#first-descent-guide');

let renderer;
let composer;
let fxaaPass;
let scene;
let camera;
let speciesSystem;
let habitat;
let heroFish;
let heroCoral;
let particles;
let sunlight;
let coralBounce;
let rayMaterials = [];
let shaderFailureReported = false;
let activeSceneContract = null;
let ecologyDirector;
let queuedEcologyProgram = null;
let queuedEcologyDirectives = [];
const frameTelemetry = {
  lastFrameAt: null,
  windowStartedAt: null,
  currentFrameDeltas: [],
  windows: [],
  activeFrameCount: 0,
  suspendedGapCount: 0,
  visibilityChanges: 0
};

function percentile(sortedValues, percentileValue) {
  if (sortedValues.length === 0) return null;
  const index = Math.min(
    sortedValues.length - 1,
    Math.max(0, Math.ceil(percentileValue * sortedValues.length) - 1)
  );
  return sortedValues[index];
}

function roundMetric(value, digits = 2) {
  return Number(value.toFixed(digits));
}

function summarizeFrameWindow(endedAt) {
  if (frameTelemetry.currentFrameDeltas.length === 0 || frameTelemetry.windowStartedAt === null) return;
  const sorted = [...frameTelemetry.currentFrameDeltas].sort((left, right) => left - right);
  const total = sorted.reduce((sum, value) => sum + value, 0);
  const meanMs = total / sorted.length;
  const sample = {
    window: frameTelemetry.windows.length + 1,
    startedAtMs: Math.round(frameTelemetry.windowStartedAt),
    endedAtMs: Math.round(endedAt),
    activeFrameCount: sorted.length,
    meanMs: roundMetric(meanMs),
    fps: roundMetric(1000 / meanMs, 1),
    p50Ms: roundMetric(percentile(sorted, 0.5)),
    p95Ms: roundMetric(percentile(sorted, 0.95)),
    p99Ms: roundMetric(percentile(sorted, 0.99)),
    maxMs: roundMetric(sorted[sorted.length - 1]),
    over33MsRatio: roundMetric(sorted.filter((value) => value > 33.34).length / sorted.length, 4),
    over42MsRatio: roundMetric(sorted.filter((value) => value > 41.67).length / sorted.length, 4),
    suspendedGapCount: frameTelemetry.suspendedGapCount,
    visibilityChanges: frameTelemetry.visibilityChanges
  };
  frameTelemetry.windows.push(sample);
  if (frameTelemetry.windows.length > MAX_FRAME_WINDOWS) frameTelemetry.windows.shift();
  frameTelemetry.currentFrameDeltas = [];
  frameTelemetry.windowStartedAt = endedAt;
  performanceContract.textContent = `G2 性能采样 ${sample.window} 窗 · ${sample.fps} fps · p95 ${sample.p95Ms}ms`;
  console.info(`[DEEPSEA_G2_FRAME_SAMPLE] ${JSON.stringify(sample)}`);
}

function recordFrameTimestamp(now) {
  if (frameTelemetry.windowStartedAt === null) frameTelemetry.windowStartedAt = now;
  if (frameTelemetry.lastFrameAt !== null) {
    const delta = now - frameTelemetry.lastFrameAt;
    if (delta > 0 && delta <= MAX_ACTIVE_FRAME_DELTA_MS && !document.hidden) {
      frameTelemetry.currentFrameDeltas.push(delta);
      frameTelemetry.activeFrameCount += 1;
    } else if (delta > MAX_ACTIVE_FRAME_DELTA_MS) {
      frameTelemetry.suspendedGapCount += 1;
    }
  }
  frameTelemetry.lastFrameAt = now;
  if (now - frameTelemetry.windowStartedAt >= FRAME_WINDOW_MS) summarizeFrameWindow(now);
}

function framePerformanceReport() {
  return {
    windowDurationMs: FRAME_WINDOW_MS,
    activeFrameCount: frameTelemetry.activeFrameCount,
    suspendedGapCount: frameTelemetry.suspendedGapCount,
    visibilityChanges: frameTelemetry.visibilityChanges,
    graphicsBudget: G2_GRAPHICS_BUDGET,
    windows: [...frameTelemetry.windows]
  };
}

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

function setFirstDescentPhase(phase, reason = 'renderer') {
  state.firstDescent.phase = phase;
  shallowsRoot.dataset.firstDescentPhase = phase;
  const guideVisible = phase === 'awaiting';
  firstDescentGuide.setAttribute('aria-hidden', guideVisible ? 'false' : 'true');
  addEvent('first-descent-phase', { phase, reason });
}

function isValidFirstDescentGesture(horizontalDistancePx, verticalDistancePx) {
  return Number.isFinite(horizontalDistancePx) && Number.isFinite(verticalDistancePx) &&
    verticalDistancePx >= FIRST_DESCENT_MINIMUM_VERTICAL_DISTANCE_PX &&
    horizontalDistancePx >= 0 &&
    horizontalDistancePx <= verticalDistancePx * FIRST_DESCENT_MAXIMUM_HORIZONTAL_RATIO;
}

function receiveFirstDescentCommand(rawCommand) {
  let requestId = 'unknown-first-descent-request';
  try {
    let command = JSON.parse(rawCommand);
    if (typeof command === 'string') command = JSON.parse(command);
    requestId = command.requestId ?? requestId;
    if (command.version !== 1 || typeof command.type !== 'string' ||
        typeof command.requestId !== 'string' || command.requestId.trim().length === 0) {
      throw new Error('首次下潜命令缺少版本化 envelope。');
    }
    if (command.type === 'show-first-descent-guide') {
      setFirstDescentPhase('awaiting', 'replay');
      return JSON.stringify({ version: 1, type: 'first-descent-guide-visible', requestId });
    }
    if (command.type === 'hide-first-descent-guide') {
      setFirstDescentPhase('completed', 'complete');
      return JSON.stringify({ version: 1, type: 'first-descent-guide-hidden', requestId });
    }
    throw new Error(`未知首次下潜命令：${command.type}`);
  } catch (error) {
    const message = serializeError(error);
    console.error(`[DEEPSEA_F010_GUIDE_COMMAND_FAILED] ${JSON.stringify({ requestId, message })}`);
    return JSON.stringify({ version: 1, type: 'first-descent-error', requestId });
  }
}

function reportFirstDescentGesture(horizontalDistancePx, verticalDistancePx) {
  if (state.firstDescent.phase !== 'awaiting') return false;
  if (!isValidFirstDescentGesture(horizontalDistancePx, verticalDistancePx)) {
    addEvent('first-descent-gesture-rejected', { horizontalDistancePx, verticalDistancePx });
    return false;
  }
  const requestId = `first-descent-${Date.now()}`;
  setFirstDescentPhase('completing', 'gesture');
  const event = {
    version: 1,
    type: 'first-descent-completed',
    requestId,
    verticalDistancePx: Math.round(verticalDistancePx),
    horizontalDistancePx: Math.round(horizontalDistancePx)
  };
  addEvent('first-descent-gesture-accepted', event);
  if (window.deepSeaNative?.reportEvent) {
    window.deepSeaNative.reportEvent(JSON.stringify(event));
  } else {
    setFirstDescentPhase('completed', 'browser-fallback');
  }
  return true;
}

function isValidLocalObservationSpace(space) {
  return Boolean(space) && space.version === LOCAL_OBSERVATION_VERSION &&
    typeof space.sceneId === 'string' && /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(space.sceneId) &&
    Number.isFinite(space.maximumOrbitDegrees) && space.maximumOrbitDegrees > 0 && space.maximumOrbitDegrees <= 45 &&
    Number.isFinite(space.initialDistance) && Number.isFinite(space.minimumDistance) && Number.isFinite(space.maximumDistance) &&
    space.minimumDistance > 0 && space.initialDistance >= space.minimumDistance &&
    space.initialDistance <= space.maximumDistance && space.maximumDistance - space.minimumDistance >= 0.4 &&
    Number.isFinite(space.yawDegreesPerPixel) && space.yawDegreesPerPixel > 0 && space.yawDegreesPerPixel <= 0.5 &&
    Number.isFinite(space.distancePerPixel) && space.distancePerPixel > 0 && space.distancePerPixel <= 0.04;
}

function configureLocalObservation(space, reason) {
  if (!isValidLocalObservationSpace(space) || activeSceneContract?.id !== space.sceneId) {
    throw new Error('局部观察空间与当前场景不匹配。');
  }
  state.localObservation.phase = 'active';
  state.localObservation.sceneId = space.sceneId;
  state.localObservation.space = { ...space };
  state.localObservation.pose = { yawDegrees: 0, distance: space.initialDistance };
  state.localObservation.viewRevision = 0;
  state.localObservation.boundaryEventCount = 0;
  state.localObservation.lastBoundaryEventAt = 0;
  addEvent('local-observation-configured', { sceneId: space.sceneId, reason, space: state.localObservation.space });
}

function isLocalObservationActive() {
  return state.localObservation.phase === 'active' && state.localObservation.space !== null &&
    state.localObservation.pose !== null && state.firstDescent.phase === 'completed';
}

function reportLocalObservationBoundary(boundaries) {
  const localObservation = state.localObservation;
  if (!localObservation.pose || !localObservation.sceneId || boundaries.length === 0) return;
  const now = Date.now();
  if (now - localObservation.lastBoundaryEventAt < LOCAL_OBSERVATION_BOUNDARY_EVENT_INTERVAL_MS) return;
  localObservation.lastBoundaryEventAt = now;
  localObservation.boundaryEventCount += 1;
  const event = {
    version: LOCAL_OBSERVATION_VERSION,
    type: 'local-observation-boundary-reached',
    requestId: `local-observation-boundary-${localObservation.boundaryEventCount}-${now}`,
    sceneId: localObservation.sceneId,
    pose: {
      yawDegrees: Number(localObservation.pose.yawDegrees.toFixed(2)),
      distance: Number(localObservation.pose.distance.toFixed(2))
    },
    boundaries: [...boundaries]
  };
  addEvent('local-observation-boundary-reached', event);
  if (window.deepSeaNative?.reportEvent) window.deepSeaNative.reportEvent(JSON.stringify(event));
}

/** F-030 的主动事件只上报真实渲染/真实手势事实；不会把 UI 状态伪造成生态证据。 */
function reportEcologyRuntimeEvent(event) {
  addEvent(event.type, event);
  if (window.deepSeaNative?.reportEvent) window.deepSeaNative.reportEvent(JSON.stringify(event));
  console.info(`[DEEPSEA_F030_ECOLOGY] ${JSON.stringify(event)}`);
}

function applyLocalObservationGesture(horizontalDeltaPx, verticalDeltaPx) {
  if (!isLocalObservationActive() || !Number.isFinite(horizontalDeltaPx) || !Number.isFinite(verticalDeltaPx)) {
    return false;
  }
  const localObservation = state.localObservation;
  const space = localObservation.space;
  const pose = localObservation.pose;
  const rawYaw = pose.yawDegrees + horizontalDeltaPx * space.yawDegreesPerPixel;
  const rawDistance = pose.distance + verticalDeltaPx * space.distancePerPixel;
  const yawDegrees = THREE.MathUtils.clamp(rawYaw, -space.maximumOrbitDegrees, space.maximumOrbitDegrees);
  const distance = THREE.MathUtils.clamp(rawDistance, space.minimumDistance, space.maximumDistance);
  const boundaries = [];
  if (rawYaw < -space.maximumOrbitDegrees) boundaries.push('yaw-left');
  if (rawYaw > space.maximumOrbitDegrees) boundaries.push('yaw-right');
  if (rawDistance < space.minimumDistance) boundaries.push('near');
  if (rawDistance > space.maximumDistance) boundaries.push('far');
  localObservation.pose = { yawDegrees, distance };
  localObservation.viewRevision += 1;
  addEvent('local-observation-moved', {
    yawDegrees: Number(yawDegrees.toFixed(2)),
    distance: Number(distance.toFixed(2)),
    boundaries,
    viewRevision: localObservation.viewRevision
  });
  // F-030 的 dwell 只应来自用户主动的横向环视。纵向靠近属于 F-012 的
  // 局部距离控制，不能因为首潜手势的收尾或一次靠近就提前触发生态呈现。
  const isHorizontalObservation = Math.abs(horizontalDeltaPx) >= Math.max(1, Math.abs(verticalDeltaPx));
  if (isHorizontalObservation) {
    const ecologyViewEvent = ecologyDirector?.recordUserViewActivity(localObservation.viewRevision);
    if (ecologyViewEvent) reportEcologyRuntimeEvent(ecologyViewEvent);
  }
  reportLocalObservationBoundary(boundaries);
  return true;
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

function rasterizationReport() {
  if (!renderer) return null;
  const drawingBuffer = renderer.getDrawingBufferSize(new THREE.Vector2());
  const devicePixelRatio = window.devicePixelRatio || 1;
  const expectedWidth = window.innerWidth * devicePixelRatio;
  const expectedHeight = window.innerHeight * devicePixelRatio;
  return {
    cssViewport: [window.innerWidth, window.innerHeight],
    devicePixelRatio,
    rendererPixelRatio: renderer.getPixelRatio(),
    drawingBuffer: [drawingBuffer.x, drawingBuffer.y],
    physicalCoverage: [
      Number((drawingBuffer.x / expectedWidth).toFixed(3)),
      Number((drawingBuffer.y / expectedHeight).toFixed(3))
    ]
  };
}

function createUnderwaterEnvironment() {
  const width = 128;
  const height = 64;
  const pixels = new Uint8Array(width * height * 4);
  for (let y = 0; y < height; y += 1) {
    const v = y / (height - 1);
    const surface = Math.pow(1 - v, 1.7);
    for (let x = 0; x < width; x += 1) {
      const u = x / (width - 1);
      const wrappedSunX = Math.min(Math.abs(u - 0.27), 1 - Math.abs(u - 0.27));
      const sun = Math.exp(-(
        Math.pow(wrappedSunX / 0.075, 2) + Math.pow((v - 0.075) / 0.055, 2)
      ));
      const caustic = Math.max(0, Math.sin(u * Math.PI * 18 + v * 9)) * surface * 0.08;
      const offset = (y * width + x) * 4;
      pixels[offset] = Math.round(5 + surface * 68 + sun * 86 + caustic * 38);
      pixels[offset + 1] = Math.round(21 + surface * 137 + sun * 92 + caustic * 66);
      pixels[offset + 2] = Math.round(39 + surface * 149 + sun * 84 + caustic * 72);
      pixels[offset + 3] = 255;
    }
  }
  const source = new THREE.DataTexture(pixels, width, height, THREE.RGBAFormat);
  source.colorSpace = THREE.SRGBColorSpace;
  source.mapping = THREE.EquirectangularReflectionMapping;
  source.needsUpdate = true;
  const pmrem = new THREE.PMREMGenerator(renderer);
  const environment = pmrem.fromEquirectangular(source).texture;
  source.dispose();
  pmrem.dispose();
  return environment;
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
    journey: {
      firstDescent: {
        phase: state.firstDescent.phase,
        minimumVerticalDistancePx: FIRST_DESCENT_MINIMUM_VERTICAL_DISTANCE_PX,
        maximumHorizontalRatio: FIRST_DESCENT_MAXIMUM_HORIZONTAL_RATIO
      },
      localObservation: {
        phase: state.localObservation.phase,
        sceneId: state.localObservation.sceneId,
        space: state.localObservation.space,
        pose: state.localObservation.pose,
        viewRevision: state.localObservation.viewRevision,
        boundaryEventCount: state.localObservation.boundaryEventCount
      },
      observationFocus: {
        phase: state.observationFocus.phase,
        targetId: state.observationFocus.targetId,
        targetKind: state.observationFocus.targetKind,
        zoomGestureCount: state.observationFocus.zoomGestureCount,
        preservesUserPose: true,
        cardRequested: false
      },
      scienceSheet: {
        phase: state.scienceSheet.phase,
        sheetId: state.scienceSheet.sheet?.sheetId ?? '',
        cardId: state.scienceSheet.sheet?.cardId ?? '',
        contentId: state.scienceSheet.sheet?.contentId ?? '',
        userViewRevision: state.scienceSheet.presentedViewRevision
      }
    },
    rendering: {
      realtimeHeroFish: Boolean(heroFish),
      pbrCorals: Number(Boolean(heroCoral)),
      directionPlate: directionPlate.variant,
      antialiasing: 'FXAA + high-DPR',
      environmentLighting: 'procedural-underwater-pmrem-v1',
      rasterization: rasterizationReport(),
      performance: framePerformanceReport(),
      ecosystem: speciesSystem?.report() ?? null,
      habitat: habitat?.report() ?? null,
      ecology: ecologyDirector?.report() ?? {
        phase: state.ecology.phase,
        programId: state.ecology.programId,
        visitId: state.ecology.visitId,
        visitOrdinal: state.ecology.visitOrdinal,
        rendererAttached: state.ecology.rendererAttached
      }
    },
    events: [...state.events]
  };
}

function publishReport(reason) {
  const report = { reason, ...snapshot() };
  console.info(`[DEEPSEA_G1] ${JSON.stringify(report)}`);
  return report;
}

function auditShaderPrograms() {
  if (shaderFailureReported || !renderer?.info?.programs) return;
  const invalid = renderer.info.programs.filter((program) => program.diagnostics?.runnable === false);
  if (invalid.length === 0) return;
  shaderFailureReported = true;
  state.g1Ready = false;
  const diagnostics = invalid.map((program) => ({
    id: program.id,
    name: program.name || 'unnamed',
    cacheKey: String(program.cacheKey ?? '').slice(0, 480),
    programLog: program.diagnostics?.programLog ?? '',
    vertexLog: program.diagnostics?.vertexShader?.log ?? '',
    fragmentLog: program.diagnostics?.fragmentShader?.log ?? ''
  }));
  console.error(`[DEEPSEA_SHADER_PROGRAM_INVALID] ${JSON.stringify(diagnostics)}`);
  setCheck('glb', 'failed', `真机 shader 程序无效：${diagnostics.map((item) => item.name).join(', ')}`);
  addEvent('shader-program-invalid', { diagnostics });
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
  renderer.debug.onShaderError = (gl, program, vertexShader, fragmentShader) => {
    const vertexSource = gl.getShaderSource(vertexShader) ?? '';
    const fragmentSource = gl.getShaderSource(fragmentShader) ?? '';
    console.error(`[DEEPSEA_SHADER_COMPILE_FAILED] ${JSON.stringify({
      programLog: gl.getProgramInfoLog(program) ?? '',
      vertexLog: gl.getShaderInfoLog(vertexShader) ?? '',
      fragmentLog: gl.getShaderInfoLog(fragmentShader) ?? '',
      tags: {
        speciesSwim: vertexSource.includes('uTailBeatsPerSecond'),
        gorgonianSway: vertexSource.includes('deepSeaHeight'),
        seagrassCurrent: vertexSource.includes('deepSeaBlade'),
        skinnedMesh: vertexSource.includes('#define USE_SKINNING'),
        normalMap: fragmentSource.includes('#define USE_NORMALMAP')
      }
    })}`);
  };
  const gl = renderer.getContext();
  const isWebGL2 = typeof WebGL2RenderingContext !== 'undefined' && gl instanceof WebGL2RenderingContext;
  if (!isWebGL2) throw new Error(`需要 WebGL2，实际上下文为 ${gl?.constructor?.name ?? 'unknown'}`);

  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, MAX_RENDER_PIXEL_RATIO));
  renderer.setSize(window.innerWidth, window.innerHeight, false);
  renderer.setClearColor(0x031824, 1);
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

  composer = new EffectComposer(renderer);
  composer.setPixelRatio(renderer.getPixelRatio());
  composer.setSize(window.innerWidth, window.innerHeight);
  composer.addPass(new RenderPass(scene, camera));
  fxaaPass = new ShaderPass(FXAAShader);
  const pixelRatio = renderer.getPixelRatio();
  fxaaPass.material.uniforms.resolution.value.set(
    1 / (window.innerWidth * pixelRatio),
    1 / (window.innerHeight * pixelRatio)
  );
  composer.addPass(fxaaPass);

  scene.environment = createUnderwaterEnvironment();
  state.details.environment = '项目自产水下辐照环境 · 蓝绿水面/深蓝下半球';
  addEvent('underwater-environment-ready', { width: 128, height: 64 });

  scene.add(new THREE.HemisphereLight(0xa9ecff, 0x020713, 1.75));
  sunlight = new THREE.DirectionalLight(0xc8f5ff, 3.8);
  sunlight.position.set(-2.8, 7.5, 5);
  scene.add(sunlight);
  coralBounce = new THREE.PointLight(0xf2a17f, 4.2, 9, 2);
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

function ecologyRendererResponse(type, requestId, program, directive = null, outcome = {}) {
  return JSON.stringify({
    version: 1,
    type,
    requestId,
    sceneId: program.sceneId,
    programId: program.id,
    visitId: directive?.visitId ?? '',
    visitOrdinal: directive?.visitOrdinal ?? 0,
    directiveId: directive?.id ?? '',
    routeVariantId: outcome.routeVariantId ?? '',
    cameraWriteCount: outcome.cameraWriteCount ?? 0,
    automaticSelectionCount: outcome.automaticSelectionCount ?? 0,
    heroRouteWriteCount: outcome.heroRouteWriteCount ?? 0,
    visibleFrameCount: outcome.visibleFrameCount ?? 0
  });
}

function attachLayeredEcologyDirector() {
  if (ecologyDirector || !speciesSystem || !habitat || !activeSceneContract || !queuedEcologyProgram) return;
  ecologyDirector = createLayeredEcologyDirector({
    speciesSystem,
    habitat,
    sceneContract: activeSceneContract,
    eventReporter: reportEcologyRuntimeEvent,
    readObserverState: () => ({
      userViewRevision: state.localObservation.viewRevision,
      selectionCount: state.selectionCount
    })
  });
  const configured = ecologyDirector.configure(queuedEcologyProgram);
  state.ecology.phase = 'active';
  state.ecology.programId = queuedEcologyProgram.id;
  state.ecology.rendererAttached = true;
  reportEcologyRuntimeEvent({
    version: 1,
    type: 'layered-ecology-renderer-ready',
    eventId: `light-shallows.ecology.renderer-ready.${Date.now()}`,
    sceneId: activeSceneContract.id,
    programId: queuedEcologyProgram.id,
    layerKinds: configured.layerKinds
  });
  const directives = [...queuedEcologyDirectives];
  queuedEcologyDirectives = [];
  directives.forEach((directive) => ecologyDirector.apply(directive));
}

function configureLayeredEcology(program, requestId) {
  if (!activeSceneContract || program?.sceneId !== activeSceneContract.id) {
    throw new Error('分层生态程序必须在已装配的当前场景内配置。');
  }
  queuedEcologyProgram = program;
  const attachedBeforeConfiguration = Boolean(ecologyDirector);
  attachLayeredEcologyDirector();
  state.ecology.phase = ecologyDirector ? 'active' : 'waiting-renderer';
  state.ecology.programId = program.id;
  if (ecologyDirector && attachedBeforeConfiguration) {
    const configured = ecologyDirector.configure(program);
    state.ecology.rendererAttached = true;
    reportEcologyRuntimeEvent({
      version: 1,
      type: 'layered-ecology-renderer-ready',
      eventId: `light-shallows.ecology.renderer-ready.${Date.now()}`,
      sceneId: activeSceneContract.id,
      programId: program.id,
      layerKinds: configured.layerKinds
    });
  }
  return ecologyRendererResponse('layered-ecology-ready', requestId, program);
}

function applyLayeredEcologyDirective(directive, requestId) {
  if (!queuedEcologyProgram || directive?.programId !== queuedEcologyProgram.id ||
      directive.sceneId !== activeSceneContract?.id) {
    throw new Error('生态指令不属于当前已配置的浅海程序。');
  }
  state.ecology.visitId = directive.visitId;
  state.ecology.visitOrdinal = directive.visitOrdinal;
  if (!ecologyDirector) {
    queuedEcologyDirectives.push(directive);
    return ecologyRendererResponse('ecology-directive-applied', requestId, queuedEcologyProgram, directive, {
      routeVariantId: directive.kind === 'vary-routes'
        ? `light-shallows.route.visit-${directive.visitOrdinal}.seed-${directive.variantSeed}`
        : ''
    });
  }
  const outcome = ecologyDirector.apply(directive);
  return ecologyRendererResponse('ecology-directive-applied', requestId, queuedEcologyProgram, directive, outcome);
}

async function loadSceneAssets() {
  setCheck('glb', 'running', '正在加载 10 种浅海生物与动态三维栖息地');
  const loader = new GLTFLoader();
  const textureLoader = new THREE.TextureLoader();
  const directionImage = await loadDirectionPlate();
  [speciesSystem, habitat] = await Promise.all([
    loadShallowSpeciesSystem({ scene, camera, loader, textureLoader }),
    loadShallowHabitat({ scene, loader, textureLoader, directionImage })
  ]);
  heroFish = speciesSystem.hero?.node ?? null;
  heroCoral = habitat.heroCoral;
  attachLayeredEcologyDirector();
  const ecosystemReport = speciesSystem.report();
  const habitatReport = habitat.report();
  if (ecosystemReport.speciesCount < 10) throw new Error(`浅海生物只有 ${ecosystemReport.speciesCount} 种`);
  const riggedHero = ecosystemReport.riggedHero;
  if (ecosystemReport.heroSpeciesId !== 'caribbean-reef-shark' ||
      !riggedHero || riggedHero.scientificName !== 'Carcharhinus perezi' ||
      riggedHero.fidelity !== 'rigged-anatomical-reconstruction' ||
      riggedHero.renderedTriangles < 21000 || riggedHero.skinnedMeshCount < 2 ||
      riggedHero.skinJointCount < 30 || riggedHero.animationTrackCount < 30 ||
      riggedHero.clipDurationSeconds < 2 || riggedHero.texturedMeshPartCount < 2 ||
      !riggedHero.preservesSourceUv || riggedHero.framing !== 'full-silhouette' ||
      !ecosystemReport.embeddedPbrHero || ecosystemReport.skinnedSpecies.length < 3 ||
      ecosystemReport.proceduralFinMotionSpeciesCount < 7 ||
      ecosystemReport.baseColorBackscatterSpeciesCount < 7) {
    throw new Error('骨骼主角鱼的物种、动画、材质或完整轮廓契约没有达到 G1 要求');
  }
  if (ecosystemReport.underwaterOptics.model !== 'view-dependent-albedo-scatter-v1' ||
      ecosystemReport.underwaterOptics.albedoDrivenSpeciesCount < 7 ||
      ecosystemReport.underwaterOptics.viewDependentScatterSpeciesCount < 7) {
    throw new Error('程序化鱼群的视角散射或真实贴图保真没有达到 G1 契约');
  }
  if (ecosystemReport.geometryRefinement.refinedFishSpeciesCount < 6 ||
      ecosystemReport.geometryRefinement.minimumRenderedTriangles < 1500 ||
      !ecosystemReport.geometryRefinement.sharedGeometryPerSpecies ||
      !ecosystemReport.geometryRefinement.preservesSourceUv) {
    throw new Error('非主角鱼的平滑细分、共享几何或原始 UV 保真没有达到 G1 契约');
  }
  if (!ecosystemReport.speedCoupledTailCadence || !ecosystemReport.fixedBodyScale) {
    throw new Error('鱼群仍存在固定尾频或整体缩放动画');
  }
  if (ecosystemReport.biomechanicalGait.travelingWaveSpeciesCount < 8 ||
      ecosystemReport.biomechanicalGait.bodyCaudalSpeciesCount < 7 ||
      ecosystemReport.biomechanicalGait.pectoralPropulsionSpeciesCount < 1 ||
      ecosystemReport.biomechanicalGait.burstCoastSpeciesCount < 7 ||
      !ecosystemReport.biomechanicalGait.lengthPreservingCrossSectionBend ||
      !ecosystemReport.biomechanicalGait.normalAwareBend) {
    throw new Error('鱼群的后传体波、胸鳍推进或截面弯曲没有达到 G1 契约');
  }
  if (habitatReport.parallaxLayers < 3 || !habitatReport.dynamicCaustics ||
      !habitatReport.dynamicBackdropFlow || habitatReport.backgroundRefractionOctaves < 2 ||
      !habitatReport.movingIrradianceField) {
    throw new Error('动态三维栖息地没有完成视差、水流或焦散契约');
  }
  reefPlate.classList.add('realtime-3d-ready');
  ecosystemContract.textContent = `浅海生态 ${ecosystemReport.speciesCount} 种 · ${ecosystemReport.individualCount} 个生物 · ` +
    `${ecosystemReport.locomotionProfiles.length} 类真实运动 · 骨骼主角鱼 ${riggedHero.renderedTriangles} 面 · ` +
    `${riggedHero.skinJointCount} 根骨骼 · ${riggedHero.animationTrackCount} 条动画轨 · ` +
    `${ecosystemReport.skinnedSpecies.length} 种骨骼动画 · ` +
    `${ecosystemReport.proceduralFinMotionSpeciesCount} 种程序化鱼鳍动画 · ` +
    `${ecosystemReport.geometryRefinement.refinedFishSpeciesCount} 种低模鱼已平滑细分 · ` +
    `${ecosystemReport.underwaterOptics.viewDependentScatterSpeciesCount} 种鱼视角散射补光 · ` +
    `${ecosystemReport.biomechanicalGait.travelingWaveSpeciesCount} 种生物力学游姿 · burst–coast`;
  habitatContract.textContent = `动态三维栖息地已就绪 · ${habitatReport.parallaxLayers} 层视差 · ` +
    `水体折射、移动辐照与珊瑚摆动`;
  setCheck('glb', 'passed', `${ecosystemReport.speciesCount} 种 / ${ecosystemReport.individualCount} 个真实生物 · ${ecosystemReport.skinnedSpecies.length} 种骨骼动画 · 4 层三维视差 · 动态焦散/海扇/海草`);
  addEvent('g1-assets-ready', {
    speciesCount: ecosystemReport.speciesCount,
    individualCount: ecosystemReport.individualCount,
    skinnedSpecies: ecosystemReport.skinnedSpecies,
    heroSpeciesId: ecosystemReport.heroSpeciesId,
    heroTriangleCount: ecosystemReport.heroTriangleCount,
    riggedHero: ecosystemReport.riggedHero,
    proceduralFinMotionSpeciesCount: ecosystemReport.proceduralFinMotionSpeciesCount,
    baseColorBackscatterSpeciesCount: ecosystemReport.baseColorBackscatterSpeciesCount,
    underwaterOptics: ecosystemReport.underwaterOptics,
    geometryRefinement: ecosystemReport.geometryRefinement,
    biomechanicalGait: ecosystemReport.biomechanicalGait,
    speedCoupledTailCadence: ecosystemReport.speedCoupledTailCadence,
    locomotionProfiles: ecosystemReport.locomotionProfiles,
    habitat: habitatReport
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

function verifyMotionContract(attempt = 0) {
  if (!state.g1Ready || !speciesSystem) return;
  const ecosystemReport = speciesSystem.report();
  const tailCadenceSpread = ecosystemReport.observedTailCadenceMultiplierRange[1] -
    ecosystemReport.observedTailCadenceMultiplierRange[0];
  const pectoralEffortSpread = ecosystemReport.observedPectoralEffortRange[1] -
    ecosystemReport.observedPectoralEffortRange[0];
  const motionReady = ecosystemReport.movingSpeciesCount === ecosystemReport.speciesCount &&
    ecosystemReport.visibleSpeciesCount === ecosystemReport.speciesCount &&
    ecosystemReport.biomechanicalGait.burstCoastTransitionCount >= 2 &&
    ecosystemReport.biomechanicalGait.maximumObservedBankDegrees >= 0.05 &&
    tailCadenceSpread >= 0.15 && pectoralEffortSpread >= 0.15;
  if (motionReady) {
    motionContract.textContent = `${ecosystemReport.speciesCount} 种生物均已产生可测三维运动 · ` +
      `${ecosystemReport.speciesCount} 种均进入真机镜头`;
    addEvent('g1-motion-contract-passed', { ecosystem: ecosystemReport, attempt });
    // Keep the range evidence on a compact line. Full scene reports can exceed
    // HarmonyOS hilog's per-line payload once high-detail asset metadata grows.
    console.info(`[DEEPSEA_G1_MOTION_TELEMETRY] ${JSON.stringify({
      observedTailCadenceMultiplierRange: ecosystemReport.observedTailCadenceMultiplierRange,
      observedPectoralEffortRange: ecosystemReport.observedPectoralEffortRange,
      burstCoastTransitionCount: ecosystemReport.biomechanicalGait.burstCoastTransitionCount,
      movingSpeciesCount: ecosystemReport.movingSpeciesCount,
      visibleSpeciesCount: ecosystemReport.visibleSpeciesCount
    })}`);
    publishReport('motion-settled');
    return;
  }
  if (attempt < 18) {
    motionContract.textContent = `正在等待真实渲染进度 · ` +
      `${ecosystemReport.movingSpeciesCount}/${ecosystemReport.speciesCount} 种产生位移 · ` +
      `${ecosystemReport.biomechanicalGait.burstCoastTransitionCount} 次节律切换 · ` +
      `尾频跨度 ${tailCadenceSpread.toFixed(3)} · 胸鳍跨度 ${pectoralEffortSpread.toFixed(3)}`;
    if (attempt % 4 === 0) addEvent('g1-motion-contract-pending', { ecosystem: ecosystemReport, attempt });
    window.setTimeout(() => verifyMotionContract(attempt + 1), 500);
    return;
  }
  const message = `真机采样：${ecosystemReport.movingSpeciesCount}/${ecosystemReport.speciesCount} 种产生位移，` +
    `${ecosystemReport.visibleSpeciesCount}/${ecosystemReport.speciesCount} 种进入镜头，` +
    `${ecosystemReport.biomechanicalGait.burstCoastTransitionCount} 次节律切换，` +
    `尾频跨度 ${tailCadenceSpread.toFixed(3)}，胸鳍跨度 ${pectoralEffortSpread.toFixed(3)}，` +
    `最大侧倾 ${ecosystemReport.biomechanicalGait.maximumObservedBankDegrees}°`;
  console.error(`[DEEPSEA_G1_MOTION_CONTRACT_FAILED] ${message}`);
  motionContract.textContent = message;
  state.g1Ready = false;
  setCheck('glb', 'failed', message);
  addEvent('g1-motion-contract-failed', { ecosystem: ecosystemReport, attempt });
  publishReport('motion-failed');
}

function isObservationFocusActive() {
  return state.observationFocus.phase === 'active' && state.observationFocus.requestId.length > 0;
}

function isObservationCardActive() {
  return state.observationCard.phase === 'visible' && Boolean(state.observationCard.card);
}

function isScienceSheetActive() {
  return state.scienceSheet.phase === 'visible' && Boolean(state.scienceSheet.sheet);
}

function isStableObservationCardId(value) {
  return typeof value === 'string' && /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(value);
}

function isEditorialCardText(value, maximumLength) {
  return typeof value === 'string' && value.trim().length > 0 && value.trim().length <= maximumLength;
}

function isValidObservationCard(card) {
  return Boolean(card) && card.version === OBSERVATION_CARD_VERSION &&
    isStableObservationCardId(card.cardId) && isStableObservationCardId(card.requestId) &&
    typeof card.sceneId === 'string' && card.sceneId === activeSceneContract?.id &&
    isStableObservationCardId(card.targetId) && ['hero', 'group', 'phenomenon'].includes(card.targetKind) &&
    card.cardId === `observation-card.${card.requestId}` &&
    isEditorialCardText(card.name, 36) && isEditorialCardText(card.environment, 72) &&
    isEditorialCardText(card.feature, 120) && isEditorialCardText(card.questionPrompt, 120) &&
    isStableObservationCardId(card.scienceActionId) && isStableObservationCardId(card.questionActionId);
}

function isValidScienceSheet(sheet) {
  return Boolean(sheet) && sheet.version === SCIENCE_SHEET_VERSION &&
    isStableObservationCardId(sheet.sheetId) && isStableObservationCardId(sheet.cardId) &&
    isStableObservationCardId(sheet.requestId) && typeof sheet.sceneId === 'string' &&
    sheet.sceneId === activeSceneContract?.id && isStableObservationCardId(sheet.targetId) &&
    isEditorialCardText(sheet.targetName, 36) && isStableObservationCardId(sheet.actionId) &&
    isStableObservationCardId(sheet.recordId) && isStableObservationCardId(sheet.contentId) &&
    isEditorialCardText(sheet.scientificName, 96) && isEditorialCardText(sheet.typicalDepth, 96) &&
    isStableObservationCardId(sheet.sourceId) && isEditorialCardText(sheet.sourceName, 160) &&
    typeof sheet.sourceUrl === 'string' && /^https:\/\/[^\s]+$/i.test(sheet.sourceUrl) &&
    typeof sheet.updatedAt === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(sheet.updatedAt) &&
    ['approved-for-release', 'internal-only'].includes(sheet.reviewStatus) &&
    isEditorialCardText(sheet.editorialContext, 160) && sheet.editorialContext.includes('策展') &&
    sheet.editorialContext.includes('不表示') && sheet.sheetId === `science-sheet.${sheet.cardId}`;
}

function observationCardPoseSnapshot() {
  const pose = state.localObservation.pose;
  if (!pose || !Number.isFinite(pose.yawDegrees) || !Number.isFinite(pose.distance)) return null;
  return {
    yawDegrees: Number(pose.yawDegrees.toFixed(4)),
    distance: Number(pose.distance.toFixed(4))
  };
}

function isSameObservationCardPose(first, second) {
  return Boolean(first) && Boolean(second) && first.yawDegrees === second.yawDegrees && first.distance === second.distance;
}

function isValidObservationFocusPlan(plan) {
  return Boolean(plan) && plan.version === OBSERVATION_FOCUS_VERSION &&
    typeof plan.requestId === 'string' && plan.requestId.length > 0 &&
    typeof plan.sceneId === 'string' && plan.sceneId === activeSceneContract?.id &&
    typeof plan.targetId === 'string' && plan.targetId.length > 0 &&
    ['hero', 'group', 'phenomenon'].includes(plan.targetKind) &&
    Number.isInteger(plan.scanDurationMs) && plan.scanDurationMs >= 300 && plan.scanDurationMs <= 1000 &&
    Number.isInteger(plan.followDurationMs) && plan.followDurationMs >= 1200 && plan.followDurationMs <= 4000 &&
    Number.isFinite(plan.maximumZoomDelta) && plan.maximumZoomDelta > 0 && plan.maximumZoomDelta <= 0.8 &&
    plan.preservesUserPose === true && plan.allowsPinchZoom === true && plan.allowsSelectionMenu === false;
}

function observationTargetPosition(targetId) {
  const sceneObject = activeSceneContract?.objects.find((candidate) => candidate.id === targetId);
  if (sceneObject?.speciesId) return speciesSystem?.representativePositionForSpecies(sceneObject.speciesId) ?? null;
  if (targetId === 'light-shallows.caustics') return new THREE.Vector3(-0.52, 1.08, -2.6);
  if (targetId === 'light-shallows.surface-current') return new THREE.Vector3(0.82, 1.42, -3.1);
  return null;
}

/**
 * 卡片使用不参与 CSS transform 的布局顶点判断主体是否仍在其上方。F-040
 * 已把确认对象留在中部，这里把这一视觉承诺转成可审计的 renderer 回执。
 */
function isPrimarySubjectClearOfObservationCard(card) {
  const targetPosition = observationTargetPosition(card.targetId);
  if (!targetPosition || !camera || !observationCard || !observationCardPanel) return false;
  const projected = targetPosition.clone().project(camera);
  if (projected.z < -1 || projected.z > 1) return false;
  const targetY = (-projected.y * 0.5 + 0.5) * window.innerHeight;
  const cardTop = observationCard.offsetTop + observationCardPanel.offsetTop;
  return targetY < cardTop - 16;
}

function presentObservationCard(card) {
  if (!isValidObservationCard(card)) throw new Error('观察卡命令越出渲染器边界。');
  if (isObservationFocusActive()) throw new Error('观察聚焦尚未完成，不能提前显示观察卡。');
  if (isObservationCardActive()) throw new Error('上一张观察卡尚未收起。');
  const pose = observationCardPoseSnapshot();
  if (!pose || !isLocalObservationActive()) throw new Error('观察卡缺少可保持的用户观察位置。');
  if (!observationCard || !observationCardPanel || !observationCardEnvironment || !observationCardName ||
      !observationCardFeature || !observationCardQuestion || !observationCardScience || !observationCardQuestionAction) {
    throw new Error('观察卡 DOM 尚未就绪。');
  }
  observationCardEnvironment.textContent = card.environment;
  observationCardName.textContent = card.name;
  observationCardFeature.textContent = card.feature;
  observationCardQuestion.textContent = card.questionPrompt;
  observationCardScience.setAttribute('aria-label', `查看${card.name}的科学资料`);
  observationCardQuestionAction.setAttribute('aria-label', `向${card.name}提问`);
  state.observationCard = {
    phase: 'visible',
    card,
    presentedViewRevision: state.localObservation.viewRevision,
    presentedPose: pose
  };
  observationCard.classList.add('active');
  observationCard.setAttribute('aria-hidden', 'false');
  hotspot.style.pointerEvents = 'none';
  gestureCopy.style.opacity = '0';
  const primarySubjectClear = isPrimarySubjectClearOfObservationCard(card);
  if (!primarySubjectClear) {
    observationCard.classList.remove('active');
    observationCard.setAttribute('aria-hidden', 'true');
    hotspot.style.pointerEvents = '';
    gestureCopy.style.opacity = '';
    state.observationCard = { phase: 'hidden', card: null, presentedViewRevision: 0, presentedPose: null };
    throw new Error('底部观察卡会遮挡当前主体。');
  }
  addEvent('observation-card-presented', {
    cardId: card.cardId,
    targetId: card.targetId,
    targetKind: card.targetKind,
    userViewRevision: state.localObservation.viewRevision,
    primarySubjectClear
  });
  detail.textContent = `正在观察：${card.name}`;
  return {
    version: OBSERVATION_CARD_VERSION,
    type: 'observation-card-presented',
    cardId: card.cardId,
    requestId: card.requestId,
    sceneId: card.sceneId,
    targetId: card.targetId,
    nameVisible: true,
    environmentVisible: true,
    featureVisible: true,
    scienceEntryVisible: true,
    questionEntryVisible: true,
    primarySubjectClear,
    userViewRevision: state.localObservation.viewRevision
  };
}

function dismissObservationCard(dismissal) {
  if (!isObservationCardActive() || isScienceSheetActive() || !['blank-tap', 'swipe-down'].includes(dismissal)) return false;
  const active = state.observationCard;
  const card = active.card;
  const poseAfter = observationCardPoseSnapshot();
  const userViewRevisionAfter = state.localObservation.viewRevision;
  const preservedPose = isSameObservationCardPose(active.presentedPose, poseAfter) &&
    active.presentedViewRevision === userViewRevisionAfter;
  observationCard?.classList.remove('active');
  observationCard?.setAttribute('aria-hidden', 'true');
  hotspot.style.pointerEvents = '';
  gestureCopy.style.opacity = '';
  state.observationCard = { phase: 'hidden', card: null, presentedViewRevision: 0, presentedPose: null };
  const event = {
    version: OBSERVATION_CARD_VERSION,
    type: 'observation-card-dismissed',
    cardId: card.cardId,
    requestId: card.requestId,
    sceneId: card.sceneId,
    targetId: card.targetId,
    dismissal,
    userViewRevisionBefore: active.presentedViewRevision,
    userViewRevisionAfter,
    cardVisible: false,
    preservedPose
  };
  addEvent('observation-card-dismissed', event);
  if (window.deepSeaNative?.reportEvent) window.deepSeaNative.reportEvent(JSON.stringify(event));
  detail.textContent = '回到纯海洋';
  return preservedPose;
}

function requestObservationCardAction(action) {
  if (!isObservationCardActive() || isScienceSheetActive() || (action !== 'science' && action !== 'question')) return false;
  const card = state.observationCard.card;
  const actionId = action === 'science' ? card.scienceActionId : card.questionActionId;
  const event = {
    version: OBSERVATION_CARD_VERSION,
    type: 'observation-card-action-requested',
    cardId: card.cardId,
    requestId: card.requestId,
    sceneId: card.sceneId,
    targetId: card.targetId,
    action,
    actionId
  };
  addEvent('observation-card-action-requested', event);
  if (window.deepSeaNative?.reportEvent) window.deepSeaNative.reportEvent(JSON.stringify(event));
  return true;
}

function scienceSheetReviewCopy(reviewStatus) {
  return reviewStatus === 'approved-for-release'
    ? '已审核 · 发布候选'
    : '内部竞赛审核已通过 · 尚未进入发布资格';
}

function presentScienceSheet(sheet) {
  if (!isValidScienceSheet(sheet)) throw new Error('科学展开层命令越出渲染器边界。');
  if (!isObservationCardActive()) throw new Error('科学资料必须从当前观察卡主动进入。');
  if (isScienceSheetActive()) throw new Error('上一份科学资料尚未返回观察卡。');
  const cardState = state.observationCard;
  const card = cardState.card;
  if (!card || sheet.cardId !== card.cardId || sheet.requestId !== card.requestId ||
      sheet.sceneId !== card.sceneId || sheet.targetId !== card.targetId || sheet.actionId !== card.scienceActionId) {
    throw new Error('科学资料没有归属到当前观察卡。');
  }
  const pose = observationCardPoseSnapshot();
  if (!pose || !isSameObservationCardPose(cardState.presentedPose, pose) ||
      cardState.presentedViewRevision !== state.localObservation.viewRevision) {
    throw new Error('科学资料展开前用户观察位置已经改变。');
  }
  if (!scienceSheet || !scienceSheetTarget || !scienceSheetScientificName || !scienceSheetTypicalDepth ||
      !scienceSheetSourceName || !scienceSheetUpdatedAt || !scienceSheetReviewStatus || !scienceSheetSourceLink ||
      !scienceSheetSourceUrl || !scienceSheetEditorialContext || !scienceSheetClose) {
    throw new Error('科学展开层 DOM 尚未就绪。');
  }
  scienceSheetTarget.textContent = sheet.targetName;
  scienceSheetScientificName.textContent = sheet.scientificName;
  scienceSheetTypicalDepth.textContent = sheet.typicalDepth;
  scienceSheetSourceName.textContent = sheet.sourceName;
  scienceSheetUpdatedAt.textContent = sheet.updatedAt;
  scienceSheetReviewStatus.textContent = scienceSheetReviewCopy(sheet.reviewStatus);
  scienceSheetSourceLink.href = sheet.sourceUrl;
  scienceSheetSourceLink.setAttribute('aria-label', `查看${sheet.targetName}的离线出处链接`);
  scienceSheetSourceUrl.textContent = `离线收录出处：${sheet.sourceUrl}`;
  scienceSheetEditorialContext.textContent = sheet.editorialContext;
  state.scienceSheet = {
    phase: 'visible',
    sheet,
    presentedViewRevision: state.localObservation.viewRevision,
    presentedPose: pose
  };
  observationCard?.classList.add('science-expanded');
  observationCard?.setAttribute('aria-hidden', 'true');
  scienceSheet.classList.add('active');
  scienceSheet.setAttribute('aria-hidden', 'false');
  addEvent('science-sheet-presented', {
    sheetId: sheet.sheetId,
    cardId: sheet.cardId,
    contentId: sheet.contentId,
    targetId: sheet.targetId,
    userViewRevision: state.localObservation.viewRevision
  });
  detail.textContent = `科学资料：${sheet.targetName}`;
  return {
    version: SCIENCE_SHEET_VERSION,
    type: 'science-sheet-presented',
    sheetId: sheet.sheetId,
    cardId: sheet.cardId,
    requestId: sheet.requestId,
    sceneId: sheet.sceneId,
    targetId: sheet.targetId,
    scientificNameVisible: true,
    typicalDepthVisible: true,
    sourceNameVisible: true,
    sourceLinkVisible: true,
    updatedAtVisible: true,
    reviewStatusVisible: true,
    editorialContextVisible: true,
    cardVisible: true,
    sheetVisible: true,
    userViewRevision: state.localObservation.viewRevision
  };
}

function dismissScienceSheet() {
  if (!isScienceSheetActive() || !isObservationCardActive()) return false;
  const active = state.scienceSheet;
  const sheet = active.sheet;
  const card = state.observationCard.card;
  const poseAfter = observationCardPoseSnapshot();
  const userViewRevisionAfter = state.localObservation.viewRevision;
  const preservedPose = Boolean(sheet) && Boolean(card) && sheet.cardId === card.cardId &&
    isSameObservationCardPose(active.presentedPose, poseAfter) &&
    active.presentedViewRevision === userViewRevisionAfter &&
    isSameObservationCardPose(state.observationCard.presentedPose, poseAfter) &&
    state.observationCard.presentedViewRevision === userViewRevisionAfter;
  if (!preservedPose) throw new Error('科学资料关闭前用户观察位置已经改变。');
  scienceSheet?.classList.remove('active');
  scienceSheet?.setAttribute('aria-hidden', 'true');
  observationCard?.classList.remove('science-expanded');
  observationCard?.setAttribute('aria-hidden', 'false');
  state.scienceSheet = { phase: 'hidden', sheet: null, presentedViewRevision: 0, presentedPose: null };
  const event = {
    version: SCIENCE_SHEET_VERSION,
    type: 'science-sheet-dismissed',
    sheetId: sheet.sheetId,
    cardId: sheet.cardId,
    requestId: sheet.requestId,
    sceneId: sheet.sceneId,
    targetId: sheet.targetId,
    userViewRevisionBefore: active.presentedViewRevision,
    userViewRevisionAfter,
    cardVisible: true,
    sheetVisible: false
  };
  addEvent('science-sheet-dismissed', event);
  if (window.deepSeaNative?.reportEvent) window.deepSeaNative.reportEvent(JSON.stringify(event));
  detail.textContent = `继续观察：${sheet.targetName}`;
  return true;
}

function requestScienceSourceLink() {
  if (!isScienceSheetActive()) return false;
  const sheet = state.scienceSheet.sheet;
  const event = {
    version: SCIENCE_SHEET_VERSION,
    type: 'science-source-link-requested',
    sheetId: sheet.sheetId,
    cardId: sheet.cardId,
    requestId: sheet.requestId,
    sceneId: sheet.sceneId,
    targetId: sheet.targetId,
    sourceId: sheet.sourceId,
    sourceUrl: sheet.sourceUrl
  };
  addEvent('science-source-link-requested', event);
  if (window.deepSeaNative?.reportEvent) window.deepSeaNative.reportEvent(JSON.stringify(event));
  detail.textContent = '已确认离线出处链接；联网时可在浏览器查看。';
  return true;
}

function updateObservationFocusVisual(targetPosition) {
  if (!observationFocus) return;
  let x = window.innerWidth * 0.5;
  let y = window.innerHeight * 0.44;
  if (targetPosition && camera) {
    const projected = targetPosition.clone().project(camera);
    if (projected.z >= -1 && projected.z <= 1) {
      x = THREE.MathUtils.clamp((projected.x * 0.5 + 0.5) * window.innerWidth, 38, window.innerWidth - 38);
      y = THREE.MathUtils.clamp((-projected.y * 0.5 + 0.5) * window.innerHeight, 50, window.innerHeight - 76);
    }
  }
  observationFocus.style.left = `${x}px`;
  observationFocus.style.top = `${y}px`;
}

function hideObservationFocusVisual() {
  observationFocus?.classList.remove('active');
  observationFocus?.setAttribute('aria-hidden', 'true');
  gestureCopy.style.opacity = '';
}

function reportObservationFocusCompleted(reason) {
  const focus = state.observationFocus;
  if (focus.completionReported || focus.requestId.length === 0) return;
  focus.completionReported = true;
  const event = {
    version: OBSERVATION_FOCUS_VERSION,
    type: 'observation-focus-completed',
    requestId: focus.requestId,
    sceneId: focus.sceneId,
    targetId: focus.targetId,
    targetKind: focus.targetKind,
    zoomGestureCount: focus.zoomGestureCount,
    // 只记录用户 pinch 写入的 local pose；聚焦本身不写 F-012 的用户姿态。
    automaticPoseWrites: 0,
    returnedControl: true,
    // 观察卡由 F-041 在这个明确完成事件之后接入，F-040 绝不提前请求它。
    cardRequested: false,
    completionReason: reason
  };
  addEvent('observation-focus-completed', event);
  if (window.deepSeaNative?.reportEvent) window.deepSeaNative.reportEvent(JSON.stringify(event));
}

function finishObservationFocus(reason = 'elapsed') {
  if (!isObservationFocusActive()) return;
  reportObservationFocusCompleted(reason);
  state.observationFocus.phase = 'idle';
  hideObservationFocusVisual();
}

function beginObservationFocus(plan) {
  if (!isValidObservationFocusPlan(plan)) throw new Error('观察聚焦计划越出渲染器边界。');
  const knownObject = activeSceneContract?.objects.find((sceneObject) => sceneObject.id === plan.targetId);
  const knownPhenomenon = activeSceneContract?.phenomena.find((phenomenon) => phenomenon.id === plan.targetId);
  if (!knownObject && !knownPhenomenon) throw new Error('观察聚焦命令引用了未知目标。');
  if ((plan.targetKind === 'phenomenon') !== Boolean(knownPhenomenon)) {
    throw new Error('观察聚焦目标类别与场景契约不一致。');
  }
  // 连续点选时旧的短时反馈直接让位给新的用户意图；不把旧事件误报为当前完成。
  if (isObservationFocusActive()) hideObservationFocusVisual();
  state.observationFocus = {
    phase: 'active',
    requestId: plan.requestId,
    sceneId: plan.sceneId,
    targetId: plan.targetId,
    targetKind: plan.targetKind,
    startedAt: Date.now(),
    scanDurationMs: plan.scanDurationMs,
    followDurationMs: plan.followDurationMs,
    maximumZoomDelta: plan.maximumZoomDelta,
    zoomDistanceDelta: 0,
    zoomGestureCount: 0,
    pinchInputSource: '',
    completionReported: false
  };
  observationFocus?.classList.add('active');
  observationFocus?.setAttribute('aria-hidden', 'false');
  gestureCopy.style.opacity = '0';
  addEvent('observation-focus-started', {
    requestId: plan.requestId,
    targetId: plan.targetId,
    targetKind: plan.targetKind
  });
  detail.textContent = '正在确认观察对象';
}

function applyObservationFocusPinchZoom(distanceDeltaPx, inputSource) {
  if (!isObservationFocusActive() || !isLocalObservationActive() || !Number.isFinite(distanceDeltaPx) ||
      !['pointer', 'touch'].includes(inputSource)) return false;
  const focus = state.observationFocus;
  // Chromium may emit PointerEvent、TouchEvent，或两者。只让第一个实际改写
  // 用户 pose 的输入流拥有这一次 pinch，避免同一笔真手势被累计两次。
  if (focus.pinchInputSource && focus.pinchInputSource !== inputSource) return false;
  const pose = state.localObservation.pose;
  const space = state.localObservation.space;
  if (!pose || !space) return false;
  const desiredDelta = THREE.MathUtils.clamp(
    focus.zoomDistanceDelta - distanceDeltaPx * 0.0042,
    -focus.maximumZoomDelta,
    focus.maximumZoomDelta
  );
  const requestedPoseDistance = pose.distance + desiredDelta - focus.zoomDistanceDelta;
  const nextDistance = THREE.MathUtils.clamp(requestedPoseDistance, space.minimumDistance, space.maximumDistance);
  const appliedDelta = nextDistance - pose.distance;
  if (Math.abs(appliedDelta) < 0.002) return false;
  focus.pinchInputSource = inputSource;
  focus.zoomDistanceDelta += appliedDelta;
  focus.zoomGestureCount += 1;
  state.localObservation.pose = { yawDegrees: pose.yawDegrees, distance: nextDistance };
  state.localObservation.viewRevision += 1;
  addEvent('observation-focus-pinch-zoom', {
    distance: Number(nextDistance.toFixed(3)),
    zoomDistanceDelta: Number(focus.zoomDistanceDelta.toFixed(3)),
    zoomGestureCount: focus.zoomGestureCount,
    viewRevision: state.localObservation.viewRevision
  });
  // 聚焦的生态响应由 F-030 的 attention contract 处理；pinch 是 F-040 内的
  // 用户缩放，不得伪装为一段新的横向 dwell。
  return true;
}

function receiveRendererCommand(rawCommand) {
  let requestId = 'unknown-renderer-request';
  let failureMarker = 'DEEPSEA_F005_RENDERER_COMMAND_FAILED';
  try {
    const command = JSON.parse(rawCommand);
    requestId = command.requestId ?? requestId;
    if (typeof command.type === 'string' &&
        (command.type === 'configure-layered-ecology' || command.type === 'apply-ecology-directive')) {
      failureMarker = 'DEEPSEA_F030_ECOLOGY_COMMAND_FAILED';
    }
    if (command.type === 'begin-observation-focus') {
      failureMarker = 'DEEPSEA_F040_FOCUS_COMMAND_FAILED';
    }
    if (command.type === 'present-observation-card') {
      failureMarker = 'DEEPSEA_F041_CARD_COMMAND_FAILED';
    }
    if (command.type === 'present-science-sheet') {
      failureMarker = 'DEEPSEA_F042_SHEET_COMMAND_FAILED';
    }
    if (command.version !== 1 || typeof command.type !== 'string' ||
        typeof command.requestId !== 'string' || typeof command.sceneId !== 'string') {
      throw new Error('渲染器命令缺少版本化 envelope。');
    }
    if (command.type === 'load-scene') {
      const sceneDocument = command.scene;
      if (!sceneDocument || sceneDocument.version !== 1 || sceneDocument.id !== command.sceneId ||
          !Array.isArray(sceneDocument.objects) || !Array.isArray(sceneDocument.hotspots) ||
          !Array.isArray(sceneDocument.cameraPaths)) {
        throw new Error('场景命令缺少有效场景数据。');
      }
      activeSceneContract = sceneDocument;
      addEvent('renderer-scene-loaded', { sceneId: sceneDocument.id, requestId: command.requestId });
      return JSON.stringify({
        version: 1,
        type: 'scene-loaded',
        requestId: command.requestId,
        sceneId: sceneDocument.id,
        objectId: ''
      });
    }
    if (command.type === 'activate-local-observation') {
      if (command.sceneId !== command.space?.sceneId) {
        throw new Error('局部观察命令引用了不一致的场景。');
      }
      configureLocalObservation(command.space, 'native-command');
      return JSON.stringify({
        version: LOCAL_OBSERVATION_VERSION,
        type: 'local-observation-ready',
        requestId: command.requestId,
        sceneId: command.space.sceneId,
        objectId: ''
      });
    }
    if (command.type === 'configure-layered-ecology') {
      return configureLayeredEcology(command.program, command.requestId);
    }
    if (command.type === 'apply-ecology-directive') {
      return applyLayeredEcologyDirective(command.directive, command.requestId);
    }
    if (command.type === 'begin-observation-focus') {
      if (command.sceneId !== command.plan?.sceneId || command.objectId !== command.plan?.targetId ||
          command.requestId !== command.plan?.requestId) {
        throw new Error('观察聚焦命令的 envelope 与计划不一致。');
      }
      beginObservationFocus(command.plan);
      return JSON.stringify({
        version: OBSERVATION_FOCUS_VERSION,
        type: 'observation-focus-started',
        requestId: command.requestId,
        sceneId: command.sceneId,
        targetId: command.plan.targetId,
        targetKind: command.plan.targetKind
      });
    }
    if (command.type === 'present-observation-card') {
      if (command.sceneId !== command.card?.sceneId || command.objectId !== command.card?.targetId ||
          command.requestId !== command.card?.requestId) {
        throw new Error('观察卡命令的 envelope 与卡片内容不一致。');
      }
      return JSON.stringify(presentObservationCard(command.card));
    }
    if (command.type === 'present-science-sheet') {
      if (command.sceneId !== command.sheet?.sceneId || command.objectId !== command.sheet?.targetId ||
          command.requestId !== command.sheet?.requestId) {
        throw new Error('科学展开层命令的 envelope 与资料内容不一致。');
      }
      return JSON.stringify(presentScienceSheet(command.sheet));
    }
    if (command.type === 'focus-object') {
      const knownObject = activeSceneContract?.objects.find((sceneObject) => sceneObject.id === command.objectId);
      if (!knownObject || command.sceneId !== activeSceneContract?.id) throw new Error('聚焦命令引用了未知对象。');
      addEvent('renderer-object-focused', { sceneId: command.sceneId, objectId: command.objectId, requestId: command.requestId });
      return JSON.stringify({
        version: 1,
        type: 'object-focused',
        requestId: command.requestId,
        sceneId: command.sceneId,
        objectId: command.objectId
      });
    }
    throw new Error(`未知渲染器命令：${command.type}`);
  } catch (error) {
    const message = serializeError(error);
    console.error(`[${failureMarker}] ${JSON.stringify({ requestId, message })}`);
    return JSON.stringify({
      version: 1,
      type: 'renderer-error',
      requestId,
      sceneId: activeSceneContract?.id ?? '',
      objectId: ''
    });
  }
}

function objectIdForSpecies(speciesId) {
  return activeSceneContract?.objects.find((sceneObject) => sceneObject.speciesId === speciesId)?.id ?? null;
}

function addObservationCandidate(candidateById, targetId, proximity) {
  if (!targetId || !Number.isFinite(proximity) || proximity < 0 || proximity > 1) return;
  const previous = candidateById.get(targetId);
  if (previous === undefined || proximity < previous) candidateById.set(targetId, proximity);
}

function phenomenonCandidateAt(pointerContext) {
  if (!pointerContext || !(pointerContext.width > 0) || !(pointerContext.height > 0)) return null;
  const xRatio = pointerContext.x / pointerContext.width;
  const yRatio = pointerContext.y / pointerContext.height;
  if (yRatio <= 0.24 && xRatio >= 0.12 && xRatio <= 0.88) {
    return { targetId: 'light-shallows.surface-current', proximity: Number((yRatio / 0.24).toFixed(4)) };
  }
  if (yRatio <= 0.56) {
    return { targetId: 'light-shallows.caustics', proximity: Number((yRatio / 0.56).toFixed(4)) };
  }
  return null;
}

function collectObservationCandidates(instanceId, pointerContext) {
  const candidateById = new Map();
  const directlyHitObjectId = objectIdForSpecies(instanceId);
  if (directlyHitObjectId) addObservationCandidate(candidateById, directlyHitObjectId, 0);
  if (pointerContext && speciesSystem) {
    const nearbySpecies = speciesSystem.candidatesAtScreenPoint(
      pointerContext.x,
      pointerContext.y,
      pointerContext.width,
      pointerContext.height
    );
    nearbySpecies.forEach((candidate) => {
      addObservationCandidate(candidateById, objectIdForSpecies(candidate.speciesId), candidate.proximity);
    });
  }
  if (candidateById.size === 0) {
    const phenomenon = phenomenonCandidateAt(pointerContext);
    if (phenomenon) addObservationCandidate(candidateById, phenomenon.targetId, phenomenon.proximity);
  }
  return [...candidateById.entries()]
    .map(([targetId, proximity]) => ({ targetId, proximity }))
    .sort((left, right) => left.proximity - right.proximity || left.targetId.localeCompare(right.targetId));
}

async function reportSelection(instanceId, pointerContext = null) {
  const candidates = collectObservationCandidates(instanceId, pointerContext);
  if (candidates.length === 0) return;
  state.selectionCount += 1;
  const requestId = `selection-${state.selectionCount}`;
  const sceneId = activeSceneContract?.id ?? '';
  const objectId = objectIdForSpecies(instanceId) ?? candidates[0].targetId;
  addEvent('fish-selected', {
    instanceId,
    objectId,
    sceneId,
    selectionCount: state.selectionCount,
    candidates
  });
  detail.textContent = '观察对象已点选，等待 ArkTS 确认';
  if (objectId && sceneId && window.deepSeaNative?.reportEvent) {
    window.deepSeaNative.reportEvent(JSON.stringify({
      version: 1,
      type: 'object-hit',
      requestId,
      sceneId,
      objectId,
      candidates
    }));
  }
  if (window.deepSeaNative?.handshake) {
    const ack = waitForNativeAck(requestId);
    window.deepSeaNative.handshake(JSON.stringify({
      type: 'selection',
      requestId,
      instanceId,
      sceneId,
      objectId,
      candidates,
      sequence: state.selectionCount,
      sentAt: Date.now()
    }));
    const response = await ack;
    detail.textContent = `观察对象已点选，ArkTS 回执 #${response.sequence}`;
    addEvent('selection-ack', { instanceId, sequence: response.sequence });
  }
}

function bindInteraction() {
  const raycaster = new THREE.Raycaster();
  const pointer = new THREE.Vector2();
  let firstDescentPointer = null;
  let localObservationPointer = null;
  let observationCardCanvasPointer = null;
  const focusPointers = new Map();
  let focusPinchDistance = null;
  let focusTouchPinchDistance = null;
  let focusTouchGestureActive = false;
  let focusTouchPinchSettledAt = 0;
  const updateLocalObservationPointer = (event) => {
    if (localObservationPointer?.id !== event.pointerId) return false;
    const horizontalDeltaPx = event.clientX - localObservationPointer.lastX;
    const verticalDeltaPx = event.clientY - localObservationPointer.lastY;
    localObservationPointer.lastX = event.clientX;
    localObservationPointer.lastY = event.clientY;
    localObservationPointer.totalHorizontalPx += horizontalDeltaPx;
    localObservationPointer.totalVerticalPx += verticalDeltaPx;
    return applyLocalObservationGesture(horizontalDeltaPx, verticalDeltaPx);
  };
  const currentFocusPinchDistance = () => {
    const pointers = [...focusPointers.values()];
    if (pointers.length < 2) return null;
    return Math.hypot(pointers[0].lastX - pointers[1].lastX, pointers[0].lastY - pointers[1].lastY);
  };
  const currentFocusTouchPinchDistance = (touches) => {
    if (!touches || touches.length < 2) return null;
    const first = touches.item ? touches.item(0) : touches[0];
    const second = touches.item ? touches.item(1) : touches[1];
    if (!first || !second) return null;
    return Math.hypot(first.clientX - second.clientX, first.clientY - second.clientY);
  };
  const shouldYieldPointerToTouchPinch = () => {
    return focusTouchGestureActive ||
      (focusTouchPinchSettledAt > 0 && Date.now() - focusTouchPinchSettledAt < 240);
  };
  const updateFocusTouchPinch = (event) => {
    if (!isObservationFocusActive()) {
      focusTouchPinchDistance = null;
      focusTouchGestureActive = false;
      focusTouchPinchSettledAt = 0;
      return false;
    }
    const distance = currentFocusTouchPinchDistance(event.touches);
    if (distance === null) {
      focusTouchPinchDistance = null;
      return false;
    }
    focusTouchGestureActive = true;
    focusTouchPinchSettledAt = 0;
    if (focusTouchPinchDistance !== null) {
      applyObservationFocusPinchZoom(distance - focusTouchPinchDistance, 'touch');
    }
    focusTouchPinchDistance = distance;
    return true;
  };
  const updateFocusPointer = (event) => {
    const focusPointer = focusPointers.get(event.pointerId);
    if (!focusPointer) return false;
    focusPointer.lastX = event.clientX;
    focusPointer.lastY = event.clientY;
    // ArkWeb 可以在同一笔双指 TouchEvent 后补发只有一个 pointerId 的
    // PointerEvent；它的横向位移不是用户改为单指环视，不能中断聚焦。
    if (shouldYieldPointerToTouchPinch()) return true;
    if (focusPointers.size >= 2) {
      const distance = currentFocusPinchDistance();
      if (distance !== null) {
        if (focusPinchDistance !== null) applyObservationFocusPinchZoom(distance - focusPinchDistance, 'pointer');
        focusPinchDistance = distance;
      }
      return true;
    }
    const dragDistance = Math.hypot(event.clientX - focusPointer.startX, event.clientY - focusPointer.startY);
    if (dragDistance < OBSERVATION_FOCUS_DRAG_CANCEL_THRESHOLD_PX) return true;
    // 用户单指开始环视即立即终止短时跟随，随后同一笔拖动接管 F-012 的局部观察。
    finishObservationFocus('user-drag');
    focusPointers.delete(event.pointerId);
    focusPinchDistance = null;
    if (!isLocalObservationActive()) return true;
    localObservationPointer = {
      id: event.pointerId,
      lastX: focusPointer.startX,
      lastY: focusPointer.startY,
      totalHorizontalPx: 0,
      totalVerticalPx: 0
    };
    return updateLocalObservationPointer(event);
  };
  const pick = async (clientX, clientY) => {
    const rect = canvas.getBoundingClientRect();
    const pointerContext = {
      x: clientX - rect.left,
      y: clientY - rect.top,
      width: rect.width,
      height: rect.height
    };
    let instanceId = '';
    if (speciesSystem) {
      pointer.x = (pointerContext.x / rect.width) * 2 - 1;
      pointer.y = -(pointerContext.y / rect.height) * 2 + 1;
      raycaster.setFromCamera(pointer, camera);
      const hits = raycaster.intersectObjects(speciesSystem.intersectables, false);
      if (hits.length) {
        let subject = hits[0].object;
        while (subject && !subject.userData.speciesId) subject = subject.parent;
        instanceId = subject?.userData.speciesId ?? hits[0].object.name ?? '';
      }
    }
    await reportSelection(instanceId, pointerContext);
  };
  canvas.addEventListener('pointerdown', (event) => {
    if (isScienceSheetActive()) return;
    if (state.firstDescent.phase === 'awaiting') {
      firstDescentPointer = { id: event.pointerId, x: event.clientX, y: event.clientY };
      return;
    }
    if (isObservationCardActive()) {
      observationCardCanvasPointer = { id: event.pointerId, x: event.clientX, y: event.clientY };
      canvas.setPointerCapture?.(event.pointerId);
      return;
    }
    if (isObservationFocusActive()) {
      focusPointers.set(event.pointerId, {
        startX: event.clientX,
        startY: event.clientY,
        lastX: event.clientX,
        lastY: event.clientY
      });
      if (focusPointers.size >= 2) {
        localObservationPointer = null;
        focusPinchDistance = currentFocusPinchDistance();
      }
      canvas.setPointerCapture?.(event.pointerId);
      return;
    }
    if (!isLocalObservationActive()) return;
    localObservationPointer = {
      id: event.pointerId,
      lastX: event.clientX,
      lastY: event.clientY,
      totalHorizontalPx: 0,
      totalVerticalPx: 0
    };
    canvas.setPointerCapture?.(event.pointerId);
  });
  canvas.addEventListener('pointermove', (event) => {
    if (isScienceSheetActive()) return;
    if (observationCardCanvasPointer?.id === event.pointerId) return;
    if (focusPointers.has(event.pointerId)) {
      if (updateFocusPointer(event)) event.preventDefault();
      return;
    }
    if (!localObservationPointer || localObservationPointer.id !== event.pointerId) return;
    if (updateLocalObservationPointer(event)) event.preventDefault();
  });
  canvas.addEventListener('pointerup', (event) => {
    if (isScienceSheetActive()) return;
    if (state.firstDescent.phase === 'awaiting') {
      if (firstDescentPointer?.id === event.pointerId) {
        const horizontalDistancePx = Math.abs(event.clientX - firstDescentPointer.x);
        const verticalDistancePx = event.clientY - firstDescentPointer.y;
        reportFirstDescentGesture(horizontalDistancePx, verticalDistancePx);
      }
      firstDescentPointer = null;
      return;
    }
    if (observationCardCanvasPointer?.id === event.pointerId) {
      const horizontalDistancePx = Math.abs(event.clientX - observationCardCanvasPointer.x);
      const verticalDistancePx = event.clientY - observationCardCanvasPointer.y;
      observationCardCanvasPointer = null;
      if (verticalDistancePx >= OBSERVATION_CARD_SWIPE_DISMISS_THRESHOLD_PX &&
          verticalDistancePx >= horizontalDistancePx) {
        dismissObservationCard('swipe-down');
      } else if (Math.hypot(horizontalDistancePx, verticalDistancePx) < LOCAL_OBSERVATION_DRAG_THRESHOLD_PX) {
        dismissObservationCard('blank-tap');
      }
      return;
    }
    if (focusPointers.has(event.pointerId)) {
      focusPointers.delete(event.pointerId);
      if (focusPointers.size < 2) focusPinchDistance = null;
      return;
    }
    if (state.firstDescent.phase === 'completing') return;
    // 某些 ArkWeb 版本只对多点输入派发 TouchEvent。若同时收到兼容的
    // pointerup，不能把双指缩放的末尾误解释成一次普通点选。
    if (shouldYieldPointerToTouchPinch()) return;
    if (localObservationPointer?.id === event.pointerId) {
      updateLocalObservationPointer(event);
      const totalDistancePx = Math.hypot(
        localObservationPointer.totalHorizontalPx,
        localObservationPointer.totalVerticalPx
      );
      localObservationPointer = null;
      if (totalDistancePx >= LOCAL_OBSERVATION_DRAG_THRESHOLD_PX) {
        addEvent('local-observation-gesture-settled', { totalDistancePx: Number(totalDistancePx.toFixed(1)) });
        return;
      }
    }
    pick(event.clientX, event.clientY);
  });
  canvas.addEventListener('pointercancel', () => {
    localObservationPointer = null;
    firstDescentPointer = null;
    observationCardCanvasPointer = null;
    focusPointers.clear();
    focusPinchDistance = null;
    focusTouchPinchDistance = null;
    focusTouchGestureActive = false;
    focusTouchPinchSettledAt = 0;
  });
  // TestKit 与部分真实设备的 ArkWeb 多指路径会直接派发 TouchEvent；保留
  // PointerEvent 路径给常规浏览器，同时在实际 pose 改写处去重。
  canvas.addEventListener('touchstart', (event) => {
    if (isScienceSheetActive()) return;
    if (updateFocusTouchPinch(event)) event.preventDefault();
  }, { passive: false });
  canvas.addEventListener('touchmove', (event) => {
    if (isScienceSheetActive()) return;
    if (updateFocusTouchPinch(event)) event.preventDefault();
  }, { passive: false });
  canvas.addEventListener('touchend', (event) => {
    if (event.touches.length < 2) {
      const wasTouchPinch = focusTouchGestureActive;
      focusTouchPinchDistance = null;
      focusTouchGestureActive = false;
      if (wasTouchPinch) focusTouchPinchSettledAt = Date.now();
    }
  }, { passive: false });
  canvas.addEventListener('touchcancel', () => {
    const wasTouchPinch = focusTouchGestureActive;
    focusTouchPinchDistance = null;
    focusTouchGestureActive = false;
    if (wasTouchPinch) focusTouchPinchSettledAt = Date.now();
  }, { passive: false });
  hotspot.addEventListener('click', () => {
    if (state.firstDescent.phase === 'completed' && !isObservationCardActive() && !isScienceSheetActive()) {
      reportSelection('caribbean-reef-shark');
    }
  });

  let observationCardPanelPointer = null;
  observationCardPanel?.addEventListener('pointerdown', (event) => {
    if (!isObservationCardActive() || isScienceSheetActive()) return;
    observationCardPanelPointer = { id: event.pointerId, x: event.clientX, y: event.clientY };
    observationCardPanel?.setPointerCapture?.(event.pointerId);
    event.stopPropagation();
  });
  observationCardPanel?.addEventListener('pointermove', (event) => {
    if (observationCardPanelPointer?.id !== event.pointerId) return;
    event.preventDefault();
    event.stopPropagation();
  });
  observationCardPanel?.addEventListener('pointerup', (event) => {
    if (observationCardPanelPointer?.id !== event.pointerId) return;
    const horizontalDistancePx = Math.abs(event.clientX - observationCardPanelPointer.x);
    const verticalDistancePx = event.clientY - observationCardPanelPointer.y;
    observationCardPanelPointer = null;
    if (verticalDistancePx >= OBSERVATION_CARD_SWIPE_DISMISS_THRESHOLD_PX &&
        verticalDistancePx >= horizontalDistancePx) {
      dismissObservationCard('swipe-down');
    }
    event.stopPropagation();
  });
  observationCardPanel?.addEventListener('pointercancel', () => {
    observationCardPanelPointer = null;
  });
  observationCardScience?.addEventListener('click', (event) => {
    event.stopPropagation();
    requestObservationCardAction('science');
  });
  observationCardQuestionAction?.addEventListener('click', (event) => {
    event.stopPropagation();
    requestObservationCardAction('question');
  });
  scienceSheetPanel?.addEventListener('pointerdown', (event) => {
    event.stopPropagation();
  });
  scienceSheetPanel?.addEventListener('pointermove', (event) => {
    event.stopPropagation();
  });
  scienceSheetPanel?.addEventListener('pointerup', (event) => {
    event.stopPropagation();
  });
  scienceSheetClose?.addEventListener('click', (event) => {
    event.preventDefault();
    event.stopPropagation();
    dismissScienceSheet();
  });
  scienceSheetSourceLink?.addEventListener('click', (event) => {
    // F-042 只随包保存出处及其可见 URL；不在运行时抓取第三方网页。
    event.preventDefault();
    event.stopPropagation();
    requestScienceSourceLink();
  });
}

function applyObservationCamera(time) {
  const baseLookAt = new THREE.Vector3();
  if (isLocalObservationActive()) {
    const { yawDegrees, distance } = state.localObservation.pose;
    const yawRadians = THREE.MathUtils.degToRad(yawDegrees);
    const orbitLateral = Math.sin(yawRadians) * 1.6;
    const orbitDepth = (1 - Math.cos(yawRadians)) * 0.45;
    camera.position.x = orbitLateral + Math.sin(time * 0.12) * 0.06;
    camera.position.y = 0.25 + Math.sin(time * 0.09) * 0.055;
    camera.position.z = distance + orbitDepth + Math.sin(time * 0.07) * 0.035;
    baseLookAt.set(Math.sin(yawRadians) * 0.24, -0.28, -0.3);
  } else {
    camera.position.x = Math.sin(time * 0.12) * 0.13;
    camera.position.y = 0.25 + Math.sin(time * 0.09) * 0.085;
    camera.position.z = 8 + Math.sin(time * 0.07) * 0.055;
    baseLookAt.set(Math.sin(time * 0.12) * 0.035, -0.28, -0.3);
  }

  if (isObservationFocusActive()) {
    const focus = state.observationFocus;
    const elapsedMs = Date.now() - focus.startedAt;
    if (elapsedMs >= focus.scanDurationMs + focus.followDurationMs) {
      finishObservationFocus('elapsed');
    }
  }
  if (!isObservationFocusActive()) {
    camera.lookAt(baseLookAt);
    return;
  }

  const focus = state.observationFocus;
  const targetPosition = observationTargetPosition(focus.targetId);
  const elapsedMs = Math.max(0, Date.now() - focus.startedAt);
  const scanWeight = THREE.MathUtils.smoothstep(elapsedMs, 0, focus.scanDurationMs);
  const followElapsedMs = Math.max(0, elapsedMs - focus.scanDurationMs);
  const releaseWeight = 1 - THREE.MathUtils.smoothstep(
    followElapsedMs,
    focus.followDurationMs * 0.72,
    focus.followDurationMs
  );
  const focusWeight = THREE.MathUtils.clamp(scanWeight * releaseWeight, 0, 1);
  if (!targetPosition) {
    updateObservationFocusVisual(null);
    camera.lookAt(baseLookAt);
    return;
  }

  const focusedLookAt = baseLookAt.clone().lerp(targetPosition, 0.68 * focusWeight);
  const approach = targetPosition.clone().sub(camera.position);
  const approachDistance = approach.length();
  if (approachDistance > 0.001) {
    approach.multiplyScalar(1 / approachDistance);
    camera.position.addScaledVector(approach, Math.min(0.36, approachDistance * 0.08) * focusWeight);
  }
  camera.lookAt(focusedLookAt);
  updateObservationFocusVisual(targetPosition);
}

function updateHeroHotspot() {
  if (!heroFish) return;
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
    recordFrameTimestamp(now);
    const time = (now - renderStartedAt) / 1000;
    speciesSystem?.update(time);
    habitat?.update(time);
    if (particles) {
      particles.rotation.y = Math.sin(time * 0.08) * 0.06;
      particles.position.y = Math.sin(time * 0.17) * 0.12;
    }
    rayMaterials.forEach((material, index) => {
      material.uniforms.uTime.value = time + index * 1.7;
    });
    sunlight.intensity = 3.65 + Math.sin(time * 0.37) * 0.24 + Math.sin(time * 0.11) * 0.13;
    sunlight.position.x = -2.8 + Math.sin(time * 0.16) * 0.42;
    coralBounce.intensity = 4 + Math.sin(time * 0.29) * 0.32;
    applyObservationCamera(time);
    ecologyDirector?.update(time);
    updateHeroHotspot();
    composer.render();
    auditShaderPrograms();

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

document.addEventListener('visibilitychange', () => {
  frameTelemetry.visibilityChanges += 1;
  addEvent('visibility-changed', { hidden: document.hidden, count: frameTelemetry.visibilityChanges });
  console.info(`[DEEPSEA_G2_LIFECYCLE] ${JSON.stringify({
    hidden: document.hidden,
    count: frameTelemetry.visibilityChanges,
    at: Date.now()
  })}`);
});

window.deepSeaJourney = {
  receiveCommand: (rawCommand) => receiveFirstDescentCommand(rawCommand)
};
setFirstDescentPhase('initial', 'boot');

window.deepSeaGate = {
  getReport: () => JSON.stringify(snapshot()),
  receiveCommand: (rawCommand) => receiveRendererCommand(rawCommand),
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
  composer.setSize(window.innerWidth, window.innerHeight);
  const pixelRatio = renderer.getPixelRatio();
  fxaaPass.material.uniforms.resolution.value.set(
    1 / (window.innerWidth * pixelRatio),
    1 / (window.innerHeight * pixelRatio)
  );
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
    window.setTimeout(() => verifyMotionContract(), 1800);
  } catch (error) {
    const message = serializeError(error);
    setCheck('webgl2', 'failed', message);
    addEvent('fatal', { message });
    publishReport('fatal');
  }
}

boot();
