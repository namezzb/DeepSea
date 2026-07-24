import { AbyssalStillnessProgram, validateAbyssalStillnessProgram } from '../../domain/AbyssalStillness';
import {
  AbyssalStillnessRenderer,
  AbyssalStillnessRendererEvent,
  validateAbyssalStillnessConfigured,
  validateAbyssalStillnessDescending
} from '../ports/AbyssalStillnessRenderer';

export class ConfigureAbyssalStillness {
  private readonly renderer: AbyssalStillnessRenderer;

  constructor(renderer: AbyssalStillnessRenderer) {
    this.renderer = renderer;
  }

  async execute(program: AbyssalStillnessProgram): Promise<AbyssalStillnessRendererEvent> {
    validateAbyssalStillnessProgram(program);
    const event: AbyssalStillnessRendererEvent = await this.renderer.configure(program);
    validateAbyssalStillnessConfigured(program, event);
    return event;
  }
}

export class BeginAbyssalStillness {
  private readonly renderer: AbyssalStillnessRenderer;

  constructor(renderer: AbyssalStillnessRenderer) {
    this.renderer = renderer;
  }

  async execute(program: AbyssalStillnessProgram): Promise<AbyssalStillnessRendererEvent> {
    validateAbyssalStillnessProgram(program);
    const event: AbyssalStillnessRendererEvent = await this.renderer.begin(program);
    validateAbyssalStillnessDescending(program, event);
    return event;
  }
}
