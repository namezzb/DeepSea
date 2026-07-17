import { useEffect } from 'react';
import { useExperience } from '../state/store.js';
import { setAmbience } from '../audio/ambience.js';

export default function SoundToggle() {
  const soundOn = useExperience((s) => s.soundOn);
  const toggleSound = useExperience((s) => s.toggleSound);
  const phase = useExperience((s) => s.phase);

  useEffect(() => {
    setAmbience(soundOn).catch(() => {});
  }, [soundOn]);

  if (phase === 'loading') return null;

  return (
    <button className={`sound-toggle ${soundOn ? 'active' : ''}`} onClick={toggleSound}>
      {soundOn ? '声景开启' : '声景'}
    </button>
  );
}
