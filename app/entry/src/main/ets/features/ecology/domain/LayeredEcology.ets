/**
 * F-030 的引擎无关生态编排规则。
 *
 * 这里仅描述“在一次观察中何时给哪一层有限变化”。它不认识 ArkUI、
 * ArkWeb、Three.js、相机姿态或点击控件，因此不能在业务层形成强制镜头。
 */
export const LAYERED_ECOLOGY_VERSION: number = 1;

export type EcologyLayerKind = 'distant-life' | 'controlled-school' | 'hero-life' | 'scene-direction';
export type EcologySignalType = 'entry' | 'dwell' | 'attention' | 'revisit';
export type EcologyDirectiveKind =
  'vary-routes' |
  'present-nearby-life' |
  'limited-attention-avoidance' |
  'shift-light';

export interface EcologyLayer {
  id: string;
  kind: EcologyLayerKind;
  targetObjectId: string;
}

export interface EcologyCue {
  id: string;
  signal: EcologySignalType;
  directive: EcologyDirectiveKind;
  targetObjectId: string;
  strength: number;
  variantSeed: number;
}

export interface LayeredEcologyProgram {
  version: number;
  id: string;
  sceneId: string;
  layers: EcologyLayer[];
  cues: EcologyCue[];
}

/** 一次真实进入观察域的持久身份；它不是航迹、账号或全局游戏状态。 */
export interface EcologyVisit {
  id: string;
  sceneId: string;
  ordinal: number;
}

/**
 * `attention` 表示 F-005 已确认用户主动点向一个稳定对象。
 * 它不等同 F-040 的“观察聚焦”镜头/扫描；后者可在完成后复用同一语义输入。
 */
export interface EcologySignal {
  version: number;
  sceneId: string;
  programId: string;
  visit: EcologyVisit;
  type: EcologySignalType;
  cueOrdinal: number;
  attentionObjectId: string;
}

/** 受限指令没有相机、自动点选、卡片、字幕、声音或中断字段。 */
export interface EcologyDirective {
  version: number;
  id: string;
  programId: string;
  sceneId: string;
  visitId: string;
  visitOrdinal: number;
  kind: EcologyDirectiveKind;
  targetObjectId: string;
  attentionObjectId: string;
  strength: number;
  variantSeed: number;
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;
const LAYER_KINDS: EcologyLayerKind[] = ['distant-life', 'controlled-school', 'hero-life', 'scene-direction'];
const SIGNAL_TYPES: EcologySignalType[] = ['entry', 'dwell', 'attention', 'revisit'];
const DIRECTIVE_KINDS: EcologyDirectiveKind[] = [
  'vary-routes',
  'present-nearby-life',
  'limited-attention-avoidance',
  'shift-light'
];

function hasStableId(value: string): boolean {
  return typeof value === 'string' && STABLE_ID.test(value);
}

function hasValue<T>(values: T[], value: T): boolean {
  return values.indexOf(value) >= 0;
}

function validateEcologyCue(cue: EcologyCue, objectIds: string[]): string | null {
  if (!hasStableId(cue.id) || !hasValue(SIGNAL_TYPES, cue.signal) || !hasValue(DIRECTIVE_KINDS, cue.directive)) {
    return `生态 cue ${cue.id} 缺少稳定 ID、信号或受支持指令。`;
  }
  if (!Number.isFinite(cue.strength) || cue.strength <= 0 || cue.strength > 1 || !Number.isInteger(cue.variantSeed)) {
    return `生态 cue ${cue.id} 的强度或变体种子无效。`;
  }
  if (cue.directive === 'shift-light') {
    if (cue.targetObjectId.length > 0) return `光影 cue ${cue.id} 不得伪装为对象镜头指令。`;
    return null;
  }
  if (!hasStableId(cue.targetObjectId) || objectIds.indexOf(cue.targetObjectId) < 0) {
    return `生态 cue ${cue.id} 引用了不存在的生态层对象。`;
  }
  return null;
}

/**
 * 要求四层同时存在，并把“场景调度”限制为生态/光影的有限变化。
 * 类型层没有 camera、rotate、auto-focus 等指令，因此业务层无法派发强制镜头。
 */
export function validateLayeredEcologyProgram(program: LayeredEcologyProgram): void {
  const errors: string[] = [];
  if (program.version !== LAYERED_ECOLOGY_VERSION || !hasStableId(program.id) || !hasStableId(program.sceneId)) {
    errors.push('分层生态程序缺少受支持版本、稳定程序 ID 或稳定场景 ID。');
  }
  const layerIds: string[] = program.layers.map((layer: EcologyLayer): string => layer.id);
  const layerKinds: EcologyLayerKind[] = program.layers.map((layer: EcologyLayer): EcologyLayerKind => layer.kind);
  if (layerIds.length !== 4 || new Set(layerIds).size !== layerIds.length) {
    errors.push('分层生态必须恰好声明四个不重复的生态层。');
  }
  LAYER_KINDS.forEach((kind: EcologyLayerKind): void => {
    if (layerKinds.filter((candidate: EcologyLayerKind): boolean => candidate === kind).length !== 1) {
      errors.push(`生态层 ${kind} 必须且只能出现一次。`);
    }
  });
  program.layers.forEach((layer: EcologyLayer): void => {
    if (!hasStableId(layer.id) || !hasValue(LAYER_KINDS, layer.kind) ||
        (layer.kind !== 'scene-direction' && !hasStableId(layer.targetObjectId)) ||
        (layer.kind === 'scene-direction' && layer.targetObjectId.length > 0)) {
      errors.push(`生态层 ${layer.id} 的类型或目标不合法。`);
    }
  });
  const objectIds: string[] = program.layers
    .filter((layer: EcologyLayer): boolean => layer.targetObjectId.length > 0)
    .map((layer: EcologyLayer): string => layer.targetObjectId);
  if (new Set(objectIds).size !== objectIds.length) errors.push('每个可调度生态层必须拥有唯一目标对象。');
  const cueIds: string[] = program.cues.map((cue: EcologyCue): string => cue.id);
  if (cueIds.length < SIGNAL_TYPES.length || new Set(cueIds).size !== cueIds.length) {
    errors.push('生态程序需要足够且不重复的 cue。');
  }
  SIGNAL_TYPES.forEach((signal: EcologySignalType): void => {
    if (!program.cues.some((cue: EcologyCue): boolean => cue.signal === signal)) {
      errors.push(`生态程序缺少 ${signal} 信号的调度。`);
    }
  });
  program.cues.forEach((cue: EcologyCue): void => {
    const error: string | null = validateEcologyCue(cue, objectIds);
    if (error !== null) errors.push(error);
  });
  if (errors.length > 0) throw new Error(`分层生态程序无效：${errors.join('；')}`);
}

export function validateEcologyVisit(visit: EcologyVisit, sceneId: string): void {
  if (!hasStableId(visit.id) || visit.sceneId !== sceneId || !Number.isInteger(visit.ordinal) || visit.ordinal < 1) {
    throw new Error('生态进入记录的稳定 ID、场景或序号无效。');
  }
}

export function validateEcologySignal(program: LayeredEcologyProgram, signal: EcologySignal): void {
  validateLayeredEcologyProgram(program);
  if (signal.version !== LAYERED_ECOLOGY_VERSION || signal.sceneId !== program.sceneId || signal.programId !== program.id ||
      !hasValue(SIGNAL_TYPES, signal.type) || !Number.isInteger(signal.cueOrdinal) || signal.cueOrdinal < 1) {
    throw new Error('生态调度信号的版本、程序、场景、类型或序号无效。');
  }
  validateEcologyVisit(signal.visit, program.sceneId);
  if (signal.type === 'revisit' && signal.visit.ordinal < 2) {
    throw new Error('首次进入不得伪装为生态重访。');
  }
  if (signal.type === 'attention' && !hasStableId(signal.attentionObjectId)) {
    throw new Error('注意力生态调度信号必须引用稳定对象 ID。');
  }
  if (signal.type !== 'attention' && signal.attentionObjectId.length > 0) {
    throw new Error('非注意力生态调度信号不得携带对象来伪造自动聚焦。');
  }
}

/** 将用户/场景信号映射为有限生态指令，不产生任何相机或点击命令。 */
export function directivesForEcologySignal(
  program: LayeredEcologyProgram,
  signal: EcologySignal
): EcologyDirective[] {
  validateEcologySignal(program, signal);
  return program.cues
    .filter((cue: EcologyCue): boolean => cue.signal === signal.type)
    .map((cue: EcologyCue): EcologyDirective => ({
      version: LAYERED_ECOLOGY_VERSION,
      id: `${cue.id}.visit-${signal.visit.ordinal}.cue-${signal.cueOrdinal}`,
      programId: program.id,
      sceneId: program.sceneId,
      visitId: signal.visit.id,
      visitOrdinal: signal.visit.ordinal,
      kind: cue.directive,
      targetObjectId: cue.targetObjectId,
      attentionObjectId: signal.attentionObjectId,
      strength: cue.strength,
      variantSeed: cue.variantSeed + signal.visit.ordinal * 7919 + signal.cueOrdinal * 101
    }));
}
