import {
  SCIENCE_SHEET_VERSION,
  ScienceRecordCatalog
} from '../../domain/ScienceSheet';

/**
 * 资料只引用随包记录的来源；点击“出处”不会在运行时请求网络。每个可呈现
 * 观察卡均有对应科学条目，并保留编辑边界，避免把生命流当成野外数量记录。
 */
export const TWILIGHT_DRIFT_SCIENCE_RECORDS: ScienceRecordCatalog = {
  version: SCIENCE_SHEET_VERSION,
  sceneId: 'twilight-drift',
  records: [
    {
      version: SCIENCE_SHEET_VERSION,
      recordId: 'record.twilight-drift.glass-squid',
      actionId: 'knowledge.twilight-drift.glass-squid',
      sceneId: 'twilight-drift',
      targetId: 'twilight-drift.hero.glass-squid',
      contentId: 'species.cranchiidae',
      scientificName: 'Cranchiidae Prosch, 1849',
      typicalDepth: '海面至约 2,000m；许多成员以暮光／中层水体为主。',
      sourceId: 'source.mbari.glass-squid',
      sourceName: 'MBARI · Glass squid',
      sourceUrl: 'https://www.mbari.org/animal/glass-squid/',
      updatedAt: '2026-07-23',
      reviewStatus: 'internal-only',
      editorialContext: '暮光漂流是策展式中层画面；这些深度不表示当前对象的位置、大小或密度实测。'
    },
    {
      version: SCIENCE_SHEET_VERSION,
      recordId: 'record.twilight-drift.salp-chain',
      actionId: 'knowledge.twilight-drift.salp-chain',
      sceneId: 'twilight-drift',
      targetId: 'twilight-drift.stream.salp-chain',
      contentId: 'species.salpidae',
      scientificName: 'Salpidae',
      typicalDepth: '开放水体中的胶质被囊动物；可形成链状阶段。',
      sourceId: 'source.mbari.salp-context',
      sourceName: 'MBARI Deep-Sea Guide · Thaliacea / Salpida',
      sourceUrl: 'https://dsg.mbari.org/dsg/browsetree/concept/Thaliacea',
      updatedAt: '2026-07-23',
      reviewStatus: 'internal-only',
      editorialContext: '暮光漂流以策展的生命流表达换班感；画面不表示某地海樽链长或丰度实测。'
    },
    {
      version: SCIENCE_SHEET_VERSION,
      recordId: 'record.twilight-drift.hyperiid-drift',
      actionId: 'knowledge.twilight-drift.hyperiid-drift',
      sceneId: 'twilight-drift',
      targetId: 'twilight-drift.group.hyperiid-drift',
      contentId: 'species.hyperiidea',
      scientificName: 'Hyperiidea H. Milne Edwards, 1830',
      typicalDepth: '本条目仅保留分类身份，不把策展画面换算为单一物种或现场深度范围。',
      sourceId: 'source.worms.hyperiidea',
      sourceName: 'WoRMS · Hyperiidea',
      sourceUrl: 'https://www.marinespecies.org/aphia.php?p=taxdetails&id=1205',
      updatedAt: '2026-07-23',
      reviewStatus: 'internal-only',
      editorialContext: '暮光漂流以策展的透明端足类稀疏漂流构图；画面不表示单一物种、位置或密度实测。'
    }
  ]
};
