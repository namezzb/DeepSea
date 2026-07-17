import { useMemo, useRef } from 'react';
import { useFrame } from '@react-three/fiber';
import * as THREE from 'three';

export default function WaterSurface() {
  const material = useMemo(() => new THREE.ShaderMaterial({
    transparent: true,
    side: THREE.DoubleSide,
    depthWrite: false,
    blending: THREE.AdditiveBlending,
    uniforms: { uTime: { value: 0 } },
    vertexShader: /* glsl */`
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
    fragmentShader: /* glsl */`
      uniform float uTime;
      varying vec2 vUv;
      varying float vWave;
      void main() {
        float lines = pow(abs(sin((vUv.x + vUv.y) * 62.0 + uTime * 1.35 + vWave * 8.0)), 12.0);
        // 亮度向水面中央的太阳位置聚拢，边缘沉入深蓝
        float d = length(vUv - vec2(0.5, 0.52)) * 2.0;
        float center = exp(-d * d * 2.6);
        float glow = center * 0.32 + lines * (0.03 + center * 0.12);
        gl_FragColor = vec4(0.38, 0.86, 1.0, 0.03 + glow);
      }
    `,
  }), []);

  useFrame((state) => {
    material.uniforms.uTime.value = state.clock.elapsedTime;
  });

  return (
    <group>
      <mesh material={material} position={[0, 10.5, 0]} rotation={[-Math.PI / 2, 0, 0]}>
        <planeGeometry args={[45, 45, 96, 96]} />
      </mesh>
      {/* 水面太阳辉光 */}
      <mesh position={[0, 10.2, 0.9]} rotation={[Math.PI / 2, 0, 0]}>
        <circleGeometry args={[2.1, 48]} />
        <meshBasicMaterial color={0xbfeaff} transparent opacity={0.16} blending={THREE.AdditiveBlending} depthWrite={false} />
      </mesh>
      <mesh position={[0, 10.15, 0.9]} rotation={[Math.PI / 2, 0, 0]}>
        <circleGeometry args={[0.75, 48]} />
        <meshBasicMaterial color={0xeafaff} transparent opacity={0.38} blending={THREE.AdditiveBlending} depthWrite={false} />
      </mesh>
    </group>
  );
}
