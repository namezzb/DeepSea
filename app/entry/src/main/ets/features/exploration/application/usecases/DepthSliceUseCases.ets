import {
  browseDepthSlice,
  createDepthSliceState,
  DepthSliceState,
  dismissDepthSlice,
  openDepthSlice
} from '../../domain/DepthSlice';
import { MainEcologyBandId } from '../../domain/DepthNavigation';

export class CreateDepthSlice {
  execute(initialBandId: MainEcologyBandId): DepthSliceState {
    return createDepthSliceState(initialBandId);
  }
}

export class OpenDepthSlice {
  execute(state: DepthSliceState, currentBandId: MainEcologyBandId): DepthSliceState {
    return openDepthSlice(state, currentBandId);
  }
}

export class BrowseDepthSlice {
  execute(
    state: DepthSliceState,
    currentBandId: MainEcologyBandId,
    requestedDepthMeters: number
  ): DepthSliceState {
    return browseDepthSlice(state, currentBandId, requestedDepthMeters);
  }
}

export class DismissDepthSlice {
  execute(state: DepthSliceState): DepthSliceState {
    return dismissDepthSlice(state);
  }
}
