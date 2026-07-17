import { useExperience } from '../state/store.js';

export default function GestureHint() {
  const phase = useExperience((s) => s.phase);
  const hint = useExperience((s) => s.hint);

  if (phase === 'prelude') {
    return (
      <div className="gesture-hint">
        <p className="hint-title">深境</p>
        <p className="hint-action">向下探索<span className="hint-chevron">⌄</span></p>
      </div>
    );
  }
  if (phase === 'garden' && hint === 'explore') {
    return (
      <>
        <div className="zone-title">
          <p className="zone-name">光之浅海</p>
          <p className="zone-depth">86m</p>
        </div>
        <div className="gesture-hint subtle">
          <p className="hint-action small">轻拖环视 · 滚轮推移 · 点按观察</p>
        </div>
      </>
    );
  }
  return null;
}
