import { useMemo } from 'react';
import { useFrame } from '@react-three/fiber';
import * as THREE from 'three';
import { useGLTF } from '@react-three/drei';
import { mulberry32 } from '../lib/random.js';

function useCausticFloor() {
  return useMemo(() => {
    const material = new THREE.ShaderMaterial({
      uniforms: {
        uTime: { value: 0 },
        uSand: { value: new THREE.Color(0x0a2233) },
        uDeep: { value: new THREE.Color(0x030b16) },
      },
      vertexShader: /* glsl */`
        varying vec3 vPosition;
        varying vec2 vUv;
        void main() {
          vPosition = position;
          vUv = uv;
          gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
        }
      `,
      fragmentShader: /* glsl */`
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
          vec3 base = mix(uDeep, uSand, fade * .45);
          float light = caustic(vUv * 5.0) * smoothstep(.08, .8, vUv.y);
          base += vec3(.10, .40, .50) * light * .55;
          float ripple = sin(vPosition.x * .35) * sin(vPosition.y * .33) * .02;
          gl_FragColor = vec4(base + ripple, 1.0);
        }
      `,
    });
    const geometry = new THREE.PlaneGeometry(55, 55, 96, 96);
    const random = mulberry32(1207);
    const positions = geometry.attributes.position;
    for (let i = 0; i < positions.count; i += 1) {
      const x = positions.getX(i);
      const y = positions.getY(i);
      const z = Math.sin(x * 0.24) * 0.18 + Math.cos(y * 0.18) * 0.28 + (random() - 0.5) * 0.1;
      positions.setZ(i, z);
    }
    geometry.computeVertexNormals();
    return { geometry, material };
  }, []);
}

function Rocks() {
  const coast = useGLTF('/assets/models/rocks-coast.glb');
  const boulder = useGLTF('/assets/models/rocks-boulder.glb');
  const placements = useMemo(() => {
    const random = mulberry32(5150);
    const rand = (min, max) => min + (max - min) * random();
    const list = [];
    for (let i = 0; i < 7; i += 1) {
      list.push({
        kind: i % 2 === 0 ? 'coast' : 'boulder',
        position: [rand(-16, 16), -3.35, rand(-19, -3)],
        rotation: [0, rand(0, Math.PI * 2), 0],
        scale: rand(0.5, 1.15),
      });
    }
    return list;
  }, []);

  return placements.map((p, i) => {
    const source = p.kind === 'coast' ? coast.scene : boulder.scene;
    const clone = source.clone(true);
    clone.traverse((child) => {
      if (child.isMesh) {
        child.castShadow = false;
        child.receiveShadow = true;
        if (child.material) {
          child.material = child.material.clone();
          child.material.color.multiplyScalar(0.18);
          child.material.emissive = new THREE.Color(0x061420);
          child.material.roughness = 0.96;
        }
      }
    });
    return <primitive key={i} object={clone} position={p.position} rotation={p.rotation} scale={p.scale} />;
  });
}

export default function Seafloor() {
  const { geometry, material } = useCausticFloor();
  useFrame((state) => {
    material.uniforms.uTime.value = state.clock.elapsedTime;
  });
  return (
    <group>
      <mesh geometry={geometry} material={material} position={[0, -3.1, -8]} rotation={[-Math.PI / 2, 0, 0]} />
      <Rocks />
    </group>
  );
}

useGLTF.preload('/assets/models/rocks-coast.glb');
useGLTF.preload('/assets/models/rocks-boulder.glb');
