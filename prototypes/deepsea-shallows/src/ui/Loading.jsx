import { useEffect } from 'react';
import { useProgress } from '@react-three/drei';
import { useExperience } from '../state/store.js';

export default function Loading() {
  const { progress, active } = useProgress();
  const phase = useExperience((s) => s.phase);
  const setPhase = useExperience((s) => s.setPhase);

  useEffect(() => {
    if (!active && progress >= 100 && phase === 'loading') {
      const t = window.setTimeout(() => setPhase('prelude'), 500);
      return () => window.clearTimeout(t);
    }
  }, [active, progress, phase, setPhase]);

  if (phase !== 'loading') return null;

  return (
    <div className="loading">
      <p className="loading-title">深境</p>
      <p className="loading-progress">{Math.round(progress)}%</p>
    </div>
  );
}
