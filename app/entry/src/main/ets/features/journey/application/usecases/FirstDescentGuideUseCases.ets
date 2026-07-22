import { FirstDescentGesture, isValidFirstDescentGesture } from '../../domain/FirstDescentGuide';
import { FirstDescentGuidePresentation, FirstDescentGuideProgress } from '../ports/FirstDescentGuide';

export type FirstDescentGuideState = 'visible' | 'completed';

export class StartFirstDescentGuide {
  private readonly progress: FirstDescentGuideProgress;
  private readonly presentation: FirstDescentGuidePresentation;

  constructor(
    progress: FirstDescentGuideProgress,
    presentation: FirstDescentGuidePresentation
  ) {
    this.progress = progress;
    this.presentation = presentation;
  }

  async execute(): Promise<FirstDescentGuideState> {
    if (await this.progress.hasCompleted()) {
      await this.presentation.hideGuide();
      return 'completed';
    }
    await this.presentation.showGuide();
    return 'visible';
  }
}

export class ReplayFirstDescentGuide {
  private readonly presentation: FirstDescentGuidePresentation;

  constructor(presentation: FirstDescentGuidePresentation) {
    this.presentation = presentation;
  }

  async execute(): Promise<FirstDescentGuideState> {
    await this.presentation.showGuide();
    return 'visible';
  }
}

export class CompleteFirstDescentGuide {
  private readonly progress: FirstDescentGuideProgress;
  private readonly presentation: FirstDescentGuidePresentation;

  constructor(
    progress: FirstDescentGuideProgress,
    presentation: FirstDescentGuidePresentation
  ) {
    this.progress = progress;
    this.presentation = presentation;
  }

  async execute(gesture: FirstDescentGesture): Promise<boolean> {
    if (!isValidFirstDescentGesture(gesture)) return false;
    await this.progress.markCompleted();
    await this.presentation.hideGuide();
    return true;
  }
}
