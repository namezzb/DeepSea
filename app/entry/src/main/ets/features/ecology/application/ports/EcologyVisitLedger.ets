import { EcologyVisit, validateEcologyVisit } from '../../domain/LayeredEcology';

/**
 * 仅记录同一观察域的第几次进入，用于确定性路线变体。
 * 它不是泛化 Repository，也不承担航迹、深度、登录或同步。
 */
export interface EcologyVisitLedger {
  nextVisit(sceneId: string): Promise<EcologyVisit>;
}

export function validateRecordedEcologyVisit(visit: EcologyVisit, sceneId: string): EcologyVisit {
  validateEcologyVisit(visit, sceneId);
  return visit;
}
