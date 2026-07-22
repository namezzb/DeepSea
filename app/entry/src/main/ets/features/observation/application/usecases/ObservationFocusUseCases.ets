import {
  createObservationFocusPlan,
  ObservationCatalog,
  ObservationFocusPlan,
  ObservationSelection
} from '../../domain/ObservationFocus';
import {
  ObservationFocusRenderer,
  ObservationFocusStarted,
  validateObservationFocusStarted
} from '../ports/ObservationFocusRenderer';

export interface BegunObservationFocus {
  plan: ObservationFocusPlan;
  started: ObservationFocusStarted;
}

/** 将一次用户主动点选编排为一个已确认的、短时聚焦意图。 */
export class BeginObservationFocus {
  private readonly renderer: ObservationFocusRenderer;

  constructor(renderer: ObservationFocusRenderer) {
    this.renderer = renderer;
  }

  async execute(catalog: ObservationCatalog, selection: ObservationSelection): Promise<BegunObservationFocus> {
    const plan: ObservationFocusPlan = createObservationFocusPlan(catalog, selection);
    const started: ObservationFocusStarted = await this.renderer.begin(plan);
    validateObservationFocusStarted(started, plan);
    return { plan, started };
  }
}
