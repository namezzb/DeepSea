import { LocalObservationSpace, validateLocalObservationSpace } from '../../domain/LocalObservation';
import {
  LocalObservationActivation,
  LocalObservationNavigator,
  validateLocalObservationActivation
} from '../ports/LocalObservationNavigator';

/** 只有通过领域边界校验的空间才能交给具体渲染器。 */
export class ActivateLocalObservation {
  private readonly navigator: LocalObservationNavigator;

  constructor(navigator: LocalObservationNavigator) {
    this.navigator = navigator;
  }

  async execute(space: LocalObservationSpace): Promise<LocalObservationActivation> {
    validateLocalObservationSpace(space);
    const activation: LocalObservationActivation = await this.navigator.activate(space);
    validateLocalObservationActivation(activation, space);
    return activation;
  }
}
