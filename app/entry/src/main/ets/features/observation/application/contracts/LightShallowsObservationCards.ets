import {
  ObservationCardCatalog,
  OBSERVATION_CARD_VERSION
} from '../../domain/ObservationCard';

/**
 * 光之浅海的首次观察文案。
 *
 * 这些均为对当前策展画面和交互可见行为的编辑描述，不冒充尚未在 F-042
 * 审核入库的生物学解释、深度范围或来源事实。
 */
export const LIGHT_SHALLOWS_OBSERVATION_CARD_CATALOG: ObservationCardCatalog = {
  version: OBSERVATION_CARD_VERSION,
  sceneId: 'light-shallows',
  cards: [
    {
      targetId: 'light-shallows.hero.caribbean-reef-shark',
      targetKind: 'hero',
      name: '加勒比礁鲨',
      environment: '光之浅海 · 珊瑚礁边缘',
      feature: '它以平稳的尾摆，穿过珊瑚间的光带。',
      questionPrompt: '它为什么常沿着珊瑚边缘缓慢巡游？',
      scienceActionId: 'knowledge.light-shallows.caribbean-reef-shark',
      questionActionId: 'contextualqa.light-shallows.caribbean-reef-shark',
      memoryActionId: 'memory.light-shallows.caribbean-reef-shark'
    },
    {
      targetId: 'light-shallows.school.european-anchovy',
      targetKind: 'group',
      name: '欧洲鳀鱼群',
      environment: '光之浅海 · 近礁开放水域',
      feature: '群体在光线中同步收拢，又一起转向。',
      questionPrompt: '它们如何同时改变方向？',
      scienceActionId: 'knowledge.light-shallows.european-anchovy-school',
      questionActionId: 'contextualqa.light-shallows.european-anchovy-school',
      memoryActionId: 'memory.light-shallows.european-anchovy-school'
    },
    {
      targetId: 'light-shallows.group.damselfish',
      targetKind: 'group',
      name: '雀鲷群',
      environment: '光之浅海 · 枝状珊瑚附近',
      feature: '细小的胸鳍摆动，让它们停留在枝间。',
      questionPrompt: '它们为什么总在珊瑚附近停留？',
      scienceActionId: 'knowledge.light-shallows.damselfish-group',
      questionActionId: 'contextualqa.light-shallows.damselfish-group',
      memoryActionId: 'memory.light-shallows.damselfish-group'
    },
    {
      targetId: 'light-shallows.caustics',
      targetKind: 'phenomenon',
      name: '水面折光',
      environment: '光之浅海 · 珊瑚礁表面',
      feature: '水面把移动的光纹，投到起伏的礁体上。',
      questionPrompt: '这些光纹为什么总在移动？',
      scienceActionId: 'knowledge.light-shallows.caustics',
      questionActionId: 'contextualqa.light-shallows.caustics',
      memoryActionId: 'memory.light-shallows.caustics'
    },
    {
      targetId: 'light-shallows.surface-current',
      targetKind: 'phenomenon',
      name: '表层水流',
      environment: '光之浅海 · 近水面',
      feature: '流动让微粒与海扇，朝着同一个方向摆动。',
      questionPrompt: '这股水流从哪里来？',
      scienceActionId: 'knowledge.light-shallows.surface-current',
      questionActionId: 'contextualqa.light-shallows.surface-current',
      memoryActionId: 'memory.light-shallows.surface-current'
    }
  ]
};
