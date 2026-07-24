/**
 * 探索场景的引擎无关语言。
 *
 * 这里故意只描述可观察的产品数据，不导入 ArkUI、ArkWeb、Three.js 或任何设备 Kit。
 * 同一份 document 可以被 ArkWeb、ArkGraphics 3D 或测试 fake 消费。
 */
export const SCENE_DOCUMENT_VERSION: number = 1;

export interface SceneSpecies {
  id: string;
  scientificName: string;
}

export interface SceneBehavior {
  motionProfile: string;
  minimumSpeed: number;
  maximumSpeed: number;
  routeVariantSeed: number;
  encounterWeight: number;
}

export interface SceneObject {
  id: string;
  kind: string;
  speciesId: string;
  behavior: SceneBehavior;
}

export interface EnvironmentPhenomenon {
  id: string;
  kind: string;
  intensity: number;
}

export interface ObservationHotspot {
  id: string;
  /**
   * 保持既有 wire field 名以兼容 ArkWeb envelope；目标可以是生命对象，也可以是
   * 声明在 phenomena 中的环境现象。观察层以稳定 target ID 区分两者。
   */
  targetObjectId: string;
  interaction: string;
}

export interface CameraWaypoint {
  id: string;
  position: number[];
  focusObjectId: string;
}

export interface CameraPath {
  id: string;
  mode: string;
  waypoints: CameraWaypoint[];
}

export interface SceneDocument {
  version: number;
  id: string;
  ecologicalZoneId: string;
  species: SceneSpecies[];
  objects: SceneObject[];
  phenomena: EnvironmentPhenomenon[];
  hotspots: ObservationHotspot[];
  cameraPaths: CameraPath[];
}

const STABLE_ID: RegExp = /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/;
const OBJECT_KINDS: string[] = ['organism', 'group', 'phenomenon'];
const HOTSPOT_INTERACTIONS: string[] = ['tap', 'proximity'];
const CAMERA_MODES: string[] = ['arrival', 'observe', 'local-orbit'];

function hasStableId(value: string): boolean {
  return typeof value === 'string' && STABLE_ID.test(value);
}

function contains(values: string[], value: string): boolean {
  return values.indexOf(value) >= 0;
}

function validateUniqueIds(label: string, values: string[], errors: string[]): void {
  const seen: Set<string> = new Set<string>();
  values.forEach((value: string): void => {
    if (!hasStableId(value)) {
      errors.push(`${label} 含有非法稳定 ID：${value}`);
      return;
    }
    if (seen.has(value)) errors.push(`${label} 含有重复稳定 ID：${value}`);
    seen.add(value);
  });
}

function isPosition(value: number[]): boolean {
  return Array.isArray(value) && value.length === 3 && value.every((coordinate: number): boolean => Number.isFinite(coordinate));
}

/**
 * 失败时抛出可读错误；调用者不能把未知 schema、悬挂引用或非法行为参数交给渲染器。
 */
export function validateSceneDocument(document: SceneDocument): void {
  const errors: string[] = [];
  if (document.version !== SCENE_DOCUMENT_VERSION) {
    errors.push(`未知场景契约版本：${document.version}`);
  }
  if (!hasStableId(document.id)) errors.push(`场景含有非法稳定 ID：${document.id}`);
  if (!hasStableId(document.ecologicalZoneId)) errors.push(`生态带含有非法稳定 ID：${document.ecologicalZoneId}`);
  if (document.species.length === 0) errors.push('场景至少需要一个物种。');
  if (document.objects.length === 0) errors.push('场景至少需要一个可观察对象。');
  if (document.hotspots.length === 0) errors.push('场景至少需要一个观察热点。');
  if (document.cameraPaths.length === 0) errors.push('场景至少需要一条镜头路径。');

  validateUniqueIds('物种', document.species.map((species: SceneSpecies): string => species.id), errors);
  validateUniqueIds('场景对象', document.objects.map((sceneObject: SceneObject): string => sceneObject.id), errors);
  validateUniqueIds('环境现象', document.phenomena.map((phenomenon: EnvironmentPhenomenon): string => phenomenon.id), errors);
  validateUniqueIds('观察热点', document.hotspots.map((hotspot: ObservationHotspot): string => hotspot.id), errors);
  validateUniqueIds('镜头路径', document.cameraPaths.map((path: CameraPath): string => path.id), errors);

  const speciesIds: Set<string> = new Set<string>(document.species.map((species: SceneSpecies): string => species.id));
  const objectIds: Set<string> = new Set<string>(document.objects.map((sceneObject: SceneObject): string => sceneObject.id));
  const phenomenonIds: Set<string> = new Set<string>(
    document.phenomena.map((phenomenon: EnvironmentPhenomenon): string => phenomenon.id)
  );
  const observableTargetIds: Set<string> = new Set<string>(
    document.objects.map((sceneObject: SceneObject): string => sceneObject.id)
  );
  phenomenonIds.forEach((phenomenonId: string): void => {
    observableTargetIds.add(phenomenonId);
  });
  document.species.forEach((species: SceneSpecies): void => {
    if (species.scientificName.trim().length === 0) errors.push(`物种 ${species.id} 缺少学名。`);
  });
  document.objects.forEach((sceneObject: SceneObject): void => {
    if (!contains(OBJECT_KINDS, sceneObject.kind)) errors.push(`对象 ${sceneObject.id} 的 kind 非法：${sceneObject.kind}`);
    if (!speciesIds.has(sceneObject.speciesId)) errors.push(`对象 ${sceneObject.id} 引用了未知物种：${sceneObject.speciesId}`);
    const behavior: SceneBehavior = sceneObject.behavior;
    if (behavior.motionProfile.trim().length === 0 || !Number.isFinite(behavior.minimumSpeed) ||
        !Number.isFinite(behavior.maximumSpeed) || behavior.minimumSpeed < 0 ||
        behavior.maximumSpeed < behavior.minimumSpeed || !Number.isInteger(behavior.routeVariantSeed) ||
        behavior.encounterWeight < 0 || behavior.encounterWeight > 1) {
      errors.push(`对象 ${sceneObject.id} 的行为参数非法。`);
    }
  });
  document.phenomena.forEach((phenomenon: EnvironmentPhenomenon): void => {
    if (objectIds.has(phenomenon.id)) {
      errors.push(`环境现象 ${phenomenon.id} 与场景对象共享了稳定 ID。`);
    }
    if (phenomenon.kind.trim().length === 0 || !Number.isFinite(phenomenon.intensity) ||
        phenomenon.intensity < 0 || phenomenon.intensity > 1) {
      errors.push(`环境现象 ${phenomenon.id} 的参数非法。`);
    }
  });
  document.hotspots.forEach((hotspot: ObservationHotspot): void => {
    if (!observableTargetIds.has(hotspot.targetObjectId)) {
      errors.push(`热点 ${hotspot.id} 引用了未知可观察目标：${hotspot.targetObjectId}`);
    }
    if (!contains(HOTSPOT_INTERACTIONS, hotspot.interaction)) errors.push(`热点 ${hotspot.id} 的交互方式非法：${hotspot.interaction}`);
  });
  document.cameraPaths.forEach((path: CameraPath): void => {
    if (!contains(CAMERA_MODES, path.mode) || path.waypoints.length === 0) {
      errors.push(`镜头路径 ${path.id} 缺少模式或关键点。`);
    }
    validateUniqueIds(`镜头路径 ${path.id} 的关键点`, path.waypoints.map((waypoint: CameraWaypoint): string => waypoint.id), errors);
    path.waypoints.forEach((waypoint: CameraWaypoint): void => {
      if (!isPosition(waypoint.position)) errors.push(`镜头关键点 ${waypoint.id} 的坐标非法。`);
      if (!objectIds.has(waypoint.focusObjectId)) errors.push(`镜头关键点 ${waypoint.id} 引用了未知对象：${waypoint.focusObjectId}`);
    });
  });

  if (errors.length > 0) throw new Error(`场景契约无效：${errors.join('；')}`);
}
