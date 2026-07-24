import * as THREE from 'three';

function clamp(value, minimum, maximum) {
  return Math.max(minimum, Math.min(maximum, value));
}

function opacityMaterial(material, opacity) {
  material.transparent = true;
  material.opacity = 0;
  material.depthWrite = false;
  material.userData.midnightBaseOpacity = opacity;
  return material;
}

function setOpacity(material, progress) {
  if (material?.userData?.midnightBaseOpacity === undefined) return;
  material.opacity = material.userData.midnightBaseOpacity * progress;
}

function createSlowParticles() {
  const count = 170;
  const positions = new Float32Array(count * 3);
  const phases = new Float32Array(count);
  for (let index = 0; index < count; index += 1) {
    const offset = index * 3;
    positions[offset] = (((index * 37) % 149) / 149 - 0.5) * 14;
    positions[offset + 1] = (((index * 71) % 131) / 131 - 0.5) * 10;
    positions[offset + 2] = -1.2 - ((index * 53) % 167) / 167 * 17;
    phases[index] = ((index * 19) % 47) / 47;
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  geometry.setAttribute('phase', new THREE.BufferAttribute(phases, 1));
  const material = opacityMaterial(new THREE.PointsMaterial({
    color: 0x83cce1,
    size: 0.018,
    sizeAttenuation: true,
    blending: THREE.AdditiveBlending,
    toneMapped: false
  }), 0.34);
  return { points: new THREE.Points(geometry, material), material, positions, phases };
}

/**
 * 午夜水体不是纯黑背景或一张深色贴图：反向穹顶、低频雾带、缓慢颗粒和远处
 * 生物发光轮廓形成可辨水层。所有元素均为三维几何或 shader，不改变用户相机。
 */
export function createMidnightFlowHabitat({ scene }) {
  const root = new THREE.Group();
  root.name = 'midnight-flow-habitat';
  root.visible = false;
  const materials = [];
  let lightShift = 0;
  const domeMaterial = opacityMaterial(new THREE.ShaderMaterial({
    uniforms: {
      uProgress: { value: 0 },
      uTime: { value: 0 },
      uLightShift: { value: 0 }
    },
    vertexShader: `varying vec3 vPosition; void main() { vPosition = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
    fragmentShader: `
      uniform float uProgress;
      uniform float uTime;
      uniform float uLightShift;
      varying vec3 vPosition;
      void main() {
        float vertical = clamp((vPosition.y + 18.0) / 36.0, 0.0, 1.0);
        vec3 abyss = vec3(0.0007, 0.002, 0.009);
        vec3 water = vec3(0.005, 0.025, 0.064);
        vec3 residual = vec3(0.012, 0.056, 0.104);
        vec3 color = mix(abyss, water, smoothstep(0.14, 0.68, vertical));
        color = mix(color, residual, smoothstep(0.72, 1.0, vertical) * (0.32 - uLightShift * 0.12));
        float veil = sin(vPosition.x * 0.12 + uTime * 0.02) * 0.003 + sin(vPosition.z * 0.09 - uTime * 0.015) * 0.004;
        gl_FragColor = vec4(color + veil, uProgress);
      }
    `,
    side: THREE.BackSide,
    transparent: true,
    depthWrite: false,
    toneMapped: false
  }), 1);
  const dome = new THREE.Mesh(new THREE.SphereGeometry(44, 44, 28), domeMaterial);
  root.add(dome);
  materials.push(domeMaterial);

  const veils = [];
  for (let index = 0; index < 5; index += 1) {
    const material = opacityMaterial(new THREE.MeshBasicMaterial({
      color: index % 2 === 0 ? 0x17486c : 0x0f304e,
      blending: THREE.AdditiveBlending,
      side: THREE.DoubleSide,
      toneMapped: false
    }), 0.018 + index * 0.009);
    const veil = new THREE.Mesh(new THREE.PlaneGeometry(10 + index * 1.2, 17), material);
    veil.position.set((index - 2) * 2.15, 2.4 - index * 0.9, -7 - index * 1.8);
    veil.rotation.set(0, (index - 2) * 0.18, index % 2 === 0 ? 0.1 : -0.12);
    veil.userData.baseY = veil.position.y;
    veil.userData.phase = index * 0.73;
    root.add(veil);
    veils.push(veil);
    materials.push(material);
  }

  const particles = createSlowParticles();
  root.add(particles.points);
  materials.push(particles.material);

  const lightBodies = [];
  for (let index = 0; index < 9; index += 1) {
    const material = opacityMaterial(new THREE.MeshBasicMaterial({
      color: index % 2 === 0 ? 0x76d8ff : 0x3d88c9,
      blending: THREE.AdditiveBlending,
      side: THREE.DoubleSide,
      toneMapped: false
    }), 0.1 + (index % 3) * 0.026);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.08 + index * 0.012, 0.006, 6, 26), material);
    ring.position.set((index % 3 - 1) * 2.0 + index * 0.07, -1.5 + Math.floor(index / 3) * 0.9, -5.2 - index * 0.72);
    ring.rotation.set(Math.PI / 2 + index * 0.16, index * 0.24, index * 0.18);
    ring.userData.baseY = ring.position.y;
    ring.userData.phase = index * 0.62;
    root.add(ring);
    lightBodies.push(ring);
    materials.push(material);
  }
  scene.add(root);
  let transitionProgress = 0;

  function setTransitionProgress(nextProgress) {
    transitionProgress = clamp(nextProgress, 0, 1);
    root.visible = transitionProgress > 0.001;
    const eased = THREE.MathUtils.smootherstep(transitionProgress, 0, 1);
    materials.forEach((material) => setOpacity(material, eased));
    domeMaterial.uniforms.uProgress.value = eased;
  }

  function update(time) {
    if (transitionProgress <= 0.001) return;
    domeMaterial.uniforms.uTime.value = time;
    domeMaterial.uniforms.uLightShift.value = lightShift;
    veils.forEach((veil) => {
      veil.position.y = veil.userData.baseY + Math.sin(time * 0.1 + veil.userData.phase) * 0.24;
      veil.rotation.y += Math.sin(time * 0.04 + veil.userData.phase) * 0.0007;
    });
    particles.points.rotation.y = Math.sin(time * 0.025) * 0.11;
    particles.points.position.y = Math.sin(time * 0.07) * 0.2;
    lightBodies.forEach((ring) => {
      ring.position.y = ring.userData.baseY + Math.sin(time * 0.35 + ring.userData.phase) * 0.09;
      ring.rotation.z += 0.0012 + Math.sin(time * 0.19 + ring.userData.phase) * 0.0007;
      ring.material.opacity = ring.material.userData.midnightBaseOpacity * transitionProgress *
        (0.62 + Math.sin(time * 0.54 + ring.userData.phase) * 0.22);
    });
  }

  function applyEcologyDirective(directive) {
    if (directive.kind !== 'shift-light') return { appliedEntityCount: 0 };
    lightShift = clamp(directive.strength, 0, 1);
    return { appliedEntityCount: veils.length + lightBodies.length };
  }

  function report() {
    return {
      bioluminescentSubjectCount: lightBodies.length,
      marineSnowParticleCount: 170,
      waterLayers: 1 + veils.length,
      renderer: 'three-inverse-shader-dome-and-geometry-v1',
      transitionProgress: Number(transitionProgress.toFixed(3)),
      lightShift: Number(lightShift.toFixed(3))
    };
  }

  setTransitionProgress(0);
  return { root, setTransitionProgress, update, applyEcologyDirective, report };
}
