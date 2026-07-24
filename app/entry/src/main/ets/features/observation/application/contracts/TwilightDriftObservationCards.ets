import {
  ObservationCardCatalog,
  OBSERVATION_CARD_VERSION
} from '../../domain/ObservationCard';

/** 首次观察文案描述本次策展画面，不把艺术性的生命流误写成现场测量。 */
export const TWILIGHT_DRIFT_OBSERVATION_CARD_CATALOG: ObservationCardCatalog = {
  version: OBSERVATION_CARD_VERSION,
  sceneId: 'twilight-drift',
  cards: [
    {
      targetId: 'twilight-drift.hero.glass-squid',
      targetKind: 'hero',
      name: '玻璃乌贼',
      environment: '暮光漂流 · 余光边缘的中层水体',
      feature: '透明外套把仅剩的蓝光留在身体边缘，随后以短促喷射滑入更暗处。',
      questionPrompt: '透明的身体如何帮助它在暮光水层隐身？',
      scienceActionId: 'knowledge.twilight-drift.glass-squid',
      questionActionId: 'contextualqa.twilight-drift.glass-squid',
      memoryActionId: 'memory.twilight-drift.glass-squid'
    },
    {
      targetId: 'twilight-drift.stream.salp-chain',
      targetKind: 'group',
      name: '海樽生命链',
      environment: '暮光漂流 · 缓慢下沉的生命流',
      feature: '一串半透明的个体保持松弛间距，像随水一起呼吸的细线。',
      questionPrompt: '这一串透明生命为什么会维持成链？',
      scienceActionId: 'knowledge.twilight-drift.salp-chain',
      questionActionId: 'contextualqa.twilight-drift.salp-chain',
      memoryActionId: 'memory.twilight-drift.salp-chain'
    },
    {
      targetId: 'twilight-drift.group.hyperiid-drift',
      targetKind: 'group',
      name: '透明端足类漂流',
      environment: '暮光漂流 · 稀疏开放水域',
      feature: '极小的透明身影不排成鱼阵，而是以不同节奏悬在余光里。',
      questionPrompt: '为什么它们不像浅海鱼群那样同步？',
      scienceActionId: 'knowledge.twilight-drift.hyperiid-drift',
      questionActionId: 'contextualqa.twilight-drift.hyperiid-drift',
      memoryActionId: 'memory.twilight-drift.hyperiid-drift'
    }
  ]
};
