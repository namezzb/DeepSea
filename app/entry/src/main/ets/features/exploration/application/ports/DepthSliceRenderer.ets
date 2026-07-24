import {
  DEPTH_SLICE_MAX_DEPTH_METERS,
  DEPTH_SLICE_MIN_DEPTH_METERS,
  DepthSliceState
} from '../../domain/DepthSlice';
import { isMainEcologyBandId, MainEcologyBandId } from '../../domain/DepthNavigation';

export const DEPTH_SLICE_RENDERER_PROTOCOL_VERSION: number = 1;

export type DepthSliceRendererEventType =
  'depth-slice-open-requested' | 'depth-slice-browse-requested' | 'depth-slice-dismiss-requested';

export interface DepthSliceVisualReturnEvidence {
  originBandId: MainEcologyBandId;
  originViewRevision: number;
  currentViewRevision: number;
  originYawDegrees: number;
  currentYawDegrees: number;
  originDistance: number;
  currentDistance: number;
}

export interface DepthSliceRendererEvent {
  type: DepthSliceRendererEventType;
  requestId: string;
  currentBandId: MainEcologyBandId;
  focusDepthMeters: number | null;
  returnEvidence: DepthSliceVisualReturnEvidence | null;
}

/** 渲染端口只负责切片叠层与原观察姿态回执；深度范围和语义留在 domain。 */
export interface DepthSlicePresentation {
  synchronize(state: DepthSliceState): Promise<void>;
  open(state: DepthSliceState): Promise<void>;
  dismiss(state: DepthSliceState, evidence: DepthSliceVisualReturnEvidence): Promise<DepthSliceVisualReturnEvidence>;
}

interface DepthSliceRendererPayload {
  version: number;
  type: string;
  requestId: string;
  currentBandId: string;
  focusDepthMeters?: number;
  originBandId?: string;
  originViewRevision?: number;
  currentViewRevision?: number;
  originYawDegrees?: number;
  currentYawDegrees?: number;
  originDistance?: number;
  currentDistance?: number;
}

function hasStableId(value: string): boolean {
  return /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(value);
}

function isRevision(value: number | undefined): boolean {
  return typeof value === 'number' && Number.isInteger(value) && value >= 0;
}

function isFiniteMetric(value: number | undefined): boolean {
  return typeof value === 'number' && Number.isFinite(value);
}

function decodeReturnEvidence(payload: DepthSliceRendererPayload): DepthSliceVisualReturnEvidence | null {
  if (typeof payload.originBandId !== 'string' || !isMainEcologyBandId(payload.originBandId) ||
      !isRevision(payload.originViewRevision) || !isRevision(payload.currentViewRevision) ||
      !isFiniteMetric(payload.originYawDegrees) || !isFiniteMetric(payload.currentYawDegrees) ||
      !isFiniteMetric(payload.originDistance) || !isFiniteMetric(payload.currentDistance)) {
    return null;
  }
  return {
    originBandId: payload.originBandId as MainEcologyBandId,
    originViewRevision: payload.originViewRevision as number,
    currentViewRevision: payload.currentViewRevision as number,
    originYawDegrees: payload.originYawDegrees as number,
    currentYawDegrees: payload.currentYawDegrees as number,
    originDistance: payload.originDistance as number,
    currentDistance: payload.currentDistance as number
  };
}

export function decodeDepthSliceRendererEvent(payload: string): DepthSliceRendererEvent | null {
  try {
    let decoded: Object = JSON.parse(payload) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    const event: DepthSliceRendererPayload = decoded as DepthSliceRendererPayload;
    if (event.version !== DEPTH_SLICE_RENDERER_PROTOCOL_VERSION || !hasStableId(event.requestId) ||
        !isMainEcologyBandId(event.currentBandId)) {
      return null;
    }
    if (event.type === 'depth-slice-open-requested') {
      return {
        type: event.type,
        requestId: event.requestId,
        currentBandId: event.currentBandId as MainEcologyBandId,
        focusDepthMeters: null,
        returnEvidence: null
      };
    }
    const focusDepthMeters: number | undefined = event.focusDepthMeters;
    if (event.type === 'depth-slice-browse-requested' && typeof focusDepthMeters === 'number' &&
        Number.isInteger(focusDepthMeters) && focusDepthMeters >= DEPTH_SLICE_MIN_DEPTH_METERS &&
        focusDepthMeters <= DEPTH_SLICE_MAX_DEPTH_METERS) {
      return {
        type: event.type,
        requestId: event.requestId,
        currentBandId: event.currentBandId as MainEcologyBandId,
        focusDepthMeters,
        returnEvidence: null
      };
    }
    if (event.type === 'depth-slice-dismiss-requested') {
      const evidence: DepthSliceVisualReturnEvidence | null = decodeReturnEvidence(event);
      if (evidence === null) return null;
      return {
        type: event.type,
        requestId: event.requestId,
        currentBandId: event.currentBandId as MainEcologyBandId,
        focusDepthMeters: null,
        returnEvidence: evidence
      };
    }
    return null;
  } catch (_error) {
    return null;
  }
}
