import {
  SCIENCE_SHEET_VERSION,
  ScienceRecordCatalog
} from '../../domain/ScienceSheet';

/**
 * 随包的 F-042 科学记录。它与 F-006 的 content registry 使用相同 contentId、
 * fact/source stable ID；渲染器绝不在运行时抓取外部网站。
 */
export const LIGHT_SHALLOWS_SCIENCE_RECORDS: ScienceRecordCatalog = {
  version: SCIENCE_SHEET_VERSION,
  sceneId: 'light-shallows',
  records: [
    {
      version: SCIENCE_SHEET_VERSION,
      recordId: 'record.light-shallows.caribbean-reef-shark',
      actionId: 'knowledge.light-shallows.caribbean-reef-shark',
      sceneId: 'light-shallows',
      targetId: 'light-shallows.hero.caribbean-reef-shark',
      contentId: 'species.carcharhinus-perezi',
      scientificName: 'Carcharhinus perezi (Poey, 1876)',
      typicalDepth: '通常 1–35 m；汇编记录范围 1–65 m。',
      sourceId: 'source.fishbase.carcharhinus-perezi-depth',
      sourceName: 'FishBase · Caribbean reef shark depth summary',
      sourceUrl: 'https://www.fishbase.se/summary/Carcharhinus-perezi.html',
      updatedAt: '2026-07-22',
      reviewStatus: 'internal-only',
      editorialContext: '光之浅海是策展式生态画面；这些深度不表示当前画面或生物密度的实测。'
    }
  ]
};
