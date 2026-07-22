import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { decodeFirstDescentGesture } from '../../features/journey/application/ports/FirstDescentGuide';
import {
  CompleteFirstDescentGuide,
  FirstDescentGuideState,
  ReplayFirstDescentGuide,
  StartFirstDescentGuide
} from '../../features/journey/application/usecases/FirstDescentGuideUseCases';
import { ArkWebFirstDescentGuide } from '../../features/journey/infrastructure/rendering/arkweb/ArkWebFirstDescentGuide';
import { ArkPreferencesFirstDescentProgress } from '../../features/journey/infrastructure/persistence/arkdata/ArkPreferencesFirstDescentProgress';

/** 组合根：旅程业务只经端口使用 ArkWeb，未来可替换为原生呈现与存储 adapter。 */
export class FirstDescentSession {
  private readonly presentation: ArkWebFirstDescentGuide;
  private readonly progress: ArkPreferencesFirstDescentProgress;
  private readonly startGuide: StartFirstDescentGuide;
  private readonly replayGuide: ReplayFirstDescentGuide;
  private readonly completeGuide: CompleteFirstDescentGuide;

  constructor(controller: webview.WebviewController, context: common.Context) {
    this.presentation = new ArkWebFirstDescentGuide(controller);
    this.progress = new ArkPreferencesFirstDescentProgress(context);
    this.startGuide = new StartFirstDescentGuide(this.progress, this.presentation);
    this.replayGuide = new ReplayFirstDescentGuide(this.presentation);
    this.completeGuide = new CompleteFirstDescentGuide(this.progress, this.presentation);
  }

  async initialize(): Promise<FirstDescentGuideState> {
    return this.startGuide.execute();
  }

  async replay(): Promise<FirstDescentGuideState> {
    return this.replayGuide.execute();
  }

  async completeFromRenderer(payload: string): Promise<boolean> {
    const gesture = decodeFirstDescentGesture(payload);
    if (!gesture) return false;
    return this.completeGuide.execute(gesture);
  }
}
