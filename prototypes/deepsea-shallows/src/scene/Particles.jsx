import { useMemo, useRef } from 'react';
import { useFrame } from '@react-three/fiber';
import * as THREE from 'three';
import { makeRand } from '../lib/random.js';
import { useExperience } from '../state/store.js';

export default function Particles({ count = 2600 }) {
  const materialRef = useRef();
  const select = useExperience((s) => s.select);

  const geometry = useMemo(() => {
    const { rand } = makeRand(7741);
    const geo = new THREE.BufferGeometry();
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
    geo.setAttribute('position', new THREE.BufferAttribute(positions, 3));
    geo.setAttribute('aSize', new THREE.BufferAttribute(sizes, 1));
    geo.setAttribute('aPhase', new THREE.BufferAttribute(phases, 1));
    return geo;
  }, [count]);

  const material = useMemo(() => new THREE.ShaderMaterial({
    transparent: true,
    depthWrite: false,
    blending: THREE.AdditiveBlending,
    uniforms: { uTime: { value: 0 }, uPixelRatio: { value: 1 } },
    vertexShader: /* glsl */`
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
    fragmentShader: /* glsl */`
      varying float vAlpha;
      void main() {
        vec2 p = gl_PointCoord - .5;
        float d = length(p);
        float a = smoothstep(.5, .05, d) * vAlpha;
        gl_FragColor = vec4(.48, .91, 1.0, a);
      }
    `,
  }), []);
  materialRef.current = material;

  useFrame((state) => {
    material.uniforms.uTime.value = state.clock.elapsedTime;
    material.uniforms.uPixelRatio.value = state.gl.getPixelRatio();
  });

  return (
    <group>
      <points geometry={geometry} material={material} />
      {/* 浮游微光点选代理：一条沿粒子流的隐形柱，避开主角航线 */}
      <mesh
        position={[-4.2, 3.2, -9.5]}
        rotation={[0.3, 0, -0.35]}
        onClick={(e) => {
          e.stopPropagation();
          select('plankton', [e.point.x, e.point.y, e.point.z]);
        }}
        visible={false}
      >
        <cylinderGeometry args={[1.1, 1.1, 7, 8]} />
        <meshBasicMaterial />
      </mesh>
    </group>
  );
}
