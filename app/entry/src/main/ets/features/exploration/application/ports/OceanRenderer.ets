import { SceneDocument } from '../../domain/SceneDocument';

export const RENDERER_PROTOCOL_VERSION: number = 1;

export interface RendererEvent {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  objectId: string;
}

/**
 * application port：业务层只知道场景、稳定对象 ID 和版本化结果。
 * 具体 Webview、Three.js Object3D 或 ArkGraphics Scene 均不得穿过此边界。
 */
export interface OceanRenderer {
  loadScene(scene: SceneDocument): Promise<RendererEvent>;
  focusObject(sceneId: string, objectId: string): Promise<RendererEvent>;
}

export interface ObservationContext {
  sceneId: string;
  ecologicalZoneId: string;
  objectId: string;
  speciesId: string;
}

export function validateRendererEvent(event: RendererEvent): void {
  if (event.version !== RENDERER_PROTOCOL_VERSION || event.type.trim().length === 0 ||
      event.requestId.trim().length === 0 || event.sceneId.trim().length === 0) {
    throw new Error('渲染器事件缺少版本、类型、请求或场景标识。');
  }
}
