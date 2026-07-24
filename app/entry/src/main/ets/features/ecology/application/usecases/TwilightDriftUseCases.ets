import { TwilightDriftProgram, validateTwilightDriftProgram } from '../../domain/TwilightDrift';
import {
  TwilightDriftRenderer,
  TwilightDriftRendererEvent,
  validateTwilightDriftConfigured,
  validateTwilightDriftTransitionStarted
} from '../ports/TwilightDriftRenderer';

export class ConfigureTwilightDrift {
  private readonly renderer: TwilightDriftRenderer;

  constructor(renderer: TwilightDriftRenderer) {
    this.renderer = renderer;
  }

  async execute(program: TwilightDriftProgram): Promise<TwilightDriftRendererEvent> {
    validateTwilightDriftProgram(program);
    const event: TwilightDriftRendererEvent = await this.renderer.configure(program);
    validateTwilightDriftConfigured(program, event);
    return event;
  }
}

export class BeginTwilightDrift {
  private readonly renderer: TwilightDriftRenderer;

  constructor(renderer: TwilightDriftRenderer) {
    this.renderer = renderer;
  }

  async execute(program: TwilightDriftProgram): Promise<TwilightDriftRendererEvent> {
    validateTwilightDriftProgram(program);
    const event: TwilightDriftRendererEvent = await this.renderer.begin(program);
    validateTwilightDriftTransitionStarted(program, event);
    return event;
  }
}
