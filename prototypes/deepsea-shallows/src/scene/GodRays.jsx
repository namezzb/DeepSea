import { useMemo } from 'react';
import * as THREE from 'three';
import { makeRand } from '../lib/random.js';

export default function GodRays({ count = 11 }) {
  const rays = useMemo(() => {
    const { rand } = makeRand(3301);
    return Array.from({ length: count }, () => ({
      radius: rand(0.5, 1.35),
      height: rand(14, 22),
      position: [rand(-10, 9), rand(2.4, 5), rand(-14, -2)],
      rotation: [rand(-0.08, 0.08), 0, rand(-0.16, 0.12)],
      opacity: rand(0.012, 0.035),
    }));
  }, [count]);

  return (
    <group>
      {rays.map((ray, i) => (
        <mesh key={i} position={ray.position} rotation={ray.rotation}>
          <coneGeometry args={[ray.radius, ray.height, 24, 1, true]} />
          <meshBasicMaterial
            color={0x66dfff}
            transparent
            opacity={ray.opacity}
            blending={THREE.AdditiveBlending}
            depthWrite={false}
            side={THREE.DoubleSide}
          />
        </mesh>
      ))}
    </group>
  );
}
