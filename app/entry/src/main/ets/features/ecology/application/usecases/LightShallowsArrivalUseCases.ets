import { LightShallowsArrivalProgram, validateLightShallowsArrivalProgram } from '../../domain/LightShallowsArrival';
import {
  LightShallowsArrivalRenderer,
  LightShallowsArrivalRendererEvent,
  validateLightShallowsArrivalBloomStarted,
  validateLightShallowsArrivalConfigured
} from '../ports/LightShallowsArrivalRenderer';

export class ConfigureLightShallowsArrival {
  private readonly renderer: LightShallowsArrivalRenderer;

  constructor(renderer: LightShallowsArrivalRenderer) {
    this.renderer = renderer;
  }

  async execute(program: LightShallowsArrivalProgram): Promise<LightShallowsArrivalRendererEvent> {
    validateLightShallowsArrivalProgram(program);
    const event: LightShallowsArrivalRendererEvent = await this.renderer.configure(program);
    validateLightShallowsArrivalConfigured(program, event);
    return event;
  }
}

export class BeginLightShallowsArrivalBloom {
  private readonly renderer: LightShallowsArrivalRenderer;

  constructor(renderer: LightShallowsArrivalRenderer) {
    this.renderer = renderer;
  }

  async execute(program: LightShallowsArrivalProgram): Promise<LightShallowsArrivalRendererEvent> {
    validateLightShallowsArrivalProgram(program);
    const event: LightShallowsArrivalRendererEvent = await this.renderer.beginBloom(program);
    validateLightShallowsArrivalBloomStarted(program, event);
    return event;
  }
}
