import { webview } from '@kit.ArkWeb';
import { LIGHT_SHALLOWS_ARRIVAL } from '../../features/ecology/application/contracts/LightShallowsArrival';
import {
  validateLightShallowsArrivalBloomRuntimeStarted,
  decodeLightShallowsArrivalRuntimeEvent,
  LightShallowsArrivalRuntimeEvent,
  validateLightShallowsArrivalSettled
} from '../../features/ecology/application/ports/LightShallowsArrivalRenderer';
import {
  BeginLightShallowsArrivalBloom,
  ConfigureLightShallowsArrival
} from '../../features/ecology/application/usecases/LightShallowsArrivalUseCases';
import { ArkWebLightShallowsArrivalRenderer } from '../../features/ecology/infrastructure/rendering/arkweb/ArkWebLightShallowsArrivalRenderer';

/** 组合根：F-031 的叙事规则经端口装配到 ArkWeb，而不是被页面直接操控。 */
export class LightShallowsArrivalSession {
  private readonly configureArrival: ConfigureLightShallowsArrival;
  private readonly beginBloomUseCase: BeginLightShallowsArrivalBloom;
  private configured: boolean = false;

  constructor(controller: webview.WebviewController) {
    const renderer: ArkWebLightShallowsArrivalRenderer = new ArkWebLightShallowsArrivalRenderer(controller);
    this.configureArrival = new ConfigureLightShallowsArrival(renderer);
    this.beginBloomUseCase = new BeginLightShallowsArrivalBloom(renderer);
  }

  async configure(): Promise<void> {
    await this.configureArrival.execute(LIGHT_SHALLOWS_ARRIVAL);
    this.configured = true;
  }

  async beginBloom(): Promise<void> {
    if (!this.configured) throw new Error('光之浅海初始留白尚未装配。');
    await this.beginBloomUseCase.execute(LIGHT_SHALLOWS_ARRIVAL);
  }

  receiveRuntimeEvent(payload: string): LightShallowsArrivalRuntimeEvent | null {
    const event: LightShallowsArrivalRuntimeEvent | null = decodeLightShallowsArrivalRuntimeEvent(payload);
    if (event === null) return null;
    if (event.sceneId !== LIGHT_SHALLOWS_ARRIVAL.sceneId || event.programId !== LIGHT_SHALLOWS_ARRIVAL.id) {
      throw new Error('光之浅海到达事件不属于当前观察域。');
    }
    if (event.type === 'light-shallows-arrival-bloom-started') {
      validateLightShallowsArrivalBloomRuntimeStarted(LIGHT_SHALLOWS_ARRIVAL, event);
    }
    if (event.type === 'light-shallows-arrival-settled') {
      validateLightShallowsArrivalSettled(LIGHT_SHALLOWS_ARRIVAL, event);
    }
    return event;
  }
}
