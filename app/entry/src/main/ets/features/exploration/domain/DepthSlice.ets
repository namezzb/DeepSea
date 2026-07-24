import { MainEcologyBand, mainEcologyBandFor, MainEcologyBandId } from './DepthNavigation';

/** F-021 只描述典型深度关系，不把虚构观察域包装成实时海况或传感器读数。 */
export const DEPTH_SLICE_VERSION: number = 1;
export const DEPTH_SLICE_MIN_DEPTH_METERS: number = 0;
export const DEPTH_SLICE_MAX_DEPTH_METERS: number = 6000;

export interface DepthSliceState {
  originBandId: MainEcologyBandId;
  originDepthMeters: number;
  focusDepthMeters: number;
  open: boolean;
}

export interface DepthSliceDescriptor {
  bandId: MainEcologyBandId;
  lightRelation: string;
  pressureRelation: string;
  lifeRelation: string;
}

const DEPTH_SLICE_DESCRIPTORS: DepthSliceDescriptor[] = [
  {
    bandId: 'light-shallows',
    lightRelation: '日光仍能穿透水体，颜色与珊瑚层次清晰。',
    pressureRelation: '压力随深度缓慢上升，仍保有明亮水层的开阔感。',
    lifeRelation: '珊瑚、群游与边缘汇入的生命共同建立丰盛感。'
  },
  {
    bandId: 'twilight-drift',
    lightRelation: '余光正在消退，蓝色被更深的暗部接替。',
    pressureRelation: '典型压力继续增加，环境开始强调浮力与节能适应。',
    lifeRelation: '半透明生命与缓慢生命流穿过逐渐安静的水体。'
  },
  {
    bandId: 'midnight-flow',
    lightRelation: '自然日光已不可见，微光成为辨认空间的线索。',
    pressureRelation: '高压环境主导形态与代谢节奏，非实时仪表读数。',
    lifeRelation: '分层生物发光与偶尔掠过的轮廓形成主动发现。'
  },
  {
    bandId: 'abyssal-stillness',
    lightRelation: '日光无法抵达，辽阔地形与稀疏亮点承载尺度感。',
    pressureRelation: '极高的典型压力与低温共同塑造缓慢、节制的环境。',
    lifeRelation: '少量独特生命、慢粒子和地形而非密集群体成为主体。'
  }
];

export function createDepthSliceState(initialBandId: MainEcologyBandId): DepthSliceState {
  const band: MainEcologyBand = mainEcologyBandFor(initialBandId);
  return {
    originBandId: initialBandId,
    originDepthMeters: band.anchorDepthMeters,
    focusDepthMeters: band.anchorDepthMeters,
    open: false
  };
}

/** 每次打开都以真实当前带为原点；F-021 不负责跨带重访。 */
export function openDepthSlice(
  state: DepthSliceState,
  currentBandId: MainEcologyBandId
): DepthSliceState {
  validateDepthSliceState(state);
  if (state.open) throw new Error('深度切片已经展开。');
  const band: MainEcologyBand = mainEcologyBandFor(currentBandId);
  return {
    originBandId: currentBandId,
    originDepthMeters: band.anchorDepthMeters,
    focusDepthMeters: band.anchorDepthMeters,
    open: true
  };
}

/** 浏览只改变剖面焦点，绝不改变正在观看的生态观察域。 */
export function browseDepthSlice(
  state: DepthSliceState,
  currentBandId: MainEcologyBandId,
  requestedDepthMeters: number
): DepthSliceState {
  validateDepthSliceState(state);
  if (!state.open || state.originBandId !== currentBandId || !Number.isFinite(requestedDepthMeters)) {
    throw new Error('深度切片只能在打开它的原观察域内浏览。');
  }
  return {
    originBandId: state.originBandId,
    originDepthMeters: state.originDepthMeters,
    focusDepthMeters: normalizeDepthMeters(requestedDepthMeters),
    open: true
  };
}

/** 收起后焦点回到原深度，实际观察姿态由渲染端口作不可变回执验证。 */
export function dismissDepthSlice(state: DepthSliceState): DepthSliceState {
  validateDepthSliceState(state);
  if (!state.open) throw new Error('深度切片当前未展开。');
  return {
    originBandId: state.originBandId,
    originDepthMeters: state.originDepthMeters,
    focusDepthMeters: state.originDepthMeters,
    open: false
  };
}

export function depthSliceBandAtDepth(depthMeters: number): MainEcologyBand {
  const normalized: number = normalizeDepthMeters(depthMeters);
  if (normalized <= 200) return mainEcologyBandFor('light-shallows');
  if (normalized <= 1000) return mainEcologyBandFor('twilight-drift');
  if (normalized <= 4000) return mainEcologyBandFor('midnight-flow');
  return mainEcologyBandFor('abyssal-stillness');
}

export function depthSliceDescriptorForDepth(depthMeters: number): DepthSliceDescriptor {
  const bandId: MainEcologyBandId = depthSliceBandAtDepth(depthMeters).id;
  for (let index = 0; index < DEPTH_SLICE_DESCRIPTORS.length; index += 1) {
    const descriptor: DepthSliceDescriptor = DEPTH_SLICE_DESCRIPTORS[index];
    if (descriptor.bandId === bandId) return descriptor;
  }
  throw new Error('深度切片缺少当前生态带的典型关系描述。');
}

export function validateDepthSliceState(state: DepthSliceState): void {
  const originBand: MainEcologyBand = mainEcologyBandFor(state.originBandId);
  if (!Number.isInteger(state.originDepthMeters) || state.originDepthMeters !== originBand.anchorDepthMeters ||
      !Number.isInteger(state.focusDepthMeters) || state.focusDepthMeters < DEPTH_SLICE_MIN_DEPTH_METERS ||
      state.focusDepthMeters > DEPTH_SLICE_MAX_DEPTH_METERS || typeof state.open !== 'boolean') {
    throw new Error('深度切片状态无效。');
  }
}

function normalizeDepthMeters(requestedDepthMeters: number): number {
  const clamped: number = Math.max(DEPTH_SLICE_MIN_DEPTH_METERS, Math.min(DEPTH_SLICE_MAX_DEPTH_METERS, requestedDepthMeters));
  return Math.round(clamped / 10) * 10;
}
