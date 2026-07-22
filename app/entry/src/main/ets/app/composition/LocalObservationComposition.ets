import { webview } from '@kit.ArkWeb';
import { LIGHT_SHALLOWS_LOCAL_OBSERVATION } from '../../features/journey/application/contracts/LightShallowsLocalObservation';
import {
  decodeLocalObservationBoundaryEvent,
  LocalObservationActivation,
  LocalObservationBoundaryEvent
} from '../../features/journey/application/ports/LocalObservationNavigator';
import { ActivateLocalObservation } from '../../features/journey/application/usecases/LocalObservationUseCases';
import { ArkWebLocalObservationNavigator } from '../../features/journey/infrastructure/rendering/arkweb/ArkWebLocalObservationNavigator';

/** 组合根：把 F-012 的局部观察用例接到当前可替换 ArkWeb renderer。 */
export class LightShallowsLocalObservationSession {
  private readonly activateLocalObservation: ActivateLocalObservation;

  constructor(controller: webview.WebviewController) {
    this.activateLocalObservation = new ActivateLocalObservation(new ArkWebLocalObservationNavigator(controller));
  }

  async activate(): Promise<LocalObservationActivation> {
    return this.activateLocalObservation.execute(LIGHT_SHALLOWS_LOCAL_OBSERVATION);
  }

  receiveBoundaryEvent(payload: string): LocalObservationBoundaryEvent | null {
    return decodeLocalObservationBoundaryEvent(payload);
  }
}
