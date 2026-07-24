import {
  ObservationCardCatalog,
  OBSERVATION_CARD_VERSION
} from '../../domain/ObservationCard';

/** 首次观察文案说明当前策展画面，不把复用 GLB 或地形网格伪称为野外实测。 */
export const ABYSSAL_STILLNESS_OBSERVATION_CARD_CATALOG: ObservationCardCatalog = {
  version: OBSERVATION_CARD_VERSION,
  sceneId: 'abyssal-stillness',
  cards: [
    {
      targetId: 'abyssal-stillness.hero.abyssal-shark-silhouette',
      targetKind: 'hero',
      name: '深渊鲨形剪影',
      environment: '深渊静域 · 远处压力脊之前',
      feature: '骨骼驱动的身体缓慢滑行只划过地形尺度的一小段；它保持距离，不接近或追逐。',
      questionPrompt: '为什么深海鱼类常以节省能量的方式在广阔水体中移动？',
      scienceActionId: 'knowledge.abyssal-stillness.abyssal-shark-silhouette',
      questionActionId: 'contextualqa.abyssal-stillness.abyssal-shark-silhouette',
      memoryActionId: 'memory.abyssal-stillness.abyssal-shark-silhouette'
    },
    {
      targetId: 'abyssal-stillness.pressure-ridge',
      targetKind: 'phenomenon',
      name: '压力脊地形',
      environment: '深渊静域 · 地形与极慢海雪',
      feature: '几道暗色脊线在远处递进，海雪缓慢经过，画面用尺度和安静而不是密集生命填满深海。',
      questionPrompt: '为什么深海海底地形会让距离和尺度变得难以判断？',
      scienceActionId: 'knowledge.abyssal-stillness.pressure-ridge',
      questionActionId: 'contextualqa.abyssal-stillness.pressure-ridge',
      memoryActionId: 'memory.abyssal-stillness.pressure-ridge'
    }
  ]
};
