import * as THREE from 'three';

function clamp(value, minimum, maximum) {
  return Math.max(minimum, Math.min(maximum, value));
}

function materialWithBaseOpacity(material, opacity) {
  material.userData.twilightBaseOpacity = opacity;
  material.opacity = 0;
  material.transparent = true;
  material.depthWrite = false;
  return material;
}

function setOpacity(material, progress) {
  if (!material || material.userData.twilightBaseOpacity === undefined) return;
  material.opacity = material.userData.twilightBaseOpacity * progress;
}

function createMarineSnow() {
  const count = 260;
  const positions = new Float32Array(count * 3);
  const drift = new Float32Array(count);
  for (let index = 0; index < count; index += 1) {
    const offset = index * 3;
    positions[offset] = ((index * 37) % 97) / 97 * 13 - 6.5;
    positions[offset + 1] = ((index * 71) % 101) / 101 * 10 - 4.8;
    positions[offset + 2] = -((index * 53) % 89) / 89 * 17 - 0.8;
    drift[index] = ((index * 19) % 31) / 31;
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  geometry.setAttribute('drift', new THREE.BufferAttribute(drift, 1));
  const material = materialWithBaseOpacity(new THREE.PointsMaterial({
    color: 0x9bdbe5,
    size: 0.032,
    sizeAttenuation: true,
    blending: THREE.AdditiveBlending,
    toneMapped: false
  }), 0.48);
  return { points: new THREE.Points(geometry, material), material, positions, drift };
}

/**
 * 中层水体不是一张蓝色背景：反向包围的渐层穹顶、深度雾带、海雪和余光体积共同
 * 建立仍有层次的水体。所有元素都是真实场景几何，不改写用户相机。
 */
export function createTwilightDriftHabitat({ scene }) {
  const root = new THREE.Group();
  root.name = 'twilight-drift-habitat';
  root.visible = false;
  const materials = [];
  const domeMaterial = materialWithBaseOpacity(new THREE.ShaderMaterial({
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
        float vertical = clamp((vPosition.y + 16.0) / 32.0, 0.0, 1.0);
        vec3 deep = vec3(0.002, 0.012, 0.041);
        vec3 mid = vec3(0.016, 0.09, 0.17);
        vec3 upper = vec3(0.055, 0.19, 0.29);
        vec3 color = mix(deep, mid, smoothstep(0.08, 0.58, vertical));
        color = mix(color, upper, smoothstep(0.54, 1.0, vertical) * (0.78 - uLightShift * 0.28));
        float veil = sin(vPosition.x * 0.19 + uTime * 0.035) * 0.012 + sin(vPosition.z * 0.12 - uTime * 0.024) * 0.009;
        gl_FragColor = vec4(color + veil, uProgress);
      }
    `,
    side: THREE.BackSide,
    transparent: true,
    depthWrite: false,
    toneMapped: false
  }), 1);
  const dome = new THREE.Mesh(new THREE.SphereGeometry(38, 42, 26), domeMaterial);
  root.add(dome);
  materials.push(domeMaterial);

  const veilMaterial = materialWithBaseOpacity(new THREE.MeshBasicMaterial({
    color: 0x4faec8,
    blending: THREE.AdditiveBlending,
    side: THREE.DoubleSide,
    toneMapped: false
  }), 0.09);
  const veils = [];
  for (let index = 0; index < 6; index += 1) {
    const veil = new THREE.Mesh(new THREE.PlaneGeometry(9 + index * 0.75, 16), veilMaterial.clone());
    veil.material.userData.twilightBaseOpacity = 0.042 + index * 0.008;
    veil.position.set((index - 2.5) * 1.9, 2.8 - index * 0.75, -6 - index * 1.55);
    veil.rotation.set(0, (index - 3) * 0.16, (index % 2 ? 1 : -1) * 0.11);
    veil.userData.baseY = veil.position.y;
    veil.userData.phase = index * 0.91;
    root.add(veil);
    veils.push(veil);
    materials.push(veil.material);
  }

  const snow = createMarineSnow();
  root.add(snow.points);
  materials.push(snow.material);
  const contourMaterial = materialWithBaseOpacity(new THREE.MeshBasicMaterial({
    color: 0x6ec8d9,
    blending: THREE.AdditiveBlending,
    side: THREE.DoubleSide,
    toneMapped: false
  }), 0.16);
  const contours = [];
  for (let index = 0; index < 6; index += 1) {
    const contour = new THREE.Mesh(new THREE.TorusGeometry(1.1 + index * 0.14, 0.012, 8, 48), contourMaterial.clone());
    contour.material.userData.twilightBaseOpacity = 0.08 + index * 0.009;
    contour.position.set((index % 2 ? -1 : 1) * (1.4 + index * 0.12), -1.9 + index * 0.62, -4.5 - index * 1.1);
    contour.rotation.set(Math.PI / 2 + index * 0.13, index * 0.32, index * 0.18);
    contour.userData.baseX = contour.position.x;
    contour.userData.baseRotationZ = contour.rotation.z;
    contour.userData.phase = index * 0.64;
    root.add(contour);
    contours.push(contour);
    materials.push(contour.material);
  }
  scene.add(root);
  let transitionProgress = 0;
  let lightShift = 0;
  let lastDirectiveId = '';

  function setTransitionProgress(nextProgress) {
    transitionProgress = clamp(nextProgress, 0, 1);
    root.visible = transitionProgress > 0.001;
    const eased = THREE.MathUtils.smootherstep(transitionProgress, 0, 1);
    materials.forEach((material) => setOpacity(material, eased));
    domeMaterial.uniforms.uProgress.value = eased;
  }

  function applyEcologyDirective(directive) {
    lastDirectiveId = directive.directiveId;
    if (directive.kind === 'shift-light') lightShift = clamp(directive.strength, 0, 1);
  }

  function update(time) {
    if (transitionProgress <= 0.001) return;
    domeMaterial.uniforms.uTime.value = time;
    domeMaterial.uniforms.uLightShift.value = lightShift;
    veils.forEach((veil) => {
      veil.position.y = veil.userData.baseY + Math.sin(time * 0.11 + veil.userData.phase) * 0.32;
      veil.rotation.z = Math.sin(time * 0.08 + veil.userData.phase) * 0.15;
    });
    contours.forEach((contour) => {
      contour.rotation.z = contour.userData.baseRotationZ + time * 0.027 +
        Math.sin(time * 0.18 + contour.userData.phase) * 0.018;
      contour.position.x = contour.userData.baseX +
        Math.sin(time * 0.09 + contour.userData.phase) * 0.13;
    });
    snow.points.rotation.y = Math.sin(time * 0.04) * 0.1;
    snow.points.position.y = Math.sin(time * 0.07) * 0.12;
  }

  function report() {
    return {
      volumeLayers: veils.length,
      marineSnowParticles: 260,
      lifeStreamSubjectCount: contours.length,
      renderer: 'three-volume-geometry-v1',
      lastDirectiveId,
      transitionProgress: Number(transitionProgress.toFixed(3))
    };
  }

  setTransitionProgress(0);
  return {
    root,
    heroCoral: null,
    setTransitionProgress,
    applyEcologyDirective,
    update,
    arrivalReport: () => ({ habitatSubjectCount: contours.length }),
    report
  };
}
