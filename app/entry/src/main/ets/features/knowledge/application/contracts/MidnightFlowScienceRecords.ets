import {
  SCIENCE_SHEET_VERSION,
  ScienceRecordCatalog
} from '../../domain/ScienceSheet';

/**
 * 资料只引用随包记录的来源；点击“出处”不会在运行时请求网络。主角使用的是
 * 真实骨骼 PBR GLB 的策展化头足类轮廓，不能被标成某一未经建模核对的物种。
 */
export const MIDNIGHT_FLOW_SCIENCE_RECORDS: ScienceRecordCatalog = {
  version: SCIENCE_SHEET_VERSION,
  sceneId: 'midnight-flow',
  records: [
    {
      version: SCIENCE_SHEET_VERSION,
      recordId: 'record.midnight-flow.deepwater-cephalopod',
      actionId: 'knowledge.midnight-flow.deepwater-cephalopod',
      sceneId: 'midnight-flow',
      targetId: 'midnight-flow.hero.deepwater-cephalopod',
      contentId: 'species.vampyroteuthis-infernalis',
      scientificName: 'Vampyroteuthis infernalis Chun, 1903 · reference context',
      typicalDepth: 'MBARI 资料页列为约 600–900m 的中层／低氧水体；本卡不把画面 GLB 认定为该物种。',
      sourceId: 'source.mbari.vampire-squid',
      sourceName: 'MBARI · Vampire squid',
      sourceUrl: 'https://www.mbari.org/animal/vampire-squid/',
      updatedAt: '2026-07-23',
      reviewStatus: 'internal-only',
      editorialContext: '午夜流域的“深水头足类剪影”是策展化 PBR 轮廓，不表示 Vampyroteuthis 的外形、位置、深度或行为实测。'
    },
    {
      version: SCIENCE_SHEET_VERSION,
      recordId: 'record.midnight-flow.luminous-drift',
      actionId: 'knowledge.midnight-flow.luminous-drift',
      sceneId: 'midnight-flow',
      targetId: 'midnight-flow.group.luminous-drift',
      contentId: 'phenomenon.deep-sea-bioluminescence',
      scientificName: 'Deep-sea bioluminescence · ecosystem reference',
      typicalDepth: 'MBARI 记录显示水柱中的生物发光可从海面延伸至约 4,000m；不是每个个体都会持续发光。',
      sourceId: 'source.mbari.bioluminescence-project',
      sourceName: 'MBARI · Bioluminescence and Fluorescence',
      sourceUrl: 'https://www.mbari.org/project/bioluminescence-and-fluorescence/',
      updatedAt: '2026-07-23',
      reviewStatus: 'internal-only',
      editorialContext: '发光漂流层以策展的分层节奏表达近黑水体；画面不表示某一地点的物种组成、闪光频率或丰度实测。'
    }
  ]
};
