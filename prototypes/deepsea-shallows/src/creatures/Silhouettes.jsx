import { useMemo, useRef } from 'react';
import { useFrame } from '@react-three/fiber';
import * as THREE from 'three';
import { useGLTF } from '@react-three/drei';
import { makeRand } from '../lib/random.js';

// 序章仰视水面时的远处鱼群剪影
export default function Silhouettes({ count = 14 }) {
  const { scene } = useGLTF('/assets/models/barramundi-fish.glb');
  const groupRef = useRef();

  const geometry = useMemo(() => {
    let geo = null;
    scene.traverse((child) => {
      if (child.isMesh && !geo) geo = child.geometry;
    });
    return geo;
  }, [scene]);

  const material = useMemo(() => new THREE.MeshBasicMaterial({
    color: 0x03101f,
    transparent: true,
    opacity: 0.72,
    fog: false,
  }), []);

  const fish = useMemo(() => {
    const { rand } = makeRand(6608);
    return Array.from({ length: count }, () => ({
      start: [rand(-22, 22), rand(6.5, 9.5), rand(-16, 2)],
      speed: rand(0.14, 0.4),
      scale: rand(0.35, 0.8),
      flip: rand(0, 1) > 0.5,
      wobble: rand(0, Math.PI * 2),
    }));
  }, [count]);

  useFrame((state) => {
    const group = groupRef.current;
    if (!group) return;
    const time = state.clock.elapsedTime;
    group.children.forEach((child, i) => {
      const f = fish[i];
      const span = 52;
      const travel = (time * f.speed * 2.2 + i * 7.3) % span;
      child.position.x = f.flip ? f.start[0] + travel - span / 2 : f.start[0] - travel + span / 2;
      child.position.y = f.start[1] + Math.sin(time * 0.5 + f.wobble) * 0.3;
      child.position.z = f.start[2];
      child.rotation.y = f.flip ? Math.PI / 2 : -Math.PI / 2;
    });
  });

  return (
    <group ref={groupRef}>
      {fish.map((f, i) => (
        <mesh key={i} geometry={geometry} material={material} scale={f.scale} />
      ))}
    </group>
  );
}
