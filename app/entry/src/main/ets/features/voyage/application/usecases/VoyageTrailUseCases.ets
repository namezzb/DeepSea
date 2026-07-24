import {
  AutomaticVoyageTrailInput,
  createVoyageTrailState,
  KeptMomentVoyageTrailInput,
  recordKeptMomentVoyageTrailNode,
  recordAutomaticVoyageTrailNode,
  VoyageTrailMutation,
  VoyageTrailNode,
  VoyageTrailState
} from '../../domain/VoyageTrail';
import {
  createVoyageTrailSnapshot,
  VoyageTrailSnapshot
} from '../contracts/VoyageTrail';
import { VoyageTrailPresentation } from '../ports/VoyageTrailRenderer';
import { VoyageTrailStore, validateLoadedVoyageTrail } from '../ports/VoyageTrailStore';

export interface VoyageTrailRecordResult {
  state: VoyageTrailState;
  snapshot: VoyageTrailSnapshot;
  addedNode: VoyageTrailNode | null;
}

export class LoadVoyageTrail {
  private readonly store: VoyageTrailStore;

  constructor(store: VoyageTrailStore) {
    this.store = store;
  }

  async execute(): Promise<VoyageTrailState> {
    try {
      return validateLoadedVoyageTrail(await this.store.load());
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      throw new Error(`读取深境航迹失败：${message}`);
    }
  }
}

export class RecordAutomaticVoyageTrailNode {
  private readonly store: VoyageTrailStore;

  constructor(store: VoyageTrailStore) {
    this.store = store;
  }

  async execute(state: VoyageTrailState, input: AutomaticVoyageTrailInput): Promise<VoyageTrailRecordResult> {
    const mutation: VoyageTrailMutation = recordAutomaticVoyageTrailNode(state, input);
    if (mutation.addedNode !== null) {
      try {
        await this.store.save(mutation.state);
      } catch (error) {
        const message: string = error instanceof Error ? error.message : JSON.stringify(error);
        throw new Error(`保存深境航迹失败：${message}`);
      }
    }
    return {
      state: mutation.state,
      snapshot: createVoyageTrailSnapshot(mutation.state),
      addedNode: mutation.addedNode
    };
  }
}

export class RecordKeptMomentVoyageTrailNode {
  private readonly store: VoyageTrailStore;

  constructor(store: VoyageTrailStore) {
    this.store = store;
  }

  async execute(state: VoyageTrailState, input: KeptMomentVoyageTrailInput): Promise<VoyageTrailRecordResult> {
    const mutation: VoyageTrailMutation = recordKeptMomentVoyageTrailNode(state, input);
    if (mutation.addedNode !== null) {
      try {
        await this.store.save(mutation.state);
      } catch (error) {
        const message: string = error instanceof Error ? error.message : JSON.stringify(error);
        throw new Error(`保存深境航迹失败：${message}`);
      }
    }
    return {
      state: mutation.state,
      snapshot: createVoyageTrailSnapshot(mutation.state),
      addedNode: mutation.addedNode
    };
  }
}

export class PresentVoyageTrail {
  private readonly presentation: VoyageTrailPresentation;

  constructor(presentation: VoyageTrailPresentation) {
    this.presentation = presentation;
  }

  async execute(state: VoyageTrailState): Promise<VoyageTrailSnapshot> {
    const snapshot: VoyageTrailSnapshot = createVoyageTrailSnapshot(state);
    await this.presentation.synchronize(snapshot);
    return snapshot;
  }
}

export function emptyVoyageTrailState(): VoyageTrailState {
  return createVoyageTrailState();
}
