export class FishSpec {
  id: string;
  symbol: string;
  name: string;
  depth: number;
  startX: number;
  endX: number;
  duration: number;
  delay: number;
  scale: number;
  mirrored: boolean;
  initialProgress: number;

  constructor(id: string, symbol: string, name: string, depth: number, startX: number, endX: number,
    duration: number, delay: number, scale: number, mirrored: boolean, initialProgress: number) {
    this.id = id;
    this.symbol = symbol;
    this.name = name;
    this.depth = depth;
    this.startX = startX;
    this.endX = endX;
    this.duration = duration;
    this.delay = delay;
    this.scale = scale;
    this.mirrored = mirrored;
    this.initialProgress = initialProgress;
  }
}

export const FISH_SPECS: FishSpec[] = [
  new FishSpec('clownfish', '🐠', '小丑鱼', 172, -72, 470, 11500, 200, 1.04, false, 0.18),
  new FishSpec('surgeonfish', '🐟', '刺尾鱼', 238, 455, -82, 14800, 1100, 0.88, true, 0.32),
  new FishSpec('pufferfish', '🐡', '河豚', 315, -68, 458, 17800, 2600, 0.82, false, 0.68),
  new FishSpec('reef-one', '🐟', '礁区鱼', 388, 452, -80, 12600, 700, 0.62, true, 0.76),
  new FishSpec('reef-two', '🐠', '礁区鱼', 432, -74, 464, 15600, 3300, 0.58, false, 0.42),
  new FishSpec('reef-three', '🐟', '礁区鱼', 520, 458, -78, 19200, 1800, 0.52, true, 0.54),
  new FishSpec('reef-four', '🐠', '礁区鱼', 565, -70, 460, 13900, 4100, 0.48, false, 0.82)
];

export function wrapProgress(progress: number): number {
  if (progress < 0) {
    return 1 - ((-progress) % 1);
  }
  return progress % 1;
}

export function positionAt(spec: FishSpec, progress: number): number {
  const phase = wrapProgress(progress);
  return spec.startX + (spec.endX - spec.startX) * phase;
}

export function hasValidSceneConfiguration(specs: FishSpec[]): boolean {
  if (specs.length < 5) {
    return false;
  }
  const ids: string[] = [];
  for (let index = 0; index < specs.length; index++) {
    const fish = specs[index];
    if (fish.id.length === 0 || ids.indexOf(fish.id) >= 0 || fish.duration < 1000 || fish.depth < 100 ||
      fish.depth > 620 || fish.initialProgress < 0 || fish.initialProgress > 1) {
      return false;
    }
    ids.push(fish.id);
  }
  return true;
}
