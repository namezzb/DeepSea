import { useEffect, useState } from 'react';
import { Canvas } from '@react-three/fiber';
import * as THREE from 'three';
import Experience from './scene/Experience.jsx';
import Loading from './ui/Loading.jsx';
import DepthGauge from './ui/DepthGauge.jsx';
import GestureHint from './ui/GestureHint.jsx';
import ObservationCard from './ui/ObservationCard.jsx';
import SoundToggle from './ui/SoundToggle.jsx';

function useWebGLSupport() {
  const [supported] = useState(() => {
    try {
      const canvas = document.createElement('canvas');
      return !!(canvas.getContext('webgl2') || canvas.getContext('webgl'));
    } catch {
      return false;
    }
  });
  return supported;
}

export default function App() {
  const supported = useWebGLSupport();

  if (!supported) {
    return (
      <div className="webgl-fallback">
        <p>这片海需要支持 WebGL 的浏览器。</p>
      </div>
    );
  }

  return (
    <div className="app">
      <Canvas
        shadows
        dpr={[1, 1.75]}
        camera={{ fov: 52, near: 0.1, far: 100, position: [0, 1.6, 5.2] }}
        gl={{
          antialias: true,
          powerPreference: 'high-performance',
          toneMapping: THREE.ACESFilmicToneMapping,
          toneMappingExposure: 1.12,
          outputColorSpace: THREE.SRGBColorSpace,
        }}
      >
        <Experience />
      </Canvas>
      <Loading />
      <DepthGauge />
      <GestureHint />
      <ObservationCard />
      <SoundToggle />
    </div>
  );
}
