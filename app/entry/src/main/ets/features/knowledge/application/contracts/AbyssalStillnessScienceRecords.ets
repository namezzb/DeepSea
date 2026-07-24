import {
  SCIENCE_SHEET_VERSION,
  ScienceRecordCatalog
} from '../../domain/ScienceSheet';

/** 出处只供离线展示与追溯；运行时不请求外部网站。 */
export const ABYSSAL_STILLNESS_SCIENCE_RECORDS: ScienceRecordCatalog = {
  version: SCIENCE_SHEET_VERSION,
  sceneId: 'abyssal-stillness',
  records: [
    {
      version: SCIENCE_SHEET_VERSION,
      recordId: 'record.abyssal-stillness.abyssal-shark-silhouette',
      actionId: 'knowledge.abyssal-stillness.abyssal-shark-silhouette',
      sceneId: 'abyssal-stillness',
      targetId: 'abyssal-stillness.hero.abyssal-shark-silhouette',
      contentId: 'phenomenon.abyssal-shark-silhouette-editorial-reference',
      scientificName: 'Abyssal shark silhouette · editorial reference',
      typicalDepth: '深海软骨鱼的可见形态与深度范围因物种而异；本卡不把当前 PBR GLB 认定为某一物种或现场观察。',
      sourceId: 'source.noaa.abyssal-plain',
      sourceName: 'NOAA Ocean Exploration · Ocean floor features',
      sourceUrl: 'https://prod-01-alb-www-noaa.woc.noaa.gov/education/resource-collections/ocean-coasts/ocean-floor-features',
      updatedAt: '2026-07-23',
      reviewStatus: 'internal-only',
      editorialContext: '“深渊鲨形剪影”复用已登记的骨骼 PBR GLB 作为策展化轮廓，不表示真实物种的外形、位置、深度或行为实测。'
    },
    {
      version: SCIENCE_SHEET_VERSION,
      recordId: 'record.abyssal-stillness.pressure-ridge',
      actionId: 'knowledge.abyssal-stillness.pressure-ridge',
      sceneId: 'abyssal-stillness',
      targetId: 'abyssal-stillness.pressure-ridge',
      contentId: 'phenomenon.abyssal-seafloor-reference',
      scientificName: 'Abyssal seafloor · ecosystem reference',
      typicalDepth: '本观察域以 4,000–6,000m 的产品科学参考表达海底尺度；地形网格不表示某一经纬度、测深数据或现场比例。',
      sourceId: 'source.noaa.abyssal-plain',
      sourceName: 'NOAA Ocean Exploration · Ocean floor features',
      sourceUrl: 'https://prod-01-alb-www-noaa.woc.noaa.gov/education/resource-collections/ocean-coasts/ocean-floor-features',
      updatedAt: '2026-07-23',
      reviewStatus: 'internal-only',
      editorialContext: '“压力脊地形”是用程序化三维地形、慢粒子和构图建立深、远、静的策展表达，不表示实际海底的连续扫描。'
    }
  ]
};
