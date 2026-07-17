import './style.css';
import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

// PROTOTYPE — one authored coral-garden scene, deliberately isolated from product code.

const canvas = document.querySelector('#ocean');
const loading = document.querySelector('#loading');
const gestureHint = document.querySelector('#gestureHint');
const observationCard = document.querySelector('#observationCard');
const cardClose = document.querySelector('#cardClose');
const soundButton = document.querySelector('#soundButton');

const renderer = new THREE.WebGLRenderer({
  canvas,
  antialias: true,
  alpha: false,
  powerPreference: 'high-performance',
});
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.75));
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.12;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFShadowMap;

const scene = new THREE.Scene();
scene.fog = new THREE.FogExp2(0x041733, 0.035);

const camera = new THREE.PerspectiveCamera(52, window.innerWidth / window.innerHeight, 0.1, 100);
camera.position.set(0, 1.2, 9.6);

const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
const bloomPass = new UnrealBloomPass(
  new THREE.Vector2(window.innerWidth, window.innerHeight),
  0.52,
  0.75,
  0.82,
);
composer.addPass(bloomPass);
composer.addPass(new OutputPass());

const timer = new THREE.Timer();
timer.connect(document);
const raycaster = new THREE.Raycaster();
const pointer = new THREE.Vector2();
const pointerTarget = new THREE.Vector2();
const cameraLook = new THREE.Vector3();
const interactive = [];
const animatedCorals = [];
const shaderMaterials = [];

let dragYaw = 0;
let dragPitch = 0;
let pointerDown = false;
let pointerMoved = false;
let downX = 0;
let downY = 0;
let previousX = 0;
let previousY = 0;
let schoolPulse = 0;

function mulberry32(seed) {
  return function random() {
    let t = seed += 0x6D2B79F5;
    t = Math.imul(t ^ t >>> 15, t | 1);
    t ^= t + Math.imul(t ^ t >>> 7, t | 61);
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}

const random = mulberry32(8642);
const rand = (min, max) => min + (max - min) * random();

function color(hex) {
  return new THREE.Color(hex);
}

function makeWaterWorld() {
  const skyMaterial = new THREE.ShaderMaterial({
    side: THREE.BackSide,
    depthWrite: false,
    uniforms: {
      uTop: { value: color(0x0a5d93) },
      uMiddle: { value: color(0x06345f) },
      uBottom: { value: color(0x010817) },
      uGlow: { value: color(0x2bb8d7) },
    },
    vertexShader: `
      varying vec3 vWorld;
      void main() {
        vec4 world = modelMatrix * vec4(position, 1.0);
        vWorld = normalize(world.xyz - cameraPosition);
        gl_Position = projectionMatrix * viewMatrix * world;
      }
    `,
    fragmentShader: `
      uniform vec3 uTop;
      uniform vec3 uMiddle;
      uniform vec3 uBottom;
      uniform vec3 uGlow;
      varying vec3 vWorld;
      void main() {
        float h = clamp(vWorld.y * 0.5 + 0.5, 0.0, 1.0);
        vec3 base = mix(uBottom, uMiddle, smoothstep(0.12, 0.55, h));
        base = mix(base, uTop, smoothstep(0.58, 0.98, h));
        float glow = pow(max(0.0, dot(normalize(vWorld), normalize(vec3(-0.08, 0.92, -0.25)))), 18.0);
        base += uGlow * glow * 0.48;
        gl_FragColor = vec4(base, 1.0);
      }
    `,
  });
  scene.add(new THREE.Mesh(new THREE.SphereGeometry(55, 48, 32), skyMaterial));

  const surfaceMaterial = new THREE.ShaderMaterial({
    transparent: true,
    side: THREE.DoubleSide,
    depthWrite: false,
    blending: THREE.AdditiveBlending,
    uniforms: { uTime: { value: 0 } },
    vertexShader: `
      uniform float uTime;
      varying vec2 vUv;
      varying float vWave;
      void main() {
        vUv = uv;
        vec3 p = position;
        float a = sin(p.x * 0.75 + uTime * 0.65) * 0.15;
        float b = sin(p.y * 1.1 - uTime * 0.48) * 0.1;
        p.z += a + b;
        vWave = a + b;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.0);
      }
    `,
    fragmentShader: `
      uniform float uTime;
      varying vec2 vUv;
      varying float vWave;
      void main() {
        float lines = pow(abs(sin((vUv.x + vUv.y) * 62.0 + uTime * 1.35 + vWave * 8.0)), 12.0);
        float glow = smoothstep(0.0, 0.72, vUv.y) * 0.22 + lines * 0.16;
        gl_FragColor = vec4(0.38, 0.86, 1.0, 0.11 + glow);
      }
    `,
  });
  shaderMaterials.push(surfaceMaterial);
  const surface = new THREE.Mesh(new THREE.PlaneGeometry(45, 45, 96, 96), surfaceMaterial);
  surface.rotation.x = -Math.PI / 2;
  surface.position.y = 10.5;
  scene.add(surface);

  const floorMaterial = new THREE.ShaderMaterial({
    uniforms: {
      uTime: { value: 0 },
      uSand: { value: color(0x123a4e) },
      uDeep: { value: color(0x061526) },
    },
    vertexShader: `
      varying vec3 vPosition;
      varying vec2 vUv;
      void main() {
        vPosition = position;
        vUv = uv;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
      }
    `,
    fragmentShader: `
      uniform float uTime;
      uniform vec3 uSand;
      uniform vec3 uDeep;
      varying vec3 vPosition;
      varying vec2 vUv;
      float caustic(vec2 p) {
        float c = 0.0;
        for (float i = 1.0; i < 4.0; i++) {
          p = p.yx * 1.37 + vec2(0.21, -0.17);
          c += abs(sin(p.x * i * 9.0 + uTime * .45) + cos(p.y * i * 8.0 - uTime * .36));
        }
        return pow(max(0.0, 1.0 - c * .19), 5.0);
      }
      void main() {
        float fade = smoothstep(.05, .9, vUv.y);
        vec3 base = mix(uDeep, uSand, fade * .68);
        float light = caustic(vUv * 5.0) * smoothstep(.08, .8, vUv.y);
        base += vec3(.12, .48, .58) * light * .7;
        float ripple = sin(vPosition.x * .35) * sin(vPosition.y * .33) * .03;
        gl_FragColor = vec4(base + ripple, 1.0);
      }
    `,
  });
  shaderMaterials.push(floorMaterial);
  const floorGeometry = new THREE.PlaneGeometry(55, 55, 96, 96);
  const positions = floorGeometry.attributes.position;
  for (let i = 0; i < positions.count; i += 1) {
    const x = positions.getX(i);
    const y = positions.getY(i);
    const z = Math.sin(x * 0.24) * 0.18 + Math.cos(y * 0.18) * 0.28 + rand(-0.05, 0.05);
    positions.setZ(i, z);
  }
  floorGeometry.computeVertexNormals();
  const floor = new THREE.Mesh(floorGeometry, floorMaterial);
  floor.rotation.x = -Math.PI / 2;
  floor.position.set(0, -3.1, -8);
  scene.add(floor);

  const sun = new THREE.DirectionalLight(0xbfeeff, 3.2);
  sun.position.set(-5, 11, 3);
  sun.castShadow = true;
  sun.shadow.mapSize.set(1024, 1024);
  sun.shadow.camera.left = -15;
  sun.shadow.camera.right = 15;
  sun.shadow.camera.top = 15;
  sun.shadow.camera.bottom = -15;
  scene.add(sun);
  scene.add(new THREE.HemisphereLight(0x6bdcff, 0x071020, 1.8));

  const fill = new THREE.PointLight(0xff7f5c, 22, 14, 2);
  fill.position.set(5, -0.5, -7);
  scene.add(fill);

  makeGodRays();
}

function makeGodRays() {
  const material = new THREE.MeshBasicMaterial({
    color: 0x66dfff,
    transparent: true,
    opacity: 0.026,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    side: THREE.DoubleSide,
  });
  const group = new THREE.Group();
  for (let i = 0; i < 11; i += 1) {
    const radius = rand(0.5, 1.35);
    const ray = new THREE.Mesh(new THREE.ConeGeometry(radius, rand(14, 22), 24, 1, true), material.clone());
    ray.position.set(rand(-10, 9), rand(2.4, 5), rand(-14, -2));
    ray.rotation.z = rand(-0.16, 0.12);
    ray.rotation.x = rand(-0.08, 0.08);
    ray.material.opacity = rand(0.012, 0.035);
    group.add(ray);
  }
  scene.add(group);
}

function makeParticles() {
  const count = 2600;
  const geometry = new THREE.BufferGeometry();
  const positions = new Float32Array(count * 3);
  const sizes = new Float32Array(count);
  const phases = new Float32Array(count);
  for (let i = 0; i < count; i += 1) {
    positions[i * 3] = rand(-18, 18);
    positions[i * 3 + 1] = rand(-4, 11);
    positions[i * 3 + 2] = rand(-24, 6);
    sizes[i] = rand(0.6, 2.6);
    phases[i] = rand(0, Math.PI * 2);
  }
  geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  geometry.setAttribute('aSize', new THREE.BufferAttribute(sizes, 1));
  geometry.setAttribute('aPhase', new THREE.BufferAttribute(phases, 1));
  const material = new THREE.ShaderMaterial({
    transparent: true,
    depthWrite: false,
    blending: THREE.AdditiveBlending,
    uniforms: { uTime: { value: 0 }, uPixelRatio: { value: renderer.getPixelRatio() } },
    vertexShader: `
      uniform float uTime;
      uniform float uPixelRatio;
      attribute float aSize;
      attribute float aPhase;
      varying float vAlpha;
      void main() {
        vec3 p = position;
        p.y += mod(uTime * (.06 + aSize * .018) + aPhase, 15.0) - 7.5;
        p.x += sin(uTime * .17 + aPhase + p.y * .12) * .32;
        vec4 mv = modelViewMatrix * vec4(p, 1.0);
        gl_PointSize = aSize * uPixelRatio * (30.0 / -mv.z);
        gl_Position = projectionMatrix * mv;
        vAlpha = .18 + aSize * .08;
      }
    `,
    fragmentShader: `
      varying float vAlpha;
      void main() {
        vec2 p = gl_PointCoord - .5;
        float d = length(p);
        float a = smoothstep(.5, .05, d) * vAlpha;
        gl_FragColor = vec4(.48, .91, 1.0, a);
      }
    `,
  });
  shaderMaterials.push(material);
  scene.add(new THREE.Points(geometry, material));
}

function makeRocks() {
  const rockMaterial = new THREE.MeshStandardMaterial({ color: 0x071b2a, roughness: 0.95, metalness: 0.02 });
  for (let i = 0; i < 38; i += 1) {
    const rock = new THREE.Mesh(new THREE.DodecahedronGeometry(rand(0.6, 2.3), 1), rockMaterial);
    rock.position.set(rand(-15, 15), rand(-3.4, -2.4), rand(-18, -2));
    rock.scale.set(rand(0.8, 1.7), rand(0.35, 0.85), rand(0.7, 1.4));
    rock.rotation.set(rand(0, Math.PI), rand(0, Math.PI), rand(0, Math.PI));
    rock.receiveShadow = true;
    scene.add(rock);
  }
}

function cylinderBetween(start, end, radiusTop, radiusBottom, radial = 7) {
  const direction = new THREE.Vector3().subVectors(end, start);
  const length = direction.length();
  const geometry = new THREE.CylinderGeometry(radiusTop, radiusBottom, length, radial, 1, false);
  geometry.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), direction.normalize()));
  geometry.translate((start.x + end.x) / 2, (start.y + end.y) / 2, (start.z + end.z) / 2);
  return geometry;
}

function makeBranchCoral(position, scale, coralColor, depth = 4) {
  const geometries = [];
  const tips = [];
  function grow(start, direction, level, radius) {
    const length = scale * rand(0.65, 1.05) * (0.75 + level * 0.11);
    const end = start.clone().add(direction.clone().normalize().multiplyScalar(length));
    geometries.push(cylinderBetween(start, end, radius * 0.62, radius, 7));
    if (level <= 0) {
      tips.push(end);
      return;
    }
    const children = level > 2 ? 3 : 2;
    for (let i = 0; i < children; i += 1) {
      const child = direction.clone();
      child.x += rand(-0.72, 0.72);
      child.z += rand(-0.48, 0.48);
      child.y = Math.abs(child.y) + rand(0.45, 0.9);
      grow(end, child, level - 1, radius * 0.72);
    }
  }
  grow(new THREE.Vector3(), new THREE.Vector3(rand(-0.15, 0.15), 1, rand(-0.12, 0.12)), depth, scale * 0.12);
  const geometry = mergeGeometries(geometries, false);
  const material = new THREE.MeshStandardMaterial({
    color: coralColor,
    emissive: new THREE.Color(coralColor).multiplyScalar(0.22),
    roughness: 0.78,
    metalness: 0.02,
  });
  const coral = new THREE.Mesh(geometry, material);
  coral.position.copy(position);
  coral.castShadow = true;
  coral.receiveShadow = true;
  coral.userData.baseRotation = rand(-0.06, 0.06);
  animatedCorals.push(coral);
  scene.add(coral);

  const tipGeometry = new THREE.SphereGeometry(scale * 0.075, 7, 5);
  const tipMesh = new THREE.InstancedMesh(tipGeometry, material, tips.length);
  const matrix = new THREE.Matrix4();
  tips.forEach((tip, i) => {
    matrix.makeTranslation(position.x + tip.x, position.y + tip.y, position.z + tip.z);
    tipMesh.setMatrixAt(i, matrix);
  });
  scene.add(tipMesh);
}

function makeFanCoral(position, width, height, coralColor) {
  const geometries = [];
  const lines = Math.round(width * 5.2);
  for (let i = 0; i < lines; i += 1) {
    const x = THREE.MathUtils.mapLinear(i, 0, lines - 1, -width / 2, width / 2);
    const h = height * (0.7 + Math.sin((i / lines) * Math.PI) * 0.35) * rand(0.86, 1.05);
    const points = [
      new THREE.Vector3(x * 0.18, 0, 0),
      new THREE.Vector3(x * 0.55 + rand(-0.1, 0.1), h * 0.34, rand(-0.08, 0.08)),
      new THREE.Vector3(x * 0.82 + rand(-0.12, 0.12), h * 0.7, rand(-0.12, 0.12)),
      new THREE.Vector3(x, h, rand(-0.12, 0.12)),
    ];
    geometries.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(points), 16, width * 0.018, 5, false));
    if (i > 0 && i % 2 === 0) {
      const y = h * rand(0.35, 0.75);
      const cross = [
        new THREE.Vector3(x * 0.45, y, 0),
        new THREE.Vector3(x * 0.1, y + rand(0.08, 0.22), 0),
        new THREE.Vector3(-x * 0.25, y + rand(0.12, 0.3), 0),
      ];
      geometries.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(cross), 9, width * 0.013, 5, false));
    }
  }
  const material = new THREE.MeshStandardMaterial({
    color: coralColor,
    emissive: new THREE.Color(coralColor).multiplyScalar(0.3),
    roughness: 0.72,
    side: THREE.DoubleSide,
  });
  const fan = new THREE.Mesh(mergeGeometries(geometries, false), material);
  fan.position.copy(position);
  fan.rotation.y = rand(-0.5, 0.5);
  fan.userData.baseRotation = fan.rotation.z;
  fan.userData.phase = rand(0, Math.PI * 2);
  fan.castShadow = true;
  animatedCorals.push(fan);
  scene.add(fan);
}

function makePlateCoral(position, scale, coralColor) {
  const group = new THREE.Group();
  const material = new THREE.MeshStandardMaterial({
    color: coralColor,
    emissive: new THREE.Color(coralColor).multiplyScalar(0.16),
    roughness: 0.82,
    side: THREE.DoubleSide,
  });
  for (let i = 0; i < 4; i += 1) {
    const geometry = new THREE.CylinderGeometry(scale * (0.55 + i * 0.16), scale * (0.38 + i * 0.15), scale * 0.07, 32, 1, false);
    const plate = new THREE.Mesh(geometry, material);
    plate.position.y = i * scale * 0.18;
    plate.rotation.x = rand(-0.12, 0.12);
    plate.rotation.z = rand(-0.09, 0.09);
    plate.castShadow = true;
    group.add(plate);
  }
  group.position.copy(position);
  scene.add(group);
}

function makeAnemone(position, scale, anemoneColor) {
  const group = new THREE.Group();
  const base = new THREE.Mesh(
    new THREE.SphereGeometry(scale * 0.42, 18, 10),
    new THREE.MeshStandardMaterial({ color: 0x6b3150, roughness: 0.9 }),
  );
  base.scale.y = 0.45;
  group.add(base);
  const material = new THREE.MeshStandardMaterial({
    color: anemoneColor,
    emissive: new THREE.Color(anemoneColor).multiplyScalar(0.25),
    roughness: 0.5,
  });
  for (let i = 0; i < 42; i += 1) {
    const angle = (i / 42) * Math.PI * 2 + rand(-0.08, 0.08);
    const radius = rand(0.05, scale * 0.32);
    const start = new THREE.Vector3(Math.cos(angle) * radius, scale * 0.08, Math.sin(angle) * radius);
    const end = new THREE.Vector3(
      start.x + Math.cos(angle) * rand(scale * 0.12, scale * 0.38),
      rand(scale * 0.38, scale * 0.78),
      start.z + Math.sin(angle) * rand(scale * 0.12, scale * 0.38),
    );
    const tentacle = new THREE.Mesh(cylinderBetween(start, end, scale * 0.018, scale * 0.035, 5), material);
    group.add(tentacle);
  }
  group.position.copy(position);
  group.userData.phase = rand(0, Math.PI * 2);
  animatedCorals.push(group);
  scene.add(group);
}

function makeCoralGarden() {
  makeFanCoral(new THREE.Vector3(5.3, -2.8, -8.2), 3.5, 5.8, 0xff704c);
  makeFanCoral(new THREE.Vector3(-6.8, -3.0, -11.5), 2.8, 4.3, 0xf06054);
  makeFanCoral(new THREE.Vector3(8.8, -3.0, -14.5), 3.4, 5.1, 0xe46755);
  makeFanCoral(new THREE.Vector3(-2.8, -3.0, -15.2), 2.0, 3.2, 0xef8a6e);

  makeBranchCoral(new THREE.Vector3(-5.5, -2.9, -7.2), 0.72, 0x2abfc2, 4);
  makeBranchCoral(new THREE.Vector3(2.4, -2.9, -10.5), 0.66, 0x57d0ba, 4);
  makeBranchCoral(new THREE.Vector3(7.0, -2.9, -11.4), 0.64, 0x3ca3b1, 4);
  makeBranchCoral(new THREE.Vector3(-9.8, -3.0, -13.8), 0.7, 0x2496a8, 4);
  makeBranchCoral(new THREE.Vector3(0.5, -3.0, -17), 0.8, 0x7bc6ad, 4);

  makePlateCoral(new THREE.Vector3(-3.3, -2.85, -6.1), 1.35, 0x2d7f8a);
  makePlateCoral(new THREE.Vector3(7.5, -2.9, -5.8), 1.1, 0xd17470);
  makePlateCoral(new THREE.Vector3(-8.0, -2.95, -9.2), 1.25, 0x4d9ca0);
  makePlateCoral(new THREE.Vector3(2.2, -2.9, -5.1), 0.9, 0xbc6c65);

  makeAnemone(new THREE.Vector3(-0.8, -2.72, -4.7), 1.1, 0x6bd9d5);
  makeAnemone(new THREE.Vector3(4.2, -2.72, -6.8), 0.85, 0xff826e);
  makeAnemone(new THREE.Vector3(-7.8, -2.82, -5.7), 0.78, 0x7bc1df);
}

function makeFishGeometry() {
  const body = new THREE.SphereGeometry(1, 14, 9).toNonIndexed();
  body.scale(0.62, 0.23, 0.12);
  body.deleteAttribute('uv');

  const tail = new THREE.BufferGeometry();
  tail.setAttribute('position', new THREE.Float32BufferAttribute([
    -0.56, 0, 0, -0.9, 0.32, 0, -0.82, 0, 0.02,
    -0.56, 0, 0, -0.82, 0, 0.02, -0.9, -0.32, 0,
  ], 3));
  tail.computeVertexNormals();

  const dorsal = new THREE.BufferGeometry();
  dorsal.setAttribute('position', new THREE.Float32BufferAttribute([
    -0.2, 0.18, 0, 0.2, 0.18, 0, -0.05, 0.4, 0,
  ], 3));
  dorsal.computeVertexNormals();
  const geometry = mergeGeometries([body, tail, dorsal], false);
  geometry.computeBoundingSphere();
  return geometry;
}

const schoolCount = 92;
const schoolData = [];
let school;

function makeSchool() {
  const material = new THREE.MeshPhysicalMaterial({
    color: 0xc8eef1,
    roughness: 0.27,
    metalness: 0.42,
    clearcoat: 0.3,
    emissive: 0x14394b,
    emissiveIntensity: 0.35,
    vertexColors: true,
    side: THREE.DoubleSide,
  });
  school = new THREE.InstancedMesh(makeFishGeometry(), material, schoolCount);
  school.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  school.castShadow = true;
  school.userData.observation = 'school';
  const palette = [0xbfeaf0, 0x95d7e1, 0xe5f7f4, 0x78c6d7, 0xf19a76];
  for (let i = 0; i < schoolCount; i += 1) {
    schoolData.push({
      angle: rand(0, Math.PI * 2),
      radiusX: rand(3.1, 7.8),
      radiusY: rand(0.7, 2.8),
      speed: rand(0.085, 0.15),
      phase: rand(0, Math.PI * 2),
      z: rand(-10.5, -3.3),
      scale: rand(0.42, 0.88),
      lane: rand(-1.2, 1.2),
    });
    school.setColorAt(i, new THREE.Color(palette[Math.floor(rand(0, palette.length))]));
  }
  interactive.push(school);
  scene.add(school);
}

function makeHeroFish() {
  const group = new THREE.Group();
  group.userData.observation = 'hero';

  const bodyMaterial = new THREE.MeshPhysicalMaterial({
    color: 0xffffff,
    roughness: 0.32,
    metalness: 0.03,
    clearcoat: 0.42,
    clearcoatRoughness: 0.28,
    side: THREE.DoubleSide,
  });
  bodyMaterial.onBeforeCompile = (shader) => {
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vLocalPosition;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvLocalPosition = position;');
    shader.fragmentShader = shader.fragmentShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vLocalPosition;')
      .replace('#include <color_fragment>', `
        #include <color_fragment>
        float x = vLocalPosition.x;
        vec3 ivory = vec3(0.94, 0.95, 0.86);
        vec3 ink = vec3(0.018, 0.028, 0.035);
        vec3 gold = vec3(1.0, 0.63, 0.08);
        vec3 stripeColor = ivory;
        stripeColor = mix(stripeColor, ink, smoothstep(0.03, 0.1, abs(x + 0.42)) * (1.0 - smoothstep(0.22, 0.32, abs(x + 0.42))));
        stripeColor = mix(stripeColor, ink, smoothstep(0.02, 0.08, abs(x - 0.38)) * (1.0 - smoothstep(0.18, 0.28, abs(x - 0.38))));
        stripeColor = mix(stripeColor, gold, smoothstep(-0.92, -0.6, -x));
        diffuseColor.rgb *= stripeColor;
      `);
  };
  bodyMaterial.customProgramCacheKey = () => 'deepsea-hero-stripes-v1';

  const body = new THREE.Mesh(new THREE.SphereGeometry(1, 42, 28), bodyMaterial);
  body.scale.set(1.18, 0.72, 0.22);
  body.castShadow = true;
  group.add(body);

  const finMaterial = new THREE.MeshPhysicalMaterial({
    color: 0xf2e4b7,
    emissive: 0x3b2d12,
    transparent: true,
    opacity: 0.82,
    roughness: 0.44,
    side: THREE.DoubleSide,
  });
  const tailGeometry = new THREE.BufferGeometry();
  tailGeometry.setAttribute('position', new THREE.Float32BufferAttribute([
    -1.0, 0, 0, -1.7, 0.68, 0, -1.55, 0.02, 0,
    -1.0, 0, 0, -1.55, 0.02, 0, -1.7, -0.68, 0,
  ], 3));
  tailGeometry.computeVertexNormals();
  const tail = new THREE.Mesh(tailGeometry, finMaterial);
  tail.position.x = -0.04;
  group.add(tail);
  group.userData.tail = tail;

  const dorsalShape = new THREE.Shape();
  dorsalShape.moveTo(-0.55, 0.5);
  dorsalShape.bezierCurveTo(-0.35, 1.5, 0.1, 2.25, 0.42, 2.9);
  dorsalShape.bezierCurveTo(0.2, 1.45, 0.28, 0.72, 0.5, 0.46);
  dorsalShape.closePath();
  const dorsal = new THREE.Mesh(new THREE.ShapeGeometry(dorsalShape, 18), finMaterial);
  dorsal.position.z = 0.01;
  dorsal.position.y = -0.05;
  dorsal.rotation.y = 0.03;
  group.add(dorsal);

  const lowerFin = new THREE.Mesh(new THREE.ConeGeometry(0.24, 0.72, 3), finMaterial);
  lowerFin.position.set(0.18, -0.66, 0);
  lowerFin.rotation.z = Math.PI;
  group.add(lowerFin);

  const eyeWhite = new THREE.Mesh(new THREE.SphereGeometry(0.085, 16, 12), new THREE.MeshBasicMaterial({ color: 0xeaffff }));
  eyeWhite.position.set(0.83, 0.24, 0.205);
  group.add(eyeWhite);
  const eye = new THREE.Mesh(new THREE.SphereGeometry(0.052, 16, 12), new THREE.MeshBasicMaterial({ color: 0x071019 }));
  eye.position.set(0.86, 0.24, 0.254);
  group.add(eye);

  const rim = new THREE.PointLight(0x8beaff, 4, 4, 2);
  rim.position.set(0, 0.5, 1);
  group.add(rim);

  group.scale.setScalar(0.72);
  interactive.push(group);
  scene.add(group);
  return group;
}

const heroFish = makeHeroFish();
const heroCurve = new THREE.CatmullRomCurve3([
  new THREE.Vector3(-7, 0.2, -2.8),
  new THREE.Vector3(-3, 1.5, -3.4),
  new THREE.Vector3(1.2, 0.8, -2.3),
  new THREE.Vector3(5.2, 1.8, -4.1),
  new THREE.Vector3(8.2, 0.1, -5.6),
  new THREE.Vector3(4.0, -0.4, -7.2),
  new THREE.Vector3(-2.4, 0.4, -6.2),
  new THREE.Vector3(-7, 0.2, -2.8),
], true, 'catmullrom', 0.36);

function makeSeaGrass() {
  const count = 220;
  const blade = new THREE.PlaneGeometry(0.12, 1.8, 1, 7);
  blade.translate(0, 0.9, 0);
  const material = new THREE.ShaderMaterial({
    side: THREE.DoubleSide,
    transparent: true,
    uniforms: { uTime: { value: 0 }, uColor: { value: color(0x1a8f89) } },
    vertexShader: `
      uniform float uTime;
      varying float vHeight;
      void main() {
        vec3 p = position;
        vHeight = uv.y;
        float phase = instanceMatrix[3][0] * .7 + instanceMatrix[3][2] * .4;
        p.x += sin(uTime * .8 + phase + p.y * 1.4) * .16 * uv.y * uv.y;
        vec4 world = instanceMatrix * vec4(p, 1.0);
        gl_Position = projectionMatrix * modelViewMatrix * world;
      }
    `,
    fragmentShader: `
      uniform vec3 uColor;
      varying float vHeight;
      void main() {
        vec3 c = mix(uColor * .28, uColor * 1.25, vHeight);
        gl_FragColor = vec4(c, .72);
      }
    `,
  });
  shaderMaterials.push(material);
  const grass = new THREE.InstancedMesh(blade, material, count);
  const dummy = new THREE.Object3D();
  for (let i = 0; i < count; i += 1) {
    dummy.position.set(rand(-15, 15), -3.0, rand(-17, -3));
    dummy.rotation.y = rand(0, Math.PI * 2);
    dummy.scale.set(rand(0.55, 1.3), rand(0.5, 1.55), 1);
    dummy.updateMatrix();
    grass.setMatrixAt(i, dummy.matrix);
  }
  scene.add(grass);
}

function updateSchool(time, delta) {
  const dummy = new THREE.Object3D();
  const forward = new THREE.Vector3(1, 0, 0);
  const tangent = new THREE.Vector3();
  const next = new THREE.Vector3();
  schoolPulse = Math.max(0, schoolPulse - delta * 0.42);
  schoolData.forEach((fish, i) => {
    const angle = fish.angle + time * fish.speed + Math.sin(time * 0.13 + fish.phase) * 0.12;
    const pulse = schoolPulse * (0.8 + Math.sin(fish.phase * 2.4) * 0.2);
    const rx = fish.radiusX + pulse * 2.4;
    const x = Math.cos(angle) * rx + Math.sin(fish.phase) * 1.3;
    const y = 0.35 + Math.sin(angle * 1.7 + fish.phase) * fish.radiusY + fish.lane * 0.25;
    const z = fish.z + Math.sin(angle * 0.8 + fish.phase) * 1.1;
    next.set(
      -Math.sin(angle) * rx,
      Math.cos(angle * 1.7 + fish.phase) * fish.radiusY * 1.7,
      Math.cos(angle * 0.8 + fish.phase) * 0.88,
    );
    tangent.copy(next).normalize();
    dummy.position.set(x, y, z);
    dummy.quaternion.setFromUnitVectors(forward, tangent);
    dummy.rotateX(Math.sin(time * 1.2 + fish.phase) * 0.08);
    dummy.scale.setScalar(fish.scale * (1 + pulse * 0.08));
    dummy.updateMatrix();
    school.setMatrixAt(i, dummy.matrix);
  });
  school.instanceMatrix.needsUpdate = true;
}

function updateHero(time) {
  const t = (time * 0.028 + 0.12) % 1;
  const p = heroCurve.getPointAt(t);
  const tangent = heroCurve.getTangentAt(t).normalize();
  heroFish.position.copy(p);
  heroFish.quaternion.setFromUnitVectors(new THREE.Vector3(1, 0, 0), tangent);
  heroFish.rotateX(Math.sin(time * 0.7) * 0.06);
  heroFish.userData.tail.rotation.y = Math.sin(time * 4.4) * 0.34;
}

function makeAmbientAudio() {
  let context;
  let master;
  let active = false;
  return async function toggleAudio() {
    if (!context) {
      context = new AudioContext();
      master = context.createGain();
      master.gain.value = 0.0001;
      master.connect(context.destination);

      const buffer = context.createBuffer(1, context.sampleRate * 4, context.sampleRate);
      const data = buffer.getChannelData(0);
      for (let i = 0; i < data.length; i += 1) data[i] = Math.random() * 2 - 1;
      const noise = context.createBufferSource();
      noise.buffer = buffer;
      noise.loop = true;
      const lowpass = context.createBiquadFilter();
      lowpass.type = 'lowpass';
      lowpass.frequency.value = 420;
      lowpass.Q.value = 0.7;
      const noiseGain = context.createGain();
      noiseGain.gain.value = 0.11;
      noise.connect(lowpass).connect(noiseGain).connect(master);
      noise.start();

      [48, 72, 109].forEach((frequency, index) => {
        const oscillator = context.createOscillator();
        const gain = context.createGain();
        oscillator.type = index === 0 ? 'sine' : 'triangle';
        oscillator.frequency.value = frequency;
        gain.gain.value = 0.018 / (index + 1);
        oscillator.connect(gain).connect(master);
        oscillator.start();
      });
    }
    if (context.state === 'suspended') await context.resume();
    active = !active;
    master.gain.cancelScheduledValues(context.currentTime);
    master.gain.exponentialRampToValueAtTime(active ? 0.4 : 0.0001, context.currentTime + 1.2);
    soundButton.classList.toggle('active', active);
    soundButton.querySelector('.sound-label').textContent = active ? '声景开启' : '声景';
  };
}

function showObservation(type) {
  const data = type === 'hero'
    ? {
        title: '镰鱼',
        latin: 'Zanclus cornutus · 主角生物',
        depth: '3–180 m',
        copy: '高耸的背鳍丝带让它在珊瑚间格外醒目。这里的出现经过场景编排，但轮廓、体色与游动姿态遵循真实物种特征。',
      }
    : {
        title: '银色鱼群',
        latin: 'Reef school · 受控群游',
        depth: '42–88 m',
        copy: '它们依靠邻近个体的方向与速度，在没有领队的情况下形成连贯的银色流动。轻触之后，鱼群会自然扩散再重新汇合。',
      };
  document.querySelector('#cardTitle').textContent = data.title;
  document.querySelector('#cardLatin').textContent = data.latin;
  document.querySelector('.card-depth').textContent = data.depth;
  document.querySelector('#cardCopy').textContent = data.copy;
  observationCard.classList.add('visible');
  gestureHint.classList.add('hidden');
  schoolPulse = type === 'school' ? 1 : 0.45;
}

function findObservation(object) {
  let current = object;
  while (current) {
    if (current.userData?.observation) return current.userData.observation;
    current = current.parent;
  }
  return null;
}

function handlePick(clientX, clientY) {
  pointer.x = (clientX / window.innerWidth) * 2 - 1;
  pointer.y = -(clientY / window.innerHeight) * 2 + 1;
  raycaster.setFromCamera(pointer, camera);
  const hits = raycaster.intersectObjects(interactive, true);
  if (hits.length > 0) {
    const type = findObservation(hits[0].object);
    if (type) showObservation(type);
  } else {
    schoolPulse = Math.min(1, schoolPulse + 0.65);
  }
}

canvas.addEventListener('pointerdown', (event) => {
  pointerDown = true;
  pointerMoved = false;
  downX = previousX = event.clientX;
  downY = previousY = event.clientY;
  canvas.setPointerCapture(event.pointerId);
});

canvas.addEventListener('pointermove', (event) => {
  pointerTarget.x = (event.clientX / window.innerWidth) * 2 - 1;
  pointerTarget.y = -(event.clientY / window.innerHeight) * 2 + 1;
  if (!pointerDown) return;
  const dx = event.clientX - previousX;
  const dy = event.clientY - previousY;
  if (Math.hypot(event.clientX - downX, event.clientY - downY) > 6) pointerMoved = true;
  dragYaw = THREE.MathUtils.clamp(dragYaw - dx * 0.0024, -0.62, 0.62);
  dragPitch = THREE.MathUtils.clamp(dragPitch + dy * 0.0017, -0.22, 0.2);
  previousX = event.clientX;
  previousY = event.clientY;
  gestureHint.classList.add('hidden');
});

canvas.addEventListener('pointerup', (event) => {
  if (!pointerMoved) handlePick(event.clientX, event.clientY);
  pointerDown = false;
  canvas.releasePointerCapture(event.pointerId);
});

canvas.addEventListener('pointerleave', () => { pointerDown = false; });
cardClose.addEventListener('click', () => observationCard.classList.remove('visible'));
soundButton.addEventListener('click', makeAmbientAudio());

window.addEventListener('resize', () => {
  camera.aspect = window.innerWidth / window.innerHeight;
  camera.updateProjectionMatrix();
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.75));
  renderer.setSize(window.innerWidth, window.innerHeight);
  composer.setSize(window.innerWidth, window.innerHeight);
  shaderMaterials.forEach((material) => {
    if (material.uniforms.uPixelRatio) material.uniforms.uPixelRatio.value = renderer.getPixelRatio();
  });
});

makeWaterWorld();
makeParticles();
makeRocks();
makeCoralGarden();
makeSeaGrass();
makeSchool();

setTimeout(() => loading.classList.add('hidden'), 650);

function animate() {
  timer.update();
  const delta = Math.min(timer.getDelta(), 0.05);
  const time = timer.getElapsed();
  shaderMaterials.forEach((material) => {
    if (material.uniforms.uTime) material.uniforms.uTime.value = time;
  });

  pointer.lerp(pointerTarget, 0.035);
  const aspectBias = Math.min(window.innerWidth / window.innerHeight, 1.8);
  camera.position.x = Math.sin(time * 0.09) * 0.34 + dragYaw * 3.0 + pointer.x * 0.28;
  camera.position.y = 1.25 + Math.sin(time * 0.13) * 0.15 - dragPitch * 2.2 + pointer.y * 0.12;
  camera.position.z = 9.4 - Math.cos(time * 0.08) * 0.3;
  cameraLook.set(dragYaw * 3.8 + pointer.x * 0.45, 0.2 - dragPitch * 3.1, -5.8 - aspectBias * 0.3);
  camera.lookAt(cameraLook);

  updateSchool(time, delta);
  updateHero(time);
  animatedCorals.forEach((coral, index) => {
    const phase = coral.userData.phase ?? index * 0.73;
    coral.rotation.z = (coral.userData.baseRotation ?? 0) + Math.sin(time * 0.34 + phase) * 0.012;
  });

  composer.render();
  requestAnimationFrame(animate);
}

animate();
