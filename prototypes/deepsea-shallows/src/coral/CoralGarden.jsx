import { useMemo } from 'react';
import * as THREE from 'three';
import { useFrame } from '@react-three/fiber';
import { useGLTF } from '@react-three/drei';
import { makeRand } from '../lib/random.js';

const FLOOR_Y = -3.0;

// 真实模型布景：file → 各子件的摆放
const PLACEMENTS = [
  // 右侧与中央主视觉：大型珊瑚组合
  { file: 'coral-reef-set', piece: 0, position: [5.6, FLOOR_Y, -8.6], scale: 2.6, rotationY: -0.4 },
  { file: 'coral-reef-set', piece: 1, position: [7.4, FLOOR_Y, -11.0], scale: 2.2, rotationY: 0.7 },
  { file: 'coral-reef-set', piece: 2, position: [-6.6, FLOOR_Y, -10.6], scale: 2.3, rotationY: 1.9 },
  { file: 'coral-reef-set', piece: 3, position: [-4.2, FLOOR_Y, -7.4], scale: 1.8, rotationY: -1.1 },
  { file: 'coral-reef-set', piece: 4, position: [2.2, FLOOR_Y, -11.8], scale: 2.1, rotationY: 2.6 },
  { file: 'coral-reef-set', piece: 5, position: [-9.6, FLOOR_Y, -13.6], scale: 2.5, rotationY: 0.2 },
  { file: 'coral-reef-set', piece: 6, position: [9.4, FLOOR_Y, -14.6], scale: 2.3, rotationY: -2.2 },
  { file: 'coral-reef-set', piece: 7, position: [0.4, FLOOR_Y, -16.4], scale: 2.8, rotationY: 1.2 },
  { file: 'coral-reef-set', piece: 0, position: [-1.8, FLOOR_Y, -12.6], scale: 2.0, rotationY: 2.9 },
  { file: 'coral-reef-set', piece: 2, position: [10.8, FLOOR_Y, -8.4], scale: 1.9, rotationY: 0.4 },
  { file: 'coral-reef-set4', piece: 0, position: [-2.6, FLOOR_Y, -14.8], scale: 2.1, rotationY: 0.9 },
  { file: 'coral-reef-set4', piece: 1, position: [8.6, FLOOR_Y, -6.4], scale: 1.7, rotationY: -1.6 },
  { file: 'coral-reef-set4', piece: 2, position: [-8.2, FLOOR_Y, -8.8], scale: 2.0, rotationY: 2.2 },
  { file: 'coral-reef-set4', piece: 3, position: [3.8, FLOOR_Y, -6.2], scale: 1.5, rotationY: -0.8 },
  { file: 'coral-reef-set4', piece: 1, position: [-11.6, FLOOR_Y, -10.4], scale: 1.8, rotationY: 0.6 },
  { file: 'coral-reef-set5', piece: 0, position: [-5.4, FLOOR_Y, -12.8], scale: 2.0, rotationY: 1.4 },
  { file: 'coral-reef-set5', piece: 1, position: [6.8, FLOOR_Y, -13.2], scale: 2.1, rotationY: -2.8 },
  { file: 'coral-reef-set5', piece: 2, position: [-1.2, FLOOR_Y, -9.4], scale: 1.7, rotationY: 0.5 },
  { file: 'coral-reef-set5', piece: 3, position: [-10.8, FLOOR_Y, -11.6], scale: 2.2, rotationY: -0.3 },
  { file: 'coral-reef-set5', piece: 4, position: [11.0, FLOOR_Y, -10.2], scale: 2.1, rotationY: 2.0 },
  { file: 'coral-reef-set5', piece: 2, position: [1.8, FLOOR_Y, -15.6], scale: 1.9, rotationY: 1.8 },
  // 橙色点缀珊瑚
  { file: 'orange-coral', piece: 0, position: [4.6, FLOOR_Y, -7.6], scale: 2.0, rotationY: 0.4 },
  { file: 'orange-coral', piece: 0, position: [-3.4, FLOOR_Y, -6.4], scale: 1.5, rotationY: 2.4 },
  { file: 'orange-coral', piece: 0, position: [9.8, FLOOR_Y, -12.2], scale: 1.7, rotationY: 1.1 },
  { file: 'coral-google', piece: 0, position: [-7.4, FLOOR_Y, -6.8], scale: 2.2, rotationY: -1.8 },
  { file: 'coral-google', piece: 0, position: [1.6, FLOOR_Y, -13.6], scale: 1.8, rotationY: 0.9 },
  { file: 'coral-google', piece: 0, position: [-5.8, FLOOR_Y, -15.4], scale: 2.0, rotationY: 2.7 },
  // 海葵
  { file: 'anemone-google', piece: 0, position: [-0.8, FLOOR_Y + 0.28, -4.9], scale: 1.0, rotationY: 0 },
  { file: 'anemone-google', piece: 0, position: [4.2, FLOOR_Y + 0.28, -6.9], scale: 0.8, rotationY: 1.3 },
  { file: 'anemone-google', piece: 0, position: [-7.8, FLOOR_Y + 0.18, -5.8], scale: 0.75, rotationY: 2.5 },
];

const FILES = ['coral-reef-set', 'coral-reef-set4', 'coral-reef-set5', 'orange-coral', 'coral-google', 'anemone-google'];

function useCoralPieces() {
  const setA = useGLTF('/assets/models/coral-reef-set.glb');
  const set4 = useGLTF('/assets/models/coral-reef-set4.glb');
  const set5 = useGLTF('/assets/models/coral-reef-set5.glb');
  const orange = useGLTF('/assets/models/orange-coral.glb');
  const google = useGLTF('/assets/models/coral-google.glb');
  const anemone = useGLTF('/assets/models/anemone-google.glb');

  return useMemo(() => {
    const scenes = {
      'coral-reef-set': setA.scene,
      'coral-reef-set4': set4.scene,
      'coral-reef-set5': set5.scene,
      'orange-coral': orange.scene,
      'coral-google': google.scene,
      'anemone-google': anemone.scene,
    };
    const pieces = {};
    Object.entries(scenes).forEach(([key, scene]) => {
      const list = [];
      scene.traverse((child) => {
        if (child.isMesh) list.push(child);
      });
      pieces[key] = list.map((mesh) => {
        const geometry = mesh.geometry.clone();
        geometry.computeBoundingBox();
        const center = new THREE.Vector3();
        geometry.boundingBox.getCenter(center);
        geometry.translate(-center.x, -geometry.boundingBox.min.y, -center.z);
        const material = mesh.material.clone();
        if (material.color) material.color.offsetHSL(0, 0.1, 0.03);
        material.roughness = 0.7;
        material.emissive = material.color ? material.color.clone().multiplyScalar(0.22) : new THREE.Color(0x000000);
        return { geometry, material };
      });
    });
    return pieces;
  }, [setA, set4, set5, orange, google, anemone]);
}

// 程序化橙色海扇（自研）：设计稿右侧主视觉
function makeFanGeometry(width, height, seed) {
  const { rand } = makeRand(seed);
  const geometries = [];
  const lines = Math.round(width * 12);
  for (let i = 0; i < lines; i += 1) {
    const x = THREE.MathUtils.mapLinear(i, 0, lines - 1, -width / 2, width / 2);
    const h = height * (0.7 + Math.sin((i / lines) * Math.PI) * 0.35) * rand(0.86, 1.05);
    const points = [
      new THREE.Vector3(x * 0.18, 0, 0),
      new THREE.Vector3(x * 0.55 + rand(-0.1, 0.1), h * 0.34, rand(-0.08, 0.08)),
      new THREE.Vector3(x * 0.82 + rand(-0.12, 0.12), h * 0.7, rand(-0.12, 0.12)),
      new THREE.Vector3(x, h, rand(-0.12, 0.12)),
    ];
    geometries.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(points), 16, width * 0.024, 5, false));
    if (i > 0 && i % 2 === 0) {
      const y = h * rand(0.35, 0.75);
      const cross = [
        new THREE.Vector3(x * 0.45, y, 0),
        new THREE.Vector3(x * 0.1, y + rand(0.08, 0.22), 0),
        new THREE.Vector3(-x * 0.25, y + rand(0.12, 0.3), 0),
      ];
      geometries.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(cross), 9, width * 0.016, 5, false));
    }
  }
  return geometries;
}

const FANS = [
  { position: [5.6, FLOOR_Y + 0.2, -8.0], width: 4.2, height: 6.4, color: 0xff704c, seed: 101, rotationY: -0.35 },
  { position: [7.6, FLOOR_Y + 0.1, -9.6], width: 3.0, height: 4.6, color: 0xf06054, seed: 505, rotationY: -0.15 },
  { position: [-6.8, FLOOR_Y, -11.5], width: 2.8, height: 4.3, color: 0xf06054, seed: 202, rotationY: 0.5 },
  { position: [8.8, FLOOR_Y, -14.5], width: 3.4, height: 5.1, color: 0xe46755, seed: 303, rotationY: -0.6 },
  { position: [-2.8, FLOOR_Y, -15.2], width: 2.0, height: 3.2, color: 0xef8a6e, seed: 404, rotationY: 0.2 },
];

function SeaFans() {
  const fans = useMemo(() => FANS.map((fan) => {
    const geometries = makeFanGeometry(fan.width, fan.height, fan.seed);
    const material = new THREE.MeshStandardMaterial({
      color: fan.color,
      emissive: new THREE.Color(fan.color).multiplyScalar(0.45),
      roughness: 0.68,
      side: THREE.DoubleSide,
    });
    return { ...fan, geometries, material };
  }), []);

  const refs = useMemo(() => [], []);
  useFrame((state) => {
    const time = state.clock.elapsedTime;
    refs.forEach((group, i) => {
      if (group) group.rotation.z = Math.sin(time * 0.34 + i * 1.7) * 0.012;
    });
  });

  return fans.map((fan, i) => (
    <group key={i} position={fan.position} rotation={[0, fan.rotationY, 0]} ref={(g) => { refs[i] = g; }}>
      {fan.geometries.map((geo, j) => (
        <mesh key={j} geometry={geo} material={fan.material} castShadow={j % 3 === 0} />
      ))}
    </group>
  ));
}

function SeaGrass() {
  const COUNT = 90;
  const { geometry, material, mesh } = useMemo(() => {
    const blade = new THREE.PlaneGeometry(0.09, 1.8, 1, 7);
    blade.translate(0, 0.9, 0);
    const mat = new THREE.ShaderMaterial({
      side: THREE.DoubleSide,
      transparent: true,
      uniforms: { uTime: { value: 0 }, uColor: { value: new THREE.Color(0x083a38) } },
      vertexShader: /* glsl */`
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
      fragmentShader: /* glsl */`
        uniform vec3 uColor;
        varying float vHeight;
        void main() {
          vec3 c = mix(uColor * .28, uColor * 1.25, vHeight);
          gl_FragColor = vec4(c, .72);
        }
      `,
    });
    const inst = new THREE.InstancedMesh(blade, mat, COUNT);
    const { rand } = makeRand(8181);
    const dummy = new THREE.Object3D();
    for (let i = 0; i < COUNT; i += 1) {
      dummy.position.set(rand(-14, 14), FLOOR_Y, rand(-16, -5));
      dummy.rotation.y = rand(0, Math.PI * 2);
      dummy.scale.set(rand(0.55, 1.3), rand(0.5, 1.55), 1);
      dummy.updateMatrix();
      inst.setMatrixAt(i, dummy.matrix);
    }
    return { geometry: blade, material: mat, mesh: inst };
  }, []);

  useFrame((state) => {
    material.uniforms.uTime.value = state.clock.elapsedTime;
  });

  return <primitive object={mesh} />;
}

export default function CoralGarden() {
  const pieces = useCoralPieces();

  return (
    <group>
      {PLACEMENTS.map((p, i) => {
        const piece = pieces[p.file]?.[p.piece];
        if (!piece) return null;
        return (
          <mesh
            key={i}
            geometry={piece.geometry}
            material={piece.material}
            position={p.position}
            scale={p.scale}
            rotation={[0, p.rotationY, 0]}
            castShadow={i % 4 === 0}
            receiveShadow
          />
        );
      })}
      <SeaFans />
      <SeaGrass />
    </group>
  );
}

FILES.forEach((f) => useGLTF.preload(`/assets/models/${f}.glb`));
