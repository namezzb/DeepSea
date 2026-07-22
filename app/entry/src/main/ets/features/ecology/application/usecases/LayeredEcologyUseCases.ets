import {
  directivesForEcologySignal,
  EcologyDirective,
  EcologySignal,
  LayeredEcologyProgram,
  validateLayeredEcologyProgram
} from '../../domain/LayeredEcology';
import {
  LayeredEcologyRenderer,
  LayeredEcologyRendererEvent,
  validateLayeredEcologyConfigured,
  validateLayeredEcologyDirectiveApplied
} from '../ports/LayeredEcologyRenderer';

export class ConfigureLayeredEcology {
  private readonly renderer: LayeredEcologyRenderer;

  constructor(renderer: LayeredEcologyRenderer) {
    this.renderer = renderer;
  }

  async execute(program: LayeredEcologyProgram): Promise<LayeredEcologyRendererEvent> {
    validateLayeredEcologyProgram(program);
    const event: LayeredEcologyRendererEvent = await this.renderer.configure(program);
    validateLayeredEcologyConfigured(program, event);
    return event;
  }
}

export class ApplyEcologySignal {
  private readonly renderer: LayeredEcologyRenderer;

  constructor(renderer: LayeredEcologyRenderer) {
    this.renderer = renderer;
  }

  async execute(program: LayeredEcologyProgram, signal: EcologySignal): Promise<EcologyDirective[]> {
    const directives: EcologyDirective[] = directivesForEcologySignal(program, signal);
    for (const directive of directives) {
      const event: LayeredEcologyRendererEvent = await this.renderer.apply(directive);
      validateLayeredEcologyDirectiveApplied(directive, event);
    }
    return directives;
  }
}
