import { MidnightFlowProgram, validateMidnightFlowProgram } from '../../domain/MidnightFlow';
import {
  MidnightFlowRenderer,
  MidnightFlowRendererEvent,
  validateMidnightFlowConfigured,
  validateMidnightFlowDescending
} from '../ports/MidnightFlowRenderer';

export class ConfigureMidnightFlow {
  private readonly renderer: MidnightFlowRenderer;

  constructor(renderer: MidnightFlowRenderer) {
    this.renderer = renderer;
  }

  async execute(program: MidnightFlowProgram): Promise<MidnightFlowRendererEvent> {
    validateMidnightFlowProgram(program);
    const event: MidnightFlowRendererEvent = await this.renderer.configure(program);
    validateMidnightFlowConfigured(program, event);
    return event;
  }
}

export class BeginMidnightFlow {
  private readonly renderer: MidnightFlowRenderer;

  constructor(renderer: MidnightFlowRenderer) {
    this.renderer = renderer;
  }

  async execute(program: MidnightFlowProgram): Promise<MidnightFlowRendererEvent> {
    validateMidnightFlowProgram(program);
    const event: MidnightFlowRendererEvent = await this.renderer.begin(program);
    validateMidnightFlowDescending(program, event);
    return event;
  }
}
