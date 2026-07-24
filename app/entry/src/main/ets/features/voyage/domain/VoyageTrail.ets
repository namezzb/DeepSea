/**
 * F-060/F-061 的领域语言：沿深度留下的少量个人记忆，不是图鉴、进度或任务。
 *
 * 领域层只知道稳定 ID、深度和记忆锚点；它不依赖 ArkUI、ArkData、ArkWeb
 * 或 Three.js。持久化与深度仪呈现分别通过 application port 接入。
 */
export const VOYAGE_TRAIL_VERSION: number = 1;

export type VoyageTrailNodeKind = 'ecology-turn' | 'key-encounter' | 'kept-moment';
export type VoyageEmotionAnchor =
  'quiet-arrival' |
  'dimming-light' |
  'bioluminescent-drift' |
  'abyssal-stillness' |
  'nearby-life';

export interface VoyageTrailNode {
  version: number;
  id: string;
  kind: VoyageTrailNodeKind;
  sequence: number;
  depthMeters: number;
  environmentId: string;
  environmentLabel: string;
  heroObjectId: string;
  heroLabel: string;
  emotionAnchor: VoyageEmotionAnchor;
  memoryAnchor: string;
  sourceVisitId: string;
  sourceEventId: string;
  createdAtEpochMs: number;
}

export interface AutomaticVoyageTrailInput {
  kind: 'ecology-turn' | 'key-encounter';
  depthMeters: number;
  environmentId: string;
  environmentLabel: string;
  heroObjectId: string;
  heroLabel: string;
  emotionAnchor: VoyageEmotionAnchor;
  memoryAnchor: string;
  sourceVisitId: string;
  sourceEventId: string;
  createdAtEpochMs: number;
}

export interface KeptMomentVoyageTrailInput {
  kind: 'kept-moment';
  depthMeters: number;
  environmentId: string;
  environmentLabel: string;
  heroObjectId: string;
  heroLabel: string;
  emotionAnchor: VoyageEmotionAnchor;
  memoryAnchor: string;
  sourceVisitId: string;
  sourceEventId: string;
  createdAtEpochMs: number;
}

export interface VoyageTrailState {
  version: number;
  nextSequence: number;
  nodes: VoyageTrailNode[];
}

export interface VoyageTrailMutation {
  state: VoyageTrailState;
  addedNode: VoyageTrailNode | null;
}

const NODE_KINDS: VoyageTrailNodeKind[] = ['ecology-turn', 'key-encounter', 'kept-moment'];
const AUTOMATIC_NODE_KINDS: VoyageTrailNodeKind[] = ['ecology-turn', 'key-encounter'];
const EMOTION_ANCHORS: VoyageEmotionAnchor[] = [
  'quiet-arrival',
  'dimming-light',
  'bioluminescent-drift',
  'abyssal-stillness',
  'nearby-life'
];
const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;
const MAX_TRAIL_NODES: number = 32;

function hasStableId(value: string): boolean {
  return typeof value === 'string' && STABLE_ID.test(value);
}

function hasValue<T>(values: T[], value: T): boolean {
  return values.indexOf(value) >= 0;
}

function validateNode(node: VoyageTrailNode): void {
  if (node.version !== VOYAGE_TRAIL_VERSION || !hasStableId(node.id) || !hasValue(NODE_KINDS, node.kind) ||
      !Number.isInteger(node.sequence) || node.sequence < 1 || !Number.isInteger(node.depthMeters) ||
      node.depthMeters < 0 || node.depthMeters > 6000 || !hasStableId(node.environmentId) ||
      typeof node.environmentLabel !== 'string' || node.environmentLabel.trim().length === 0 ||
      !hasStableId(node.heroObjectId) || typeof node.heroLabel !== 'string' || node.heroLabel.trim().length === 0 ||
      !hasValue(EMOTION_ANCHORS, node.emotionAnchor) || typeof node.memoryAnchor !== 'string' ||
      node.memoryAnchor.trim().length === 0 || !hasStableId(node.sourceVisitId) ||
      !hasStableId(node.sourceEventId) || !Number.isFinite(node.createdAtEpochMs) || node.createdAtEpochMs < 0) {
    throw new Error('深境航迹节点缺少有效的深度、环境、主角或记忆锚点。');
  }
}

function validateInput(input: AutomaticVoyageTrailInput): void {
  if (!hasValue(AUTOMATIC_NODE_KINDS, input.kind) || !Number.isInteger(input.depthMeters) || input.depthMeters < 0 ||
      input.depthMeters > 6000 || !hasStableId(input.environmentId) ||
      typeof input.environmentLabel !== 'string' || input.environmentLabel.trim().length === 0 ||
      !hasStableId(input.heroObjectId) || typeof input.heroLabel !== 'string' || input.heroLabel.trim().length === 0 ||
      !hasValue(EMOTION_ANCHORS, input.emotionAnchor) || typeof input.memoryAnchor !== 'string' ||
      input.memoryAnchor.trim().length === 0 || !hasStableId(input.sourceVisitId) ||
      !hasStableId(input.sourceEventId) || !Number.isFinite(input.createdAtEpochMs) || input.createdAtEpochMs < 0) {
    throw new Error('自动航迹输入缺少有效的深度、环境、主角或记忆锚点。');
  }
}

function validateKeptMomentInput(input: KeptMomentVoyageTrailInput): void {
  if (input.kind !== 'kept-moment' || !Number.isInteger(input.depthMeters) || input.depthMeters < 0 ||
      input.depthMeters > 6000 || !hasStableId(input.environmentId) ||
      typeof input.environmentLabel !== 'string' || input.environmentLabel.trim().length === 0 ||
      !hasStableId(input.heroObjectId) || typeof input.heroLabel !== 'string' || input.heroLabel.trim().length === 0 ||
      !hasValue(EMOTION_ANCHORS, input.emotionAnchor) || typeof input.memoryAnchor !== 'string' ||
      input.memoryAnchor.trim().length === 0 || !hasStableId(input.sourceVisitId) ||
      !hasStableId(input.sourceEventId) || !Number.isFinite(input.createdAtEpochMs) || input.createdAtEpochMs < 0) {
    throw new Error('留住此刻输入缺少有效的深度、环境、主角或记忆锚点。');
  }
}

export function createVoyageTrailState(): VoyageTrailState {
  return {
    version: VOYAGE_TRAIL_VERSION,
    nextSequence: 1,
    nodes: []
  };
}

export function validateVoyageTrailState(state: VoyageTrailState): void {
  if (state.version !== VOYAGE_TRAIL_VERSION || !Number.isInteger(state.nextSequence) || state.nextSequence < 1 ||
      !Array.isArray(state.nodes) || state.nodes.length > MAX_TRAIL_NODES) {
    throw new Error('深境航迹状态版本、序号或节点数量无效。');
  }
  const nodeIds: string[] = [];
  let previousSequence: number = 0;
  state.nodes.forEach((node: VoyageTrailNode): void => {
    validateNode(node);
    if (nodeIds.indexOf(node.id) >= 0 || node.sequence <= previousSequence) {
      throw new Error('深境航迹节点必须按唯一序号排列。');
    }
    nodeIds.push(node.id);
    previousSequence = node.sequence;
  });
  if (state.nodes.length > 0 && state.nextSequence <= previousSequence) {
    throw new Error('深境航迹下一个序号必须位于已有节点之后。');
  }
}

/**
 * 自动节点按“每个生态域每种自动来源至多一次”收敛，避免重访变成刷记录。
 * 普通相遇的主动保存由 F-061 单独进入留住此刻入口，不在这里偷偷扩大范围。
 */
export function recordAutomaticVoyageTrailNode(
  state: VoyageTrailState,
  input: AutomaticVoyageTrailInput
): VoyageTrailMutation {
  validateVoyageTrailState(state);
  validateInput(input);
  const existing: VoyageTrailNode | undefined = state.nodes.find((node: VoyageTrailNode): boolean =>
    node.sourceEventId === input.sourceEventId ||
    (node.kind === input.kind && node.environmentId === input.environmentId)
  );
  if (existing !== undefined) {
    return {
      state: {
        version: state.version,
        nextSequence: state.nextSequence,
        nodes: [...state.nodes]
      },
      addedNode: null
    };
  }
  const node: VoyageTrailNode = {
    version: VOYAGE_TRAIL_VERSION,
    id: `voyage.${input.kind}.${input.environmentId}.${input.sourceEventId}`,
    kind: input.kind,
    sequence: state.nextSequence,
    depthMeters: input.depthMeters,
    environmentId: input.environmentId,
    environmentLabel: input.environmentLabel,
    heroObjectId: input.heroObjectId,
    heroLabel: input.heroLabel,
    emotionAnchor: input.emotionAnchor,
    memoryAnchor: input.memoryAnchor,
    sourceVisitId: input.sourceVisitId,
    sourceEventId: input.sourceEventId,
    createdAtEpochMs: input.createdAtEpochMs
  };
  validateNode(node);
  const nextState: VoyageTrailState = {
    version: VOYAGE_TRAIL_VERSION,
    nextSequence: state.nextSequence + 1,
    nodes: [...state.nodes, node]
  };
  validateVoyageTrailState(nextState);
  return { state: nextState, addedNode: node };
}

export function recordKeptMomentVoyageTrailNode(
  state: VoyageTrailState,
  input: KeptMomentVoyageTrailInput
): VoyageTrailMutation {
  validateVoyageTrailState(state);
  validateKeptMomentInput(input);
  const existing: VoyageTrailNode | undefined = state.nodes.find((node: VoyageTrailNode): boolean =>
    node.sourceEventId === input.sourceEventId
  );
  if (existing !== undefined) {
    return {
      state: {
        version: state.version,
        nextSequence: state.nextSequence,
        nodes: [...state.nodes]
      },
      addedNode: null
    };
  }
  const node: VoyageTrailNode = {
    version: VOYAGE_TRAIL_VERSION,
    id: `voyage.${input.kind}.${input.sourceEventId}`,
    kind: input.kind,
    sequence: state.nextSequence,
    depthMeters: input.depthMeters,
    environmentId: input.environmentId,
    environmentLabel: input.environmentLabel,
    heroObjectId: input.heroObjectId,
    heroLabel: input.heroLabel,
    emotionAnchor: input.emotionAnchor,
    memoryAnchor: input.memoryAnchor,
    sourceVisitId: input.sourceVisitId,
    sourceEventId: input.sourceEventId,
    createdAtEpochMs: input.createdAtEpochMs
  };
  validateNode(node);
  const nextState: VoyageTrailState = {
    version: VOYAGE_TRAIL_VERSION,
    nextSequence: state.nextSequence + 1,
    nodes: [...state.nodes, node]
  };
  validateVoyageTrailState(nextState);
  return { state: nextState, addedNode: node };
}
