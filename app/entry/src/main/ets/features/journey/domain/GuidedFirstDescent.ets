/**
 * F-011 的首潜路线只描述用户已经主动进入后的四带顺序、深度连续性和建议节奏。
 * 它不认识渲染器、相机或任务 UI；到达时间可以早于或晚于建议窗口，绝不以等待
 * 或奖励机制阻断用户继续下潜。
 */
export const GUIDED_FIRST_DESCENT_VERSION: number = 1;
export const GUIDED_FIRST_DESCENT_MINIMUM_DURATION_MS: number = 8 * 60 * 1000;
export const GUIDED_FIRST_DESCENT_MAXIMUM_DURATION_MS: number = 10 * 60 * 1000;

export type GuidedDescentZoneId =
  'light-shallows' | 'twilight-drift' | 'midnight-flow' | 'abyssal-stillness';

export type GuidedFirstDescentPace = 'in-progress' | 'shorter-than-target' | 'within-target' | 'longer-than-target';

export interface GuidedDescentStage {
  id: string;
  zoneId: GuidedDescentZoneId;
  depthStartMeters: number;
  depthEndMeters: number;
  recommendedObservationWindowMs: number;
}

export interface GuidedFirstDescentProgram {
  version: number;
  id: string;
  minimumDurationMs: number;
  maximumDurationMs: number;
  stages: GuidedDescentStage[];
}

export interface GuidedDescentStageArrival {
  stageId: string;
  zoneId: GuidedDescentZoneId;
  ordinal: number;
  arrivedAtMs: number;
  elapsedMs: number;
}

export interface GuidedFirstDescentRun {
  programId: string;
  startedAtMs: number;
  arrivals: GuidedDescentStageArrival[];
}

/**
 * 这些计数是路线应用层可发出的指令，而不是全局渲染器遥测。固定为零意味着 F-011
 * 本身不会下达相机、任务或奖励命令；各生态带继续各自验证其真实渲染状态。
 */
export interface GuidedFirstDescentSummary {
  completedStageCount: number;
  elapsedMs: number;
  pace: GuidedFirstDescentPace;
  cameraDirectiveCount: number;
  taskDirectiveCount: number;
  rewardDirectiveCount: number;
}

function isStableId(value: string): boolean {
  return /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(value);
}

function validateStage(stage: GuidedDescentStage, ordinal: number, previousEndDepthMeters: number): void {
  if (!isStableId(stage.id)) throw new Error(`首潜阶段 ${ordinal + 1} 缺少稳定 ID。`);
  if (!Number.isInteger(stage.depthStartMeters) || !Number.isInteger(stage.depthEndMeters) ||
      stage.depthStartMeters < 0 || stage.depthEndMeters <= stage.depthStartMeters) {
    throw new Error(`首潜阶段 ${stage.id} 的深度范围无效。`);
  }
  if (ordinal > 0 && stage.depthStartMeters !== previousEndDepthMeters) {
    throw new Error(`首潜阶段 ${stage.id} 与前一生态带的深度不连续。`);
  }
  if (!Number.isInteger(stage.recommendedObservationWindowMs) || stage.recommendedObservationWindowMs <= 0) {
    throw new Error(`首潜阶段 ${stage.id} 的建议观察窗口无效。`);
  }
}

export function validateGuidedFirstDescentProgram(program: GuidedFirstDescentProgram): void {
  if (program.version !== GUIDED_FIRST_DESCENT_VERSION || !isStableId(program.id)) {
    throw new Error('首潜路线版本或稳定 ID 无效。');
  }
  if (!Number.isInteger(program.minimumDurationMs) || !Number.isInteger(program.maximumDurationMs) ||
      program.minimumDurationMs !== GUIDED_FIRST_DESCENT_MINIMUM_DURATION_MS ||
      program.maximumDurationMs !== GUIDED_FIRST_DESCENT_MAXIMUM_DURATION_MS ||
      program.minimumDurationMs >= program.maximumDurationMs) {
    throw new Error('首潜路线必须保持约 8–10 分钟的建议总时长。');
  }
  const expectedZones: GuidedDescentZoneId[] = [
    'light-shallows', 'twilight-drift', 'midnight-flow', 'abyssal-stillness'
  ];
  if (program.stages.length !== expectedZones.length) throw new Error('首潜路线必须恰好经过四个主生态带。');
  let previousEndDepthMeters: number = 0;
  let recommendedDurationMs: number = 0;
  for (let ordinal = 0; ordinal < program.stages.length; ordinal += 1) {
    const stage: GuidedDescentStage = program.stages[ordinal];
    if (stage.zoneId !== expectedZones[ordinal]) {
      throw new Error('首潜路线的生态带顺序必须是浅海、暮光、午夜、深渊。');
    }
    validateStage(stage, ordinal, previousEndDepthMeters);
    previousEndDepthMeters = stage.depthEndMeters;
    recommendedDurationMs += stage.recommendedObservationWindowMs;
  }
  if (program.stages[0].depthStartMeters !== 0 || previousEndDepthMeters !== 6000 ||
      recommendedDurationMs < program.minimumDurationMs || recommendedDurationMs > program.maximumDurationMs) {
    throw new Error('首潜路线必须从 0m 连续到 6000m，并把建议观察时长保持在 8–10 分钟。');
  }
}

export function startGuidedFirstDescent(program: GuidedFirstDescentProgram, startedAtMs: number): GuidedFirstDescentRun {
  validateGuidedFirstDescentProgram(program);
  if (!Number.isFinite(startedAtMs) || startedAtMs < 0) throw new Error('首潜开始时间无效。');
  return {
    programId: program.id,
    startedAtMs,
    arrivals: []
  };
}

export function recordGuidedDescentArrival(
  program: GuidedFirstDescentProgram,
  run: GuidedFirstDescentRun,
  zoneId: GuidedDescentZoneId,
  arrivedAtMs: number
): GuidedFirstDescentRun {
  validateGuidedFirstDescentProgram(program);
  if (run.programId !== program.id || !Number.isFinite(run.startedAtMs) || run.startedAtMs < 0) {
    throw new Error('首潜运行不属于当前路线。');
  }
  if (!Number.isFinite(arrivedAtMs) || arrivedAtMs < run.startedAtMs) {
    throw new Error('首潜阶段到达时间无效。');
  }
  const ordinal: number = run.arrivals.length;
  if (ordinal >= program.stages.length) throw new Error('首潜路线已经完成，不能重复写入阶段。');
  const expected: GuidedDescentStage = program.stages[ordinal];
  if (zoneId !== expected.zoneId) {
    throw new Error(`首潜必须先抵达 ${expected.zoneId}，不能跳过生态带。`);
  }
  const previousArrival: GuidedDescentStageArrival | undefined = ordinal > 0 ? run.arrivals[ordinal - 1] : undefined;
  if (previousArrival !== undefined && arrivedAtMs < previousArrival.arrivedAtMs) {
    throw new Error('首潜阶段到达时间不得倒退。');
  }
  const arrival: GuidedDescentStageArrival = {
    stageId: expected.id,
    zoneId,
    ordinal: ordinal + 1,
    arrivedAtMs,
    elapsedMs: Math.round(arrivedAtMs - run.startedAtMs)
  };
  return {
    programId: run.programId,
    startedAtMs: run.startedAtMs,
    arrivals: [...run.arrivals, arrival]
  };
}

export function summarizeGuidedFirstDescent(
  program: GuidedFirstDescentProgram,
  run: GuidedFirstDescentRun
): GuidedFirstDescentSummary {
  validateGuidedFirstDescentProgram(program);
  if (run.programId !== program.id) throw new Error('首潜运行不属于当前路线。');
  const completedStageCount: number = run.arrivals.length;
  const lastArrival: GuidedDescentStageArrival | undefined = completedStageCount > 0
    ? run.arrivals[completedStageCount - 1]
    : undefined;
  const elapsedMs: number = lastArrival === undefined ? 0 : lastArrival.elapsedMs;
  let pace: GuidedFirstDescentPace = 'in-progress';
  if (completedStageCount === program.stages.length) {
    pace = elapsedMs < program.minimumDurationMs
      ? 'shorter-than-target'
      : elapsedMs > program.maximumDurationMs
        ? 'longer-than-target'
        : 'within-target';
  }
  return {
    completedStageCount,
    elapsedMs,
    pace,
    cameraDirectiveCount: 0,
    taskDirectiveCount: 0,
    rewardDirectiveCount: 0
  };
}
