import { EcologyDirective, EcologyLayerKind, LayeredEcologyProgram, LAYERED_ECOLOGY_VERSION } from '../../domain/LayeredEcology';

export const LAYERED_ECOLOGY_RENDERER_PROTOCOL_VERSION: number = 1;

/** 业务层不依赖 Three.js；渲染层只确认程序或一条有限指令已被接受。 */
export interface LayeredEcologyRendererEvent {
  version: number;
  type: string;
  requestId: string;
  sceneId: string;
  programId: string;
  visitId: string;
  visitOrdinal: number;
  directiveId: string;
  routeVariantId: string;
  cameraWriteCount: number;
  automaticSelectionCount: number;
  heroRouteWriteCount: number;
  visibleFrameCount: number;
}

export interface LayeredEcologyRenderer {
  configure(program: LayeredEcologyProgram): Promise<LayeredEcologyRendererEvent>;
  apply(directive: EcologyDirective): Promise<LayeredEcologyRendererEvent>;
}

export interface LayeredEcologyRendererReadyEvent {
  version: number;
  type: 'layered-ecology-renderer-ready';
  eventId: string;
  sceneId: string;
  programId: string;
  layerKinds: EcologyLayerKind[];
}

export interface EcologyViewRevisedEvent {
  version: number;
  type: 'ecology-view-revised';
  eventId: string;
  sceneId: string;
  programId: string;
  visitId: string;
  visitOrdinal: number;
  userViewRevision: number;
}

export interface EcologyPresentationEvent {
  version: number;
  type: 'ecology-presentation-offered';
  eventId: string;
  sceneId: string;
  programId: string;
  visitId: string;
  visitOrdinal: number;
  directiveId: string;
  targetObjectId: string;
  routeVariantId: string;
  visibleFrameCount: number;
  userViewRevisionBefore: number;
  userViewRevisionAfter: number;
  selectionCountBefore: number;
  selectionCountAfter: number;
  cameraWriteCount: number;
  automaticSelectionCount: number;
  heroRouteWriteCount: number;
  layerKinds: EcologyLayerKind[];
}

export type LayeredEcologyRuntimeEvent =
  LayeredEcologyRendererReadyEvent |
  EcologyViewRevisedEvent |
  EcologyPresentationEvent;

function hasStableId(value: string): boolean {
  return /^[a-z][a-z0-9]*(?:[.-][a-z0-9]+)*$/.test(value);
}

function hasLayerKinds(value: EcologyLayerKind[]): boolean {
  const expected: EcologyLayerKind[] = ['distant-life', 'controlled-school', 'hero-life', 'scene-direction'];
  return Array.isArray(value) && value.length === expected.length &&
    expected.every((kind: EcologyLayerKind): boolean => value.indexOf(kind) >= 0);
}

export function validateLayeredEcologyRendererEvent(event: LayeredEcologyRendererEvent): void {
  if (event.version !== LAYERED_ECOLOGY_RENDERER_PROTOCOL_VERSION ||
      typeof event.type !== 'string' || event.type.trim().length === 0 ||
      typeof event.requestId !== 'string' || event.requestId.trim().length === 0 ||
      !hasStableId(event.sceneId) || !hasStableId(event.programId) ||
      typeof event.visitId !== 'string' || !Number.isInteger(event.visitOrdinal) || event.visitOrdinal < 0 ||
      typeof event.directiveId !== 'string' || typeof event.routeVariantId !== 'string' ||
      !Number.isInteger(event.cameraWriteCount) || event.cameraWriteCount < 0 ||
      !Number.isInteger(event.automaticSelectionCount) || event.automaticSelectionCount < 0 ||
      !Number.isInteger(event.heroRouteWriteCount) || event.heroRouteWriteCount < 0 ||
      !Number.isInteger(event.visibleFrameCount) || event.visibleFrameCount < 0) {
    throw new Error('生态渲染器事件缺少版本化响应字段。');
  }
}

export function validateLayeredEcologyConfigured(
  program: LayeredEcologyProgram,
  event: LayeredEcologyRendererEvent
): void {
  validateLayeredEcologyRendererEvent(event);
  if (event.type !== 'layered-ecology-ready' || event.sceneId !== program.sceneId || event.programId !== program.id ||
      event.visitId.length > 0 || event.visitOrdinal !== 0 || event.directiveId.length > 0 ||
      event.cameraWriteCount !== 0 || event.automaticSelectionCount !== 0 || event.heroRouteWriteCount !== 0 ||
      program.version !== LAYERED_ECOLOGY_VERSION) {
    throw new Error('渲染器未确认分层生态程序。');
  }
}

export function validateLayeredEcologyDirectiveApplied(
  directive: EcologyDirective,
  event: LayeredEcologyRendererEvent
): void {
  validateLayeredEcologyRendererEvent(event);
  if (event.type !== 'ecology-directive-applied' || event.sceneId !== directive.sceneId ||
      event.programId !== directive.programId || event.visitId !== directive.visitId ||
      event.visitOrdinal !== directive.visitOrdinal || event.directiveId !== directive.id ||
      event.cameraWriteCount !== 0 || event.automaticSelectionCount !== 0 || event.heroRouteWriteCount !== 0) {
    throw new Error('渲染器未确认有限生态指令或尝试接管用户。');
  }
  if (directive.kind === 'vary-routes' && !hasStableId(event.routeVariantId)) {
    throw new Error('路线变体指令没有返回可追踪的稳定变体 ID。');
  }
}

function parseRuntimeEnvelope(payload: string): Object | null {
  try {
    let decoded: Object = JSON.parse(payload) as Object;
    if (typeof decoded === 'string') decoded = JSON.parse(decoded) as Object;
    return decoded;
  } catch (_error) {
    return null;
  }
}

/** 解析 ArkWeb 主动上报的真实渲染事件；非生态事件返回 null。 */
export function decodeLayeredEcologyRuntimeEvent(payload: string): LayeredEcologyRuntimeEvent | null {
  const decoded: Object | null = parseRuntimeEnvelope(payload);
  if (decoded === null) return null;
  const event: LayeredEcologyRuntimeEvent = decoded as LayeredEcologyRuntimeEvent;
  if (event.version !== LAYERED_ECOLOGY_RENDERER_PROTOCOL_VERSION ||
      (event.type !== 'layered-ecology-renderer-ready' && event.type !== 'ecology-view-revised' &&
        event.type !== 'ecology-presentation-offered')) {
    return null;
  }
  if (!hasStableId(event.sceneId) || !hasStableId(event.programId) || !hasStableId(event.eventId)) {
    throw new Error('生态渲染器主动事件缺少稳定身份。');
  }
  if (event.type === 'layered-ecology-renderer-ready') {
    if (!hasLayerKinds(event.layerKinds)) throw new Error('生态渲染器没有装配完整四层。');
    return event;
  }
  if (!hasStableId(event.visitId) || !Number.isInteger(event.visitOrdinal) || event.visitOrdinal < 1) {
    throw new Error('生态渲染器主动事件缺少有效进入记录。');
  }
  if (event.type === 'ecology-view-revised') {
    if (!Number.isInteger(event.userViewRevision) || event.userViewRevision < 1) {
      throw new Error('生态视角事件没有来自真实用户手势的修订号。');
    }
    return event;
  }
  if (!hasStableId(event.directiveId) || !hasStableId(event.targetObjectId) || !hasStableId(event.routeVariantId) ||
      !Number.isInteger(event.visibleFrameCount) || event.visibleFrameCount < 8 ||
      !Number.isInteger(event.userViewRevisionBefore) || !Number.isInteger(event.userViewRevisionAfter) ||
      !Number.isInteger(event.selectionCountBefore) || !Number.isInteger(event.selectionCountAfter) ||
      event.cameraWriteCount !== 0 || event.automaticSelectionCount !== 0 || event.heroRouteWriteCount !== 0 ||
      event.userViewRevisionBefore !== event.userViewRevisionAfter ||
      event.selectionCountBefore !== event.selectionCountAfter || !hasLayerKinds(event.layerKinds)) {
    throw new Error('生态观赏事件没有证明真实可见性或无强制镜头保障。');
  }
  return event;
}
