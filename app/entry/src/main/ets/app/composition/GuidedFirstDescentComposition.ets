import { GUIDED_FIRST_DESCENT } from '../../features/journey/application/contracts/GuidedFirstDescent';
import {
  GuidedDescentStage,
  GuidedDescentZoneId,
  GuidedFirstDescentRun,
  GuidedFirstDescentSummary
} from '../../features/journey/domain/GuidedFirstDescent';
import {
  RecordGuidedDescentArrival,
  StartGuidedFirstDescent,
  SummarizeGuidedFirstDescent
} from '../../features/journey/application/usecases/GuidedFirstDescentUseCases';

export interface GuidedFirstDescentProgress {
  stage: GuidedDescentStage;
  summary: GuidedFirstDescentSummary;
}

/**
 * F-011 的组合根只保存一次运行中的路线记录。生态带渲染仍由 F-031～F-034
 * 各自的 composition 负责；这里没有 ArkWeb、存储或设备 API 依赖。
 */
export class GuidedFirstDescentSession {
  private readonly start: StartGuidedFirstDescent = new StartGuidedFirstDescent();
  private readonly recordArrival: RecordGuidedDescentArrival = new RecordGuidedDescentArrival();
  private readonly summarize: SummarizeGuidedFirstDescent = new SummarizeGuidedFirstDescent();
  private run: GuidedFirstDescentRun | null = null;

  startFromFirstGesture(startedAtMs: number): GuidedFirstDescentRun {
    this.run = this.start.execute(GUIDED_FIRST_DESCENT, startedAtMs);
    return this.run;
  }

  recordSettledZone(zoneId: GuidedDescentZoneId, arrivedAtMs: number): GuidedFirstDescentProgress | null {
    if (this.run === null) return null;
    const ordinal: number = this.run.arrivals.length;
    if (ordinal >= GUIDED_FIRST_DESCENT.stages.length || GUIDED_FIRST_DESCENT.stages[ordinal].zoneId !== zoneId) {
      return null;
    }
    this.run = this.recordArrival.execute(GUIDED_FIRST_DESCENT, this.run, zoneId, arrivedAtMs);
    return {
      stage: GUIDED_FIRST_DESCENT.stages[ordinal],
      summary: this.summarize.execute(GUIDED_FIRST_DESCENT, this.run)
    };
  }
}
