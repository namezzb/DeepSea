import { useLayoutEffect, useMemo, useRef } from 'react';
import { useFrame } from '@react-three/fiber';
import * as THREE from 'three';
import { useGLTF } from '@react-three/drei';
import { makeRand } from '../lib/random.js';
import { useExperience } from '../state/store.js';

const COUNT = 88;
const FORWARD = new THREE.Vector3(1, 0, 0);

export default function School() {
  const { scene } = useGLTF('/assets/models/barramundi-fish.glb');
  const meshRef = useRef();
  const pulseRef = useRef(0);
  const select = useExperience((s) => s.select);

  const { geometry, material } = useMemo(() => {
    let geo = null;
    let mat = null;
    scene.traverse((child) => {
      if (child.isMesh && !geo) {
        geo = child.geometry.clone();
        mat = child.material.clone();
      }
    });
    geo.computeBoundingBox();
    const box = geo.boundingBox;
    const size = new THREE.Vector3();
    box.getSize(size);
    const center = new THREE.Vector3();
    box.getCenter(center);
    geo.translate(-center.x, -center.y, -center.z);
    // 归一化到体长 1，再按实例缩放
    const longest = Math.max(size.x, size.y, size.z);
    const norm = 1 / longest;
    geo.scale(norm, norm, norm);
    // 鱼体长轴对齐到 +X
    if (size.z >= size.x && size.z >= size.y) geo.rotateY(Math.PI / 2);
    else if (size.y >= size.x && size.y >= size.z) geo.rotateZ(Math.PI / 2);
    mat.roughness = 0.38;
    mat.metalness = 0.15;
    mat.emissive = new THREE.Color(0x2a5a72);
    mat.emissiveIntensity = 0.55;
    return { geometry: geo, material: mat };
  }, [scene]);

  const fish = useMemo(() => {
    const { rand } = makeRand(9203);
    return Array.from({ length: COUNT }, () => ({
      angle: rand(0, Math.PI * 2),
      radiusX: rand(3.1, 7.8),
      radiusY: rand(0.7, 2.8),
      speed: rand(0.085, 0.15),
      phase: rand(0, Math.PI * 2),
      z: rand(-10.5, -3.3),
      scale: rand(0.34, 0.62),
      lane: rand(-1.2, 1.2),
    }));
  }, []);

  useLayoutEffect(() => {
    const mesh = meshRef.current;
    if (!mesh) return;
    const { rand } = makeRand(1123);
    const palette = [0xbfeaf0, 0x95d7e1, 0xe5f7f4, 0x78c6d7, 0xd9eef2].map((c) => new THREE.Color(c));
    for (let i = 0; i < COUNT; i += 1) {
      mesh.setColorAt(i, palette[Math.floor(rand(0, palette.length))]);
    }
    mesh.instanceColor.needsUpdate = true;
  }, []);

  const dummy = useMemo(() => new THREE.Object3D(), []);
  const tangent = useMemo(() => new THREE.Vector3(), []);
  const next = useMemo(() => new THREE.Vector3(), []);

  useFrame((state, delta) => {
    const mesh = meshRef.current;
    if (!mesh) return;
    const time = state.clock.elapsedTime;
    pulseRef.current = Math.max(0, pulseRef.current - delta * 0.42);
    const pulse = pulseRef.current;
    for (let i = 0; i < COUNT; i += 1) {
      const f = fish[i];
      const angle = f.angle + time * f.speed + Math.sin(time * 0.13 + f.phase) * 0.12;
      const p = pulse * (0.8 + Math.sin(f.phase * 2.4) * 0.2);
      const rx = f.radiusX + p * 2.4;
      const x = Math.cos(angle) * rx + Math.sin(f.phase) * 1.3;
      const y = 0.35 + Math.sin(angle * 1.7 + f.phase) * f.radiusY + f.lane * 0.25;
      const z = f.z + Math.sin(angle * 0.8 + f.phase) * 1.1;
      next.set(
        -Math.sin(angle) * rx,
        Math.cos(angle * 1.7 + f.phase) * f.radiusY * 1.7,
        Math.cos(angle * 0.8 + f.phase) * 0.88,
      );
      tangent.copy(next).normalize();
      dummy.position.set(x, y, z);
      dummy.quaternion.setFromUnitVectors(FORWARD, tangent);
      dummy.rotateX(Math.sin(time * 1.2 + f.phase) * 0.08);
      dummy.scale.setScalar(f.scale * (1 + p * 0.08));
      dummy.updateMatrix();
      mesh.setMatrixAt(i, dummy.matrix);
      if (i === 0) {
        // 供自动化验证读取的鱼群个体屏幕坐标
        const v = dummy.position.clone().project(state.camera);
        window.__schoolScreen = { x: (v.x * 0.5 + 0.5) * window.innerWidth, y: (-v.y * 0.5 + 0.5) * window.innerHeight };
      }
    }
    mesh.instanceMatrix.needsUpdate = true;
  });

  return (
    <instancedMesh
      ref={meshRef}
      args={[geometry, material, COUNT]}
      frustumCulled={false}
      onClick={(e) => {
        e.stopPropagation();
        pulseRef.current = 1;
        select('school', [e.point.x, e.point.y, e.point.z]);
      }}
    />
  );
}

useGLTF.preload('/assets/models/barramundi-fish.glb');
