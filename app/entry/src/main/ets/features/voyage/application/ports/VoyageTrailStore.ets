import { VoyageTrailState, validateVoyageTrailState } from '../../domain/VoyageTrail';

/** 航迹以语义命名的本地存档端口；它不是按表机械生成的 Repository。 */
export interface VoyageTrailStore {
  load(): Promise<VoyageTrailState>;
  save(state: VoyageTrailState): Promise<void>;
}

export function validateLoadedVoyageTrail(state: VoyageTrailState): VoyageTrailState {
  validateVoyageTrailState(state);
  return state;
}
