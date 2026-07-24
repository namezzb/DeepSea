import {
  validateVoyageTrailSnapshot,
  VoyageTrailSnapshot
} from '../contracts/VoyageTrail';

export const VOYAGE_TRAIL_RENDERER_PROTOCOL_VERSION: number = 1;

export interface VoyageTrailPresentation {
  synchronize(snapshot: VoyageTrailSnapshot): Promise<void>;
}

export function validateVoyageTrailPresentation(snapshot: VoyageTrailSnapshot): VoyageTrailSnapshot {
  validateVoyageTrailSnapshot(snapshot);
  return snapshot;
}
