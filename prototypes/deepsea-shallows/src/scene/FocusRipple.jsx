import { useMemo, useRef } from 'react';
import { useFrame } from '@react-three/fiber';
import * as THREE from 'three';
import { useExperience } from '../state/store.js';

// 聚焦反馈：同心圆涟漪，对齐设计稿 02 左上图
export default function FocusRipple() {
  const selection = useExperience((s) => s.selection);
  const focusPoint = useExperience((s) => s.focusPoint);
  const meshRef = useRef();
  const startRef = useRef(0);

  const material = useMemo(() => new THREE.ShaderMaterial({
    transparent: true,
    depthWrite: false,
    side: THREE.DoubleSide,
    blending: THREE.AdditiveBlending,
    uniforms: { uTime: { value: 0 }, uStart: { value: 0 } },
    vertexShader: /* glsl */`
      varying vec2 vUv;
      void main() {
        vUv = uv;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
      }
    `,
    fragmentShader: /* glsl */`
      uniform float uTime;
      uniform float uStart;
      varying vec2 vUv;
      void main() {
        float age = uTime - uStart;
        float d = length(vUv - 0.5) * 2.0;
        float rings = 0.0;
        for (int i = 0; i < 3; i++) {
          float r = age * 0.9 - float(i) * 0.16;
          rings += smoothstep(0.05, 0.0, abs(d - r)) * max(0.0, 1.0 - age * 0.9);
        }
        float core = smoothstep(0.08, 0.0, d) * max(0.0, 1.0 - age * 1.4);
        float a = (rings + core) * 0.85;
        if (a < 0.004) discard;
        gl_FragColor = vec4(0.62, 0.93, 1.0, a);
      }
    `,
  }), []);

  useFrame((state) => {
    const mesh = meshRef.current;
    if (!mesh) return;
    if (selection && focusPoint) {
      if (mesh.visible === false) startRef.current = state.clock.elapsedTime;
      mesh.visible = true;
      mesh.position.set(focusPoint[0], focusPoint[1], focusPoint[2]);
      mesh.quaternion.copy(state.camera.quaternion);
      material.uniforms.uTime.value = state.clock.elapsedTime;
      material.uniforms.uStart.value = startRef.current;
      const age = state.clock.elapsedTime - startRef.current;
      mesh.visible = age < 1.4;
    } else {
      mesh.visible = false;
    }
  });

  return (
    <mesh ref={meshRef} material={material} visible={false} renderOrder={20}>
      <planeGeometry args={[2.6, 2.6]} />
    </mesh>
  );
}
