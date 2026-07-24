import * as THREE from 'three';

const HABITAT_ROOT = './assets/models/shallow-habitat';

function seededRandom(seed) {
  let value = seed >>> 0;
  return () => {
    value = (value * 1664525 + 1013904223) >>> 0;
    return value / 4294967296;
  };
}

function makeDynamicBackdrop(image) {
  const texture = new THREE.Texture(image);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.needsUpdate = true;
  texture.minFilter = THREE.LinearMipmapLinearFilter;
  texture.magFilter = THREE.LinearFilter;
  const material = new THREE.ShaderMaterial({
    uniforms: {
      uMap: { value: texture },
      uTime: { value: 0 },
      uFlowStrength: { value: 1 }
    },
    vertexShader: /* glsl */`
      varying vec2 vUv;
      void main() {
        vUv = uv;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
      }
    `,
    fragmentShader: /* glsl */`
      uniform sampler2D uMap;
      uniform float uTime;
      uniform float uFlowStrength;
      varying vec2 vUv;

      float caustic(vec2 p, float time) {
        float a = sin(p.x * 28.0 + time * 0.88 + sin(p.y * 17.0 - time * 0.52));
        float b = sin(p.y * 23.0 - time * 0.72 + sin(p.x * 19.0 + time * 0.41));
        return pow(max(0.0, 1.0 - abs(a + b) * 0.58), 5.0);
      }

      vec2 refractedCurrent(vec2 p, float time) {
        vec2 broad = vec2(
          sin(p.y * 12.0 + time * 0.42) + sin(p.y * 4.7 - time * 0.23) * 0.42,
          sin(p.x * 9.0 - time * 0.34) + sin(p.x * 3.8 + time * 0.2) * 0.36
        );
        vec2 fine = vec2(
          sin((p.x + p.y) * 24.0 - time * 0.62),
          cos((p.x - p.y) * 21.0 + time * 0.53)
        );
        return broad * 0.72 + fine * 0.28;
      }

      void main() {
        vec2 uv = vUv;
        float upperWater = smoothstep(0.2, 1.0, uv.y);
        float refractionStrength = mix(0.0018, 0.0052, upperWater) * uFlowStrength;
        uv += refractedCurrent(uv, uTime) * refractionStrength;
        vec3 color = texture2D(uMap, clamp(uv, 0.002, 0.998)).rgb;
        float lightNet = caustic(uv * vec2(1.0, 1.7), uTime) * mix(0.28, 1.0, upperWater);
        float broadIrradiance = 0.5 + 0.5 * sin(
          uv.y * 7.2 - uTime * 0.32 + sin(uv.x * 8.6 + uTime * 0.23)
        );
        float shaft = pow(max(0.0, sin(uv.x * 10.0 - uTime * 0.18 + uv.y * 2.4)), 4.0)
          * upperWater;
        color *= mix(vec3(0.74, 0.91, 0.98), vec3(0.92, 0.98, 1.03), upperWater * 0.28);
        color *= 0.955 + broadIrradiance * 0.085;
        color += vec3(0.09, 0.18, 0.21) * lightNet * 0.4;
        color += vec3(0.035, 0.075, 0.095) * shaft * 0.32;
        gl_FragColor = vec4(color, 1.0);
      }
    `,
    depthWrite: true,
    depthTest: true
  });
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(7.6, 14.2, 1, 1), material);
  mesh.position.set(0, 0.3, -7.2);
  return { mesh, material, texture };
}

function makeTerrain() {
  const geometry = new THREE.PlaneGeometry(7.4, 15, 44, 76);
  const positions = geometry.attributes.position;
  const colors = new Float32Array(positions.count * 3);
  const sand = new THREE.Color(0x315f62);
  const reef = new THREE.Color(0x163b43);
  for (let index = 0; index < positions.count; index += 1) {
    const x = positions.getX(index);
    const z = positions.getY(index) - 2.4;
    const ridge = Math.sin(x * 1.48 + z * 0.37) * 0.12 + Math.cos(z * 0.81 - x * 0.43) * 0.08;
    const reefRise = Math.max(0, x - 0.25) * 0.18 + Math.max(0, -z - 2.2) * 0.025;
    const y = -2.63 + ridge + reefRise;
    positions.setXYZ(index, x, y, z);
    const mix = THREE.MathUtils.clamp(0.32 + reefRise * 0.52 + Math.sin(x * 2.1 + z) * 0.08, 0, 1);
    const color = sand.clone().lerp(reef, mix);
    colors[index * 3] = color.r;
    colors[index * 3 + 1] = color.g;
    colors[index * 3 + 2] = color.b;
  }
  geometry.setAttribute('color', new THREE.BufferAttribute(colors, 3));
  geometry.computeVertexNormals();
  const material = new THREE.MeshStandardMaterial({
    vertexColors: true,
    roughness: 0.93,
    metalness: 0,
    envMapIntensity: 0.28
  });
  material.name = 'habitat:terrain';
  const mesh = new THREE.Mesh(geometry, material);
  mesh.receiveShadow = false;
  return { mesh, material };
}

function makeCausticFloor() {
  const material = new THREE.ShaderMaterial({
    name: 'habitat:caustic-floor',
    uniforms: { uTime: { value: 0 } },
    vertexShader: /* glsl */`
      varying vec2 vUv;
      void main() {
        vUv = uv;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
      }
    `,
    fragmentShader: /* glsl */`
      uniform float uTime;
      varying vec2 vUv;
      void main() {
        vec2 p = (vUv - 0.5) * vec2(7.2, 14.0);
        float a = sin(p.x * 7.2 + uTime * 0.72 + sin(p.y * 4.1));
        float b = sin(p.y * 6.4 - uTime * 0.58 + sin(p.x * 5.2));
        float lightNet = pow(max(0.0, 1.0 - abs(a + b) * 0.56), 5.0);
        float edge = smoothstep(0.0, 0.12, vUv.x) * smoothstep(0.0, 0.12, 1.0 - vUv.x)
          * smoothstep(0.0, 0.08, vUv.y) * smoothstep(0.0, 0.08, 1.0 - vUv.y);
        gl_FragColor = vec4(0.22, 0.62, 0.7, lightNet * edge * 0.1);
      }
    `,
    transparent: true,
    depthWrite: false,
    depthTest: true,
    blending: THREE.AdditiveBlending,
    side: THREE.DoubleSide
  });
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(7.2, 14, 1, 1), material);
  mesh.rotation.x = -Math.PI / 2;
  mesh.position.set(0, -2.35, -2.4);
  return { mesh, material };
}

function makeWaterSurface() {
  const material = new THREE.ShaderMaterial({
    uniforms: { uTime: { value: 0 } },
    vertexShader: /* glsl */`
      uniform float uTime;
      varying vec2 vUv;
      void main() {
        vUv = uv;
        vec3 p = position;
        p.z += sin(position.x * 1.8 + uTime * 0.42) * 0.08;
        p.z += sin(position.y * 2.4 - uTime * 0.31) * 0.055;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.0);
      }
    `,
    fragmentShader: /* glsl */`
      uniform float uTime;
      varying vec2 vUv;
      void main() {
        float ripples = sin(vUv.x * 42.0 + uTime) * sin(vUv.y * 31.0 - uTime * 0.71);
        float alpha = 0.04 + smoothstep(0.2, 1.0, ripples) * 0.035;
        gl_FragColor = vec4(0.36, 0.83, 0.94, alpha);
      }
    `,
    transparent: true,
    depthWrite: false,
    side: THREE.DoubleSide,
    blending: THREE.AdditiveBlending
  });
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(8, 16, 28, 42), material);
  mesh.rotation.x = Math.PI / 2;
  mesh.position.set(0, 3.12, -1.7);
  return { mesh, material };
}

function makeSwayMaterial(textures) {
  const material = new THREE.MeshPhysicalMaterial({
    map: textures.baseColor,
    normalMap: textures.normal,
    color: 0xc18770,
    roughness: 0.79,
    metalness: 0,
    sheen: 0.2,
    sheenColor: new THREE.Color(0xd59e88),
    transparent: true,
    alphaTest: 0.14,
    depthWrite: true,
    side: THREE.DoubleSide,
    envMapIntensity: 0.46
  });
  material.name = 'habitat:gorgonian-sway';
  material.onBeforeCompile = (shader) => {
    shader.uniforms.uDeepSeaTime = { value: 0 };
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nuniform float uDeepSeaTime;')
      .replace('#include <begin_vertex>', `
        #include <begin_vertex>
        float deepSeaHeight = smoothstep(-0.48, 0.52, position.y);
        float deepSeaObjectPhase = dot(modelMatrix[3].xyz, vec3(0.73, 0.41, 0.29));
        float deepSeaPhase = position.x * 4.7 + position.z * 3.1 + deepSeaObjectPhase;
        transformed.x += sin(uDeepSeaTime * 0.66 + deepSeaPhase) * deepSeaHeight * deepSeaHeight * 0.045;
        transformed.z += cos(uDeepSeaTime * 0.51 + deepSeaPhase) * deepSeaHeight * deepSeaHeight * 0.022;
      `);
    material.userData.shader = shader;
  };
  material.customProgramCacheKey = () => 'deepsea-gorgonian-sway-v1';
  return material;
}

function normalizeHabitatGeometry(source) {
  const geometry = source.geometry.clone();
  geometry.computeBoundingBox();
  const size = geometry.boundingBox.getSize(new THREE.Vector3());
  const center = geometry.boundingBox.getCenter(new THREE.Vector3());
  geometry.translate(-center.x, -geometry.boundingBox.min.y, -center.z);
  geometry.scale(1 / Math.max(size.y, 0.001), 1 / Math.max(size.y, 0.001), 1 / Math.max(size.y, 0.001));
  geometry.computeVertexNormals();
  return geometry;
}

function firstMesh(root) {
  let mesh;
  root.traverse((child) => {
    if (!mesh && child.isMesh) mesh = child;
  });
  return mesh;
}

function collectMaterials(root) {
  const materials = [];
  root.traverse((child) => {
    if (!child.isMesh && !child.isSkinnedMesh) return;
    const candidates = Array.isArray(child.material) ? child.material : [child.material];
    candidates.forEach((material) => {
      if (material && materials.indexOf(material) < 0) materials.push(material);
    });
  });
  return materials;
}

function setArrivalMaterialOpacity(material, reveal) {
  if (!material) return;
  const baseOpacity = material.userData.arrivalBaseOpacity ?? material.opacity ?? 1;
  const baseTransparent = material.userData.arrivalBaseTransparent ?? material.transparent;
  const baseDepthWrite = material.userData.arrivalBaseDepthWrite ?? material.depthWrite;
  material.userData.arrivalBaseOpacity = baseOpacity;
  material.userData.arrivalBaseTransparent = baseTransparent;
  material.userData.arrivalBaseDepthWrite = baseDepthWrite;
  const opacity = THREE.MathUtils.clamp(baseOpacity * reveal, 0, baseOpacity);
  const transparent = baseTransparent || opacity < baseOpacity - 0.004;
  const depthWrite = baseDepthWrite && opacity > 0.92;
  if (material.transparent !== transparent || material.depthWrite !== depthWrite) {
    material.transparent = transparent;
    material.depthWrite = depthWrite;
    material.needsUpdate = true;
  }
  material.opacity = opacity;
}

function revealBetween(progress, start, end) {
  return THREE.MathUtils.smoothstep(progress, start, end);
}

function makeSeagrass(scene) {
  const group = new THREE.Group();
  const random = seededRandom(19021);
  const material = new THREE.MeshPhysicalMaterial({
    color: 0x245b50,
    roughness: 0.86,
    metalness: 0,
    transmission: 0.025,
    thickness: 0.02,
    transparent: true,
    opacity: 0.46,
    side: THREE.DoubleSide,
    depthWrite: false
  });
  material.name = 'habitat:seagrass-current';
  material.onBeforeCompile = (shader) => {
    shader.uniforms.uDeepSeaTime = { value: 0 };
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nuniform float uDeepSeaTime;')
      .replace('#include <begin_vertex>', `
        #include <begin_vertex>
        float deepSeaBlade = smoothstep(0.0, 1.0, uv.y);
        float deepSeaObjectPhase = dot(modelMatrix[3].xyz, vec3(0.91, 0.37, 0.53));
        transformed.x += sin(uDeepSeaTime * 0.82 + position.y * 2.7 + position.x * 8.0 + deepSeaObjectPhase)
          * deepSeaBlade * deepSeaBlade * 0.11;
      `);
    material.userData.shader = shader;
  };
  material.customProgramCacheKey = () => 'deepsea-seagrass-current-v1';
  const blade = new THREE.PlaneGeometry(0.034, 0.66, 1, 8);
  blade.translate(0, 0.33, 0);
  for (let index = 0; index < 42; index += 1) {
    const mesh = new THREE.Mesh(blade, material);
    const side = random() > 0.32 ? 1 : -1;
    mesh.position.set(side * (0.55 + random() * 2.55), -2.52 + random() * 0.12, 1.2 - random() * 6.8);
    mesh.rotation.y = random() * Math.PI;
    mesh.scale.setScalar(0.55 + random() * 0.9);
    group.add(mesh);
  }
  scene.add(group);
  return { group, material };
}

function prepareHeroCoral(scene, gltf) {
  const content = gltf.scene.clone(true);
  let pbrMeshes = 0;
  content.traverse((child) => {
    if (!child.isMesh) return;
    const source = child.material;
    if (source?.map && source?.normalMap && source?.aoMap) pbrMeshes += 1;
    child.material = new THREE.MeshPhysicalMaterial({
      map: source?.map ?? null,
      normalMap: source?.normalMap ?? null,
      aoMap: source?.aoMap ?? null,
      color: 0xc27664,
      roughness: 0.82,
      metalness: 0,
      clearcoat: 0.08,
      clearcoatRoughness: 0.78,
      sheen: 0.16,
      sheenColor: new THREE.Color(0xc99583),
      emissive: new THREE.Color(0x080201),
      emissiveIntensity: 0.035,
      envMapIntensity: 0.54,
      transparent: false,
      depthWrite: true
    });
    if (child.material.map) child.material.map.colorSpace = THREE.SRGBColorSpace;
  });
  content.updateMatrixWorld(true);
  const initial = new THREE.Box3().setFromObject(content);
  const size = initial.getSize(new THREE.Vector3());
  content.scale.setScalar(1.72 / Math.max(size.y, 0.001));
  content.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(content);
  const center = box.getCenter(new THREE.Vector3());
  content.position.set(-center.x, -box.min.y, -center.z);
  const holder = new THREE.Group();
  holder.add(content);
  holder.position.set(1.16, -2.7, 0.12);
  holder.rotation.set(-0.03, -0.34, 0.025);
  scene.add(holder);
  return { holder, pbrMeshes };
}

export async function loadShallowHabitat({ scene, loader, textureLoader, directionImage }) {
  // F-032 需要在暮光带稳定进入时整体退场浅海栖息地。此前浅海各几何直接
  // 挂在 scene 上，无法作为一个真实渲染单元切换，也会让跨带转场写入一个
  // 并不存在的 habitat.root。保持所有浅海节点在同一 Group 内，仍由本适配器
  // 管理其到达动画和材质，不把 Three.js 细节泄漏到上层。
  const root = new THREE.Group();
  root.name = 'light-shallows-habitat';
  scene.add(root);
  const [heroCoralGltf, gorgonianBase, gorgonianNormal, ...gorgonianModels] = await Promise.all([
    loader.loadAsync('./assets/models/smithsonian-corallium.glb'),
    textureLoader.loadAsync(`${HABITAT_ROOT}/gorgonian-base.webp`),
    textureLoader.loadAsync(`${HABITAT_ROOT}/gorgonian-normal.webp`),
    loader.loadAsync(`${HABITAT_ROOT}/gorgonian-1.glb`),
    loader.loadAsync(`${HABITAT_ROOT}/gorgonian-2.glb`),
    loader.loadAsync(`${HABITAT_ROOT}/gorgonian-3.glb`)
  ]);
  gorgonianBase.flipY = false;
  gorgonianBase.colorSpace = THREE.SRGBColorSpace;
  gorgonianNormal.flipY = false;

  const backdrop = makeDynamicBackdrop(directionImage);
  const terrain = makeTerrain();
  const caustics = makeCausticFloor();
  const surface = makeWaterSurface();
  root.add(backdrop.mesh, terrain.mesh, caustics.mesh, surface.mesh);

  const gorgonianMaterial = makeSwayMaterial({ baseColor: gorgonianBase, normal: gorgonianNormal });
  const gorgonianGeometries = gorgonianModels.map((gltf) => normalizeHabitatGeometry(firstMesh(gltf.scene)));
  const random = seededRandom(62291);
  const gorgonians = [];
  for (let index = 0; index < 13; index += 1) {
    const mesh = new THREE.Mesh(gorgonianGeometries[index % gorgonianGeometries.length], gorgonianMaterial);
    const foreground = index < 5;
    mesh.position.set(
      0.58 + random() * 2.25,
      -2.56 + random() * 0.1,
      foreground ? 0.8 - random() * 2.2 : -1.8 - random() * 3.7
    );
    mesh.rotation.y = -0.5 + random() * 1.1;
    mesh.rotation.z = (random() - 0.5) * 0.12;
    mesh.scale.setScalar((foreground ? 0.78 : 0.48) + random() * (foreground ? 0.78 : 0.52));
    root.add(mesh);
    gorgonians.push(mesh);
  }

  const seagrass = makeSeagrass(root);
  const heroCoral = prepareHeroCoral(root, heroCoralGltf);
  const arrival = {
    progress: 1,
    heroCoralBasePosition: heroCoral.holder.position.clone(),
    heroCoralBaseScale: heroCoral.holder.scale.clone(),
    heroCoralMaterials: collectMaterials(heroCoral.holder),
    gorgonianBasePositions: gorgonians.map((mesh) => mesh.position.clone()),
    gorgonianBaseScales: gorgonians.map((mesh) => mesh.scale.clone()),
    gorgonianOffsets: gorgonians.map((mesh, index) => {
      const side = index % 3 === 0 ? -1 : 1;
      return new THREE.Vector3(side * (0.64 + index * 0.025), -0.14 - (index % 4) * 0.04, 0.34 + (index % 5) * 0.05);
    }),
    seagrassBasePosition: seagrass.group.position.clone(),
    seagrassBaseScale: seagrass.group.scale.clone()
  };

  const applyArrivalPresentation = () => {
    const heroReveal = revealBetween(arrival.progress, 0.18, 0.62);
    const fanReveal = revealBetween(arrival.progress, 0.30, 0.90);
    const grassReveal = revealBetween(arrival.progress, 0.44, 1.0);
    heroCoral.holder.visible = heroReveal > 0.018;
    heroCoral.holder.position.copy(arrival.heroCoralBasePosition).addScaledVector(
      new THREE.Vector3(0.82, -0.22, 0.64),
      1 - heroReveal
    );
    heroCoral.holder.scale.copy(arrival.heroCoralBaseScale).multiplyScalar(0.72 + heroReveal * 0.28);
    arrival.heroCoralMaterials.forEach((material) => setArrivalMaterialOpacity(material, heroReveal));

    gorgonians.forEach((mesh, index) => {
      mesh.visible = fanReveal > 0.018;
      mesh.position.copy(arrival.gorgonianBasePositions[index]).addScaledVector(
        arrival.gorgonianOffsets[index],
        1 - fanReveal
      );
      mesh.scale.copy(arrival.gorgonianBaseScales[index]).multiplyScalar(0.76 + fanReveal * 0.24);
    });
    setArrivalMaterialOpacity(gorgonianMaterial, fanReveal);

    seagrass.group.visible = grassReveal > 0.018;
    seagrass.group.position.copy(arrival.seagrassBasePosition).addScaledVector(
      new THREE.Vector3(-0.46, -0.18, 0.38),
      1 - grassReveal
    );
    seagrass.group.scale.copy(arrival.seagrassBaseScale).multiplyScalar(0.74 + grassReveal * 0.26);
    setArrivalMaterialOpacity(seagrass.material, grassReveal);
  };

  const arrivalReport = () => {
    const heroVisible = heroCoral.holder.visible && revealBetween(arrival.progress, 0.18, 0.62) >= 0.08;
    const gorgoniansVisible = gorgonians.filter((mesh) => mesh.visible).length;
    const grassVisible = seagrass.group.visible ? 1 : 0;
    return {
      progress: Number(arrival.progress.toFixed(4)),
      habitatSubjectCount: (heroVisible ? 1 : 0) + gorgoniansVisible + grassVisible,
      heroCoralVisible: heroVisible,
      gorgonianCount: gorgoniansVisible,
      seagrassVisible: grassVisible > 0
    };
  };
  const ecologyAtmosphere = {
    flowStrength: 1,
    targetFlowStrength: 1,
    commandCount: 0,
    lastDirectiveId: ''
  };
  return {
    root,
    heroCoral: heroCoral.holder,
    /** F-030 只轻调远景水流/焦散的既有 uniform，不触碰主灯或竖屏构图。 */
    applyEcologyDirective({ kind, strength, variantSeed, directiveId }) {
      if (kind !== 'shift-light') return { applied: false, flowStrength: ecologyAtmosphere.targetFlowStrength };
      const sign = variantSeed % 2 === 0 ? 1 : -1;
      ecologyAtmosphere.targetFlowStrength = THREE.MathUtils.clamp(
        1 + sign * strength * 0.22,
        0.88,
        1.12
      );
      ecologyAtmosphere.commandCount += 1;
      ecologyAtmosphere.lastDirectiveId = directiveId;
      return { applied: true, flowStrength: ecologyAtmosphere.targetFlowStrength };
    },
    /** F-031：真实珊瑚、海扇和海草的汇入只发生在渲染适配器内部。 */
    setArrivalProgress(progress) {
      arrival.progress = THREE.MathUtils.clamp(progress, 0, 1);
      applyArrivalPresentation();
    },
    arrivalReport,
    update(time) {
      ecologyAtmosphere.flowStrength = THREE.MathUtils.lerp(
        ecologyAtmosphere.flowStrength,
        ecologyAtmosphere.targetFlowStrength,
        0.025
      );
      backdrop.material.uniforms.uTime.value = time;
      backdrop.material.uniforms.uFlowStrength.value = ecologyAtmosphere.flowStrength;
      caustics.material.uniforms.uTime.value = time;
      surface.material.uniforms.uTime.value = time;
      gorgonianMaterial.userData.shader && (gorgonianMaterial.userData.shader.uniforms.uDeepSeaTime.value = time);
      seagrass.material.userData.shader && (seagrass.material.userData.shader.uniforms.uDeepSeaTime.value = time);
      applyArrivalPresentation();
    },
    report() {
      return {
        realtime3DHabitat: true,
        dynamicBackdropFlow: true,
        backgroundRefractionOctaves: 2,
        movingIrradianceField: true,
        dynamicCaustics: true,
        dynamicWaterSurface: true,
        swayingGorgonians: gorgonians.length,
        swayingSeagrass: seagrass.group.children.length,
        photogrammetryCoralPbrMeshes: heroCoral.pbrMeshes,
        parallaxLayers: 4,
        ecologyAtmosphere: {
          boundedFlowRange: [0.88, 1.12],
          flowStrength: Number(ecologyAtmosphere.flowStrength.toFixed(3)),
          commandCount: ecologyAtmosphere.commandCount,
          lastDirectiveId: ecologyAtmosphere.lastDirectiveId
        },
        arrival: arrivalReport()
      };
    }
  };
}
