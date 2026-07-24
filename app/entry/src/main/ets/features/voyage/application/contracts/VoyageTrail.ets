import {
  VoyageEmotionAnchor,
  VoyageTrailNode,
  VoyageTrailState,
  VOYAGE_TRAIL_VERSION,
  validateVoyageTrailState
} from '../../domain/VoyageTrail';

/** 深度仪只消费这份只读投影，不接触航迹持久化状态。 */
export interface VoyageTrailNodeSummary {
  id: string;
  kind: 'ecology-turn' | 'key-encounter' | 'kept-moment';
  depthMeters: number;
  environmentId: string;
  environmentLabel: string;
  heroObjectId: string;
  heroLabel: string;
  emotionAnchor: VoyageEmotionAnchor;
  memoryAnchor: string;
}

export interface VoyageTrailSnapshot {
  version: number;
  nodes: VoyageTrailNodeSummary[];
}

export interface VoyageTrailEnvironment {
  id: string;
  depthMeters: number;
  label: string;
  heroObjectId: string;
  heroLabel: string;
  emotionAnchor: VoyageEmotionAnchor;
  arrivalMemoryAnchor: string;
  encounterMemoryAnchor: string;
}

interface VoyageTrailTargetLabel {
  id: string;
  label: string;
}

export const VOYAGE_TRAIL_ENVIRONMENTS: VoyageTrailEnvironment[] = [
  {
    id: 'light-shallows',
    depthMeters: 86,
    label: '光之浅海',
    heroObjectId: 'light-shallows.hero.caribbean-reef-shark',
    heroLabel: '加勒比礁鲨',
    emotionAnchor: 'quiet-arrival',
    arrivalMemoryAnchor: '光从水面落下，浅海开始有了呼吸。',
    encounterMemoryAnchor: '一条礁鲨从光影与珊瑚之间经过。'
  },
  {
    id: 'twilight-drift',
    depthMeters: 620,
    label: '暮光漂流',
    heroObjectId: 'twilight-drift.hero.glass-squid',
    heroLabel: '玻璃乌贼',
    emotionAnchor: 'dimming-light',
    arrivalMemoryAnchor: '余光退远，透明生命开始在水中显形。',
    encounterMemoryAnchor: '透明生命在暮光里短暂靠近。'
  },
  {
    id: 'midnight-flow',
    depthMeters: 1680,
    label: '午夜流域',
    heroObjectId: 'midnight-flow.hero.deepwater-cephalopod',
    heroLabel: '深水头足类剪影',
    emotionAnchor: 'bioluminescent-drift',
    arrivalMemoryAnchor: '近黑水体中，微光沿深度缓慢流动。',
    encounterMemoryAnchor: '一枚深水剪影在分层微光中经过。'
  },
  {
    id: 'abyssal-stillness',
    depthMeters: 4820,
    label: '深渊静域',
    heroObjectId: 'abyssal-stillness.hero.abyssal-shark-silhouette',
    heroLabel: '深渊鲨形剪影',
    emotionAnchor: 'abyssal-stillness',
    arrivalMemoryAnchor: '地形变得辽阔，生命只留下极慢的轮廓。',
    encounterMemoryAnchor: '遥远的生命轮廓穿过深渊静域。'
  }
];

const TARGET_LABELS: VoyageTrailTargetLabel[] = [
  { id: 'light-shallows.hero.caribbean-reef-shark', label: '加勒比礁鲨' },
  { id: 'light-shallows.school.european-anchovy', label: '欧洲鳀鱼群' },
  { id: 'light-shallows.group.damselfish', label: '雀鲷群' },
  { id: 'light-shallows.caustics', label: '浅海光纹' },
  { id: 'light-shallows.surface-current', label: '表层流' },
  { id: 'twilight-drift.hero.glass-squid', label: '玻璃乌贼' },
  { id: 'twilight-drift.stream.salp-chain', label: '盐水管链' },
  { id: 'twilight-drift.group.hyperiid-drift', label: '端足类漂流' },
  { id: 'twilight-drift.diminishing-light', label: '渐暗的余光' },
  { id: 'twilight-drift.marine-snow', label: '海洋雪' },
  { id: 'midnight-flow.hero.deepwater-cephalopod', label: '深水头足类剪影' },
  { id: 'midnight-flow.group.luminous-drift', label: '发光漂流层' },
  { id: 'midnight-flow.biological-light', label: '生物微光' },
  { id: 'midnight-flow.near-black-water', label: '近黑水体' },
  { id: 'abyssal-stillness.hero.abyssal-shark-silhouette', label: '深渊鲨形剪影' },
  { id: 'abyssal-stillness.group.distant-abyssal-life', label: '遥远生命' },
  { id: 'abyssal-stillness.pressure-ridge', label: '压力脊' },
  { id: 'abyssal-stillness.marine-snow', label: '深渊海洋雪' }
];

export function voyageTrailEnvironmentFor(id: string): VoyageTrailEnvironment {
  const environment: VoyageTrailEnvironment | undefined = VOYAGE_TRAIL_ENVIRONMENTS.find(
    (candidate: VoyageTrailEnvironment): boolean => candidate.id === id
  );
  if (environment === undefined) throw new Error('航迹引用了未知生态环境。');
  return environment;
}

export function voyageTrailTargetLabelFor(id: string): string {
  const target: VoyageTrailTargetLabel | undefined = TARGET_LABELS.find(
    (candidate: VoyageTrailTargetLabel): boolean => candidate.id === id
  );
  return target === undefined ? id : target.label;
}

export function createVoyageTrailSnapshot(state: VoyageTrailState): VoyageTrailSnapshot {
  validateVoyageTrailState(state);
  return {
    version: VOYAGE_TRAIL_VERSION,
    nodes: state.nodes.map((node: VoyageTrailNode): VoyageTrailNodeSummary => ({
      id: node.id,
      kind: node.kind,
      depthMeters: node.depthMeters,
      environmentId: node.environmentId,
      environmentLabel: node.environmentLabel,
      heroObjectId: node.heroObjectId,
      heroLabel: node.heroLabel,
      emotionAnchor: node.emotionAnchor,
      memoryAnchor: node.memoryAnchor
    }))
  };
}

export function validateVoyageTrailSnapshot(snapshot: VoyageTrailSnapshot): void {
  if (snapshot.version !== VOYAGE_TRAIL_VERSION || !Array.isArray(snapshot.nodes) || snapshot.nodes.length > 32) {
    throw new Error('深境航迹呈现快照版本或节点数量无效。');
  }
  const ids: string[] = [];
  snapshot.nodes.forEach((node: VoyageTrailNodeSummary): void => {
    if (typeof node.id !== 'string' || node.id.length === 0 || ids.indexOf(node.id) >= 0 ||
        (node.kind !== 'ecology-turn' && node.kind !== 'key-encounter' && node.kind !== 'kept-moment') ||
        !Number.isInteger(node.depthMeters) || node.depthMeters < 0 || node.depthMeters > 6000 ||
        typeof node.environmentId !== 'string' || node.environmentId.length === 0 ||
        typeof node.environmentLabel !== 'string' || node.environmentLabel.trim().length === 0 ||
        typeof node.heroObjectId !== 'string' || node.heroObjectId.length === 0 ||
        typeof node.heroLabel !== 'string' || node.heroLabel.trim().length === 0 ||
        typeof node.memoryAnchor !== 'string' || node.memoryAnchor.trim().length === 0) {
      throw new Error('深境航迹呈现快照含有不完整记忆节点。');
    }
    ids.push(node.id);
  });
}
