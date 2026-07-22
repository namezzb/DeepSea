import { webview } from '@kit.ArkWeb';
import { LIGHT_SHALLOWS_SCENE } from '../../features/exploration/application/contracts/LightShallowsScene';
import { ObservationContext, RendererEvent } from '../../features/exploration/application/ports/OceanRenderer';
import { EnterObservationScene, ResolveObservationContext } from '../../features/exploration/application/usecases/SceneUseCases';
import { ArkWebOceanRenderer } from '../../features/exploration/infrastructure/rendering/arkweb/ArkWebOceanRenderer';

/** 组合根：这里允许知道 ArkWeb 这个具体 adapter；其余业务层不允许。 */
export class LightShallowsSceneSession {
  private readonly renderer: ArkWebOceanRenderer;
  private readonly enterScene: EnterObservationScene;
  private readonly resolveObservation: ResolveObservationContext = new ResolveObservationContext();

  constructor(controller: webview.WebviewController) {
    this.renderer = new ArkWebOceanRenderer(controller);
    this.enterScene = new EnterObservationScene(this.renderer);
  }

  async enter(): Promise<RendererEvent> {
    return this.enterScene.execute(LIGHT_SHALLOWS_SCENE);
  }

  receiveRendererEvent(payload: string): ObservationContext | null {
    const event: RendererEvent = this.renderer.acceptRendererEvent(payload);
    if (event.type !== 'object-hit') return null;
    return this.resolveSelectedObject(event.requestId, event.objectId);
  }

  /**
   * F-040 已从候选邻域确定最终稳定 ID 后，仍由 exploration 的公开应用
   * contract 把它投影为 F-005 观察上下文；不把 Three.js 选择细节泄漏进来。
   */
  resolveSelectedObject(requestId: string, objectId: string): ObservationContext {
    return this.resolveObservation.execute(LIGHT_SHALLOWS_SCENE, {
      version: 1,
      type: 'object-hit',
      requestId,
      sceneId: LIGHT_SHALLOWS_SCENE.id,
      objectId
    });
  }
}
