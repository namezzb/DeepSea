import { useExperience } from '../state/store.js';

// 右缘极简深度仪：对齐设计稿 01/05 的静置态
export default function DepthGauge() {
  const depth = useExperience((s) => s.depth);
  const phase = useExperience((s) => s.phase);
  if (phase === 'loading') return null;

  return (
    <div className="depth-gauge" aria-label={`当前深度 ${depth} 米`}>
      <span className="depth-value">{depth}m</span>
      <div className="depth-track">
        <span className="depth-dot" style={{ top: `${Math.min(96, 4 + (depth / 500) * 92)}%` }} />
      </div>
    </div>
  );
}
