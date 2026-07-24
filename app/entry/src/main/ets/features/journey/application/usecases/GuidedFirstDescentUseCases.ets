import {
  GuidedDescentZoneId,
  GuidedFirstDescentProgram,
  GuidedFirstDescentRun,
  recordGuidedDescentArrival,
  startGuidedFirstDescent,
  summarizeGuidedFirstDescent,
  GuidedFirstDescentSummary
} from '../../domain/GuidedFirstDescent';

/** 应用层只编排首潜路线；没有渲染器端口，就没有接管相机或发出任务提示的路径。 */
export class StartGuidedFirstDescent {
  execute(program: GuidedFirstDescentProgram, startedAtMs: number): GuidedFirstDescentRun {
    return startGuidedFirstDescent(program, startedAtMs);
  }
}

export class RecordGuidedDescentArrival {
  execute(
    program: GuidedFirstDescentProgram,
    run: GuidedFirstDescentRun,
    zoneId: GuidedDescentZoneId,
    arrivedAtMs: number
  ): GuidedFirstDescentRun {
    return recordGuidedDescentArrival(program, run, zoneId, arrivedAtMs);
  }
}

export class SummarizeGuidedFirstDescent {
  execute(program: GuidedFirstDescentProgram, run: GuidedFirstDescentRun): GuidedFirstDescentSummary {
    return summarizeGuidedFirstDescent(program, run);
  }
}
