import { SceneDocument, validateSceneDocument } from '../../domain/SceneDocument';
import { ObservationContext, OceanRenderer, RendererEvent, validateRendererEvent } from '../ports/OceanRenderer';

export class EnterObservationScene {
  private readonly renderer: OceanRenderer;

  constructor(renderer: OceanRenderer) {
    this.renderer = renderer;
  }

  async execute(scene: SceneDocument): Promise<RendererEvent> {
    validateSceneDocument(scene);
    const event: RendererEvent = await this.renderer.loadScene(scene);
    validateRendererEvent(event);
    if (event.type !== 'scene-loaded' || event.sceneId !== scene.id) {
      throw new Error(`渲染器没有确认场景 ${scene.id} 已加载。`);
    }
    return event;
  }
}

export class ResolveObservationContext {
  execute(scene: SceneDocument, event: RendererEvent): ObservationContext {
    validateSceneDocument(scene);
    validateRendererEvent(event);
    if (event.type !== 'object-hit' || event.sceneId !== scene.id) {
      throw new Error('渲染器事件不是当前场景的对象命中。');
    }
    const sceneObject = scene.objects.find((candidate) => candidate.id === event.objectId);
    if (!sceneObject) throw new Error(`对象命中引用了未知对象：${event.objectId}`);
    return {
      sceneId: scene.id,
      ecologicalZoneId: scene.ecologicalZoneId,
      objectId: sceneObject.id,
      speciesId: sceneObject.speciesId
    };
  }
}
