import { useExperience } from '../state/store.js';
import { OBSERVATIONS } from '../content/observations.js';

// 底部纤薄观察卡 + 科学资料展开 + 问一问占位，对齐设计稿 02/03
export default function ObservationCard() {
  const selection = useExperience((s) => s.selection);
  const cardOpen = useExperience((s) => s.cardOpen);
  const scienceOpen = useExperience((s) => s.scienceOpen);
  const qaToast = useExperience((s) => s.qaToast);
  const closeCard = useExperience((s) => s.closeCard);
  const toggleScience = useExperience((s) => s.toggleScience);
  const showQa = useExperience((s) => s.showQa);

  const data = selection ? OBSERVATIONS[selection] : null;

  return (
    <>
      <div className={`observation-card ${cardOpen && data ? 'visible' : ''}`}>
        {data && (
          <>
            <span className="card-dash" />
            <button className="card-close" onClick={closeCard} aria-label="关闭">×</button>
            <h2 className="card-title">{data.title}</h2>
            <p className="card-tagline">{data.tagline}</p>
            {scienceOpen && (
              <dl className="card-science">
                {data.science.map((row) => (
                  <div key={row.label} className="science-row">
                    <dt>{row.label}</dt>
                    <dd>{row.value}</dd>
                  </div>
                ))}
              </dl>
            )}
            <div className="card-actions">
              <button className="card-action" onClick={toggleScience}>{data.primaryAction}</button>
              <span className="action-divider" />
              <button className="card-action" onClick={showQa}>问一问</button>
            </div>
          </>
        )}
      </div>
      <div className={`qa-toast ${qaToast ? 'visible' : ''}`}>问答能力将在后续版本到来</div>
    </>
  );
}
