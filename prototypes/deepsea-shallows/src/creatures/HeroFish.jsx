import { useMemo, useRef } from 'react';
import { useFrame } from '@react-three/fiber';
import * as THREE from 'three';
import { useExperience } from '../state/store.js';

// 程序化镰鱼（Zanclus cornutus）— 自研，对齐设计稿轮廓与条纹
function useHeroModel() {
  return useMemo(() => {
    const group = new THREE.Group();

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
          // 两条黑色竖带：过眼带与鳃后带
          float band1 = 1.0 - smoothstep(0.10, 0.16, abs(x - 0.38));
          float band2 = 1.0 - smoothstep(0.13, 0.2, abs(x + 0.28));
          // 尾部与腹鳍区域金色
          float tailGold = 1.0 - smoothstep(-0.62, -0.4, x);
          vec3 stripeColor = ivory;
          stripeColor = mix(stripeColor, gold, tailGold);
          stripeColor = mix(stripeColor, ink, max(band1, band2));
          diffuseColor.rgb *= stripeColor;
        `);
    };
    bodyMaterial.customProgramCacheKey = () => 'deepsea-hero-stripes-v1';

    const body = new THREE.Mesh(new THREE.SphereGeometry(1, 42, 28), bodyMaterial);
    body.scale.set(1.18, 0.72, 0.22);
    body.castShadow = true;
    group.add(body);

    const finMaterial = new THREE.MeshPhysicalMaterial({
      color: 0xf5f2e4,
      emissive: 0x2a2a22,
      transparent: true,
      opacity: 0.86,
      roughness: 0.4,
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
    dorsalShape.moveTo(-0.42, 0.52);
    dorsalShape.bezierCurveTo(-0.3, 1.5, -0.05, 2.3, 0.08, 3.0);
    dorsalShape.bezierCurveTo(0.16, 1.6, 0.22, 0.8, 0.34, 0.5);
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

    // 点选代理：比本体略大的隐形球
    const pickSphere = new THREE.Mesh(
      new THREE.SphereGeometry(1.9, 12, 8),
      new THREE.MeshBasicMaterial({ visible: false }),
    );
    pickSphere.name = 'hero-pick';
    group.add(pickSphere);

    group.scale.setScalar(0.58);
    return group;
  }, []);
}

const CURVE = new THREE.CatmullRomCurve3([
  new THREE.Vector3(-7, 0.2, -2.8),
  new THREE.Vector3(-3, 1.5, -3.4),
  new THREE.Vector3(1.2, 0.8, -2.3),
  new THREE.Vector3(5.6, 1.6, -3.0),
  new THREE.Vector3(8.6, 0.2, -4.4),
  new THREE.Vector3(4.0, -0.4, -6.6),
  new THREE.Vector3(-2.4, 0.4, -6.2),
  new THREE.Vector3(-7, 0.2, -2.8),
], true, 'catmullrom', 0.36);

export default function HeroFish() {
  const model = useHeroModel();
  const select = useExperience((s) => s.select);
  const FORWARD = useMemo(() => new THREE.Vector3(1, 0, 0), []);

  useFrame((state) => {
    const time = state.clock.elapsedTime;
    const t = (time * 0.028 + 0.12) % 1;
    const p = CURVE.getPointAt(t);
    const tan = CURVE.getTangentAt(t).normalize();
    model.position.copy(p);
    model.quaternion.setFromUnitVectors(FORWARD, tan);
    model.rotateX(Math.sin(time * 0.7) * 0.06);
    model.userData.tail.rotation.y = Math.sin(time * 4.4) * 0.34;
    // 供自动化验证读取的主角屏幕坐标
    const v = p.clone().project(state.camera);
    window.__heroScreen = { x: (v.x * 0.5 + 0.5) * window.innerWidth, y: (-v.y * 0.5 + 0.5) * window.innerHeight };
  });

  return (
    <primitive
      object={model}
      onClick={(e) => {
        e.stopPropagation();
        select('hero', [e.point.x, e.point.y, e.point.z]);
      }}
    />
  );
}
