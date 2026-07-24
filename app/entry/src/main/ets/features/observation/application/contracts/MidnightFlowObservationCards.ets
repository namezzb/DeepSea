import {
  ObservationCardCatalog,
  OBSERVATION_CARD_VERSION
} from '../../domain/ObservationCard';

/** 首次观察文案描述当前策展画面，不把 GLB 轮廓或光点替代野外物种记录。 */
export const MIDNIGHT_FLOW_OBSERVATION_CARD_CATALOG: ObservationCardCatalog = {
  version: OBSERVATION_CARD_VERSION,
  sceneId: 'midnight-flow',
  cards: [
    {
      targetId: 'midnight-flow.hero.deepwater-cephalopod',
      targetKind: 'hero',
      name: '深水头足类剪影',
      environment: '午夜流域 · 仍可辨识的近黑水体',
      feature: '骨骼驱动的鳍缘缓慢摆动，身体只留下克制的冷蓝轮廓；它不会突然接近或追逐。',
      questionPrompt: '黑暗水层里的头足类为什么更适合节省能量地移动？',
      scienceActionId: 'knowledge.midnight-flow.deepwater-cephalopod',
      questionActionId: 'contextualqa.midnight-flow.deepwater-cephalopod',
      memoryActionId: 'memory.midnight-flow.deepwater-cephalopod'
    },
    {
      targetId: 'midnight-flow.group.luminous-drift',
      targetKind: 'group',
      name: '发光漂流层',
      environment: '午夜流域 · 前后错开的微光水层',
      feature: '不同距离的冷光以不完全同步的节奏出现，保留黑位与水体深度，而不是铺满屏幕。',
      questionPrompt: '为什么深海生物的光常常是短促而分散的？',
      scienceActionId: 'knowledge.midnight-flow.luminous-drift',
      questionActionId: 'contextualqa.midnight-flow.luminous-drift',
      memoryActionId: 'memory.midnight-flow.luminous-drift'
    }
  ]
};
