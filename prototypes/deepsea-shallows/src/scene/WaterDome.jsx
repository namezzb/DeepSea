import { useMemo } from 'react';
import * as THREE from 'three';

export default function WaterDome() {
  const material = useMemo(() => new THREE.ShaderMaterial({
    side: THREE.BackSide,
    depthWrite: false,
    uniforms: {
      uTop: { value: new THREE.Color(0x0a4a7a) },
      uMiddle: { value: new THREE.Color(0x05294d) },
      uBottom: { value: new THREE.Color(0x01060f) },
      uGlow: { value: new THREE.Color(0x2bb8d7) },
    },
    vertexShader: /* glsl */`
      varying vec3 vWorld;
      void main() {
        vec4 world = modelMatrix * vec4(position, 1.0);
        vWorld = normalize(world.xyz - cameraPosition);
        gl_Position = projectionMatrix * viewMatrix * world;
      }
    `,
    fragmentShader: /* glsl */`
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
  }), []);

  return (
    <mesh material={material} renderOrder={-10}>
      <sphereGeometry args={[55, 48, 32]} />
    </mesh>
  );
}
