import { evaluateReleaseEligibility, readRegistry, validateRegistry } from './verify-content-registry.mjs';

function fail(message) {
  throw new Error(`内容登记回归测试失败：${message}`);
}

function expectNoIssues(issues, label) {
  if (issues.length > 0) fail(`${label} 应通过，实际为 ${issues.map((entry) => entry.code).join(', ')}`);
}

function expectIssue(issues, code, subject) {
  if (!issues.some((entry) => entry.code === code && entry.subject === subject)) {
    fail(`${subject} 未得到预期错误 ${code}，实际为 ${issues.map((entry) => `${entry.subject}:${entry.code}`).join(', ')}`);
  }
}

function fixtureRegistry() {
  return {
    $schema: './schema.json',
    schemaVersion: 1,
    registryId: 'fixture.content-registry',
    contentVersion: '1',
    updatedAt: '2026-07-22',
    sources: [
      {
        id: 'source.fixture-authority',
        kind: 'taxonomy-authority',
        title: 'Fixture authority',
        url: 'https://example.test/taxonomy',
        accessedAt: '2026-07-22',
        authoritative: true,
        runtimeDependency: false
      }
    ],
    species: [
      {
        id: 'species.fixture-fish',
        scientificName: 'Fixture ichthys',
        taxonRank: 'species',
        authorityTaxon: { sourceId: 'source.fixture-authority', identifier: 'fixture:1', verified: true },
        chineseName: { value: '示例鱼', sourceId: 'source.fixture-authority', verified: true },
        facts: [
          { id: 'fact.fixture-fish.identity', field: 'identity', value: 'Fixture ichthys', sourceIds: ['source.fixture-authority'] }
        ],
        contentVersion: '1',
        acquiredAt: '2026-07-22',
        review: { status: 'approved-for-release', reviewedAt: '2026-07-22', reviewer: 'test' }
      }
    ],
    assets: ['model', 'texture', 'sound', 'animation'].map((assetType) => ({
      id: `asset.fixture-${assetType}`,
      assetTypes: [assetType],
      packagePaths: [`fixture/${assetType}.bin`],
      subjectSpeciesId: 'species.fixture-fish',
      originSourceId: 'source.fixture-authority',
      author: 'Fixture author',
      license: 'CC0-1.0',
      rights: { commercialUse: 'allowed', modification: 'allowed', redistribution: 'allowed' },
      acquiredAt: '2026-07-22',
      contentVersion: '1',
      derivation: 'Fixture original asset.',
      review: { status: 'approved-for-release', reviewedAt: '2026-07-22', reviewer: 'test' }
    })),
    releaseProfiles: [
      {
        id: 'fixture-release',
        assetIds: ['asset.fixture-model', 'asset.fixture-texture', 'asset.fixture-sound', 'asset.fixture-animation']
      }
    ]
  };
}

function testAcceptedCompleteFixture() {
  const registry = fixtureRegistry();
  const types = new Set(registry.assets.flatMap((asset) => asset.assetTypes));
  for (const expected of ['model', 'texture', 'sound', 'animation']) {
    if (!types.has(expected)) fail(`完整重点物种 fixture 缺少 ${expected}`);
  }
  expectNoIssues(validateRegistry(registry, { assetRoot: null }), '含模型、纹理、声音和动画的完整记录');
  expectNoIssues(evaluateReleaseEligibility(registry, 'fixture-release'), '完整记录的发布资格');
}

function testRequiredFieldsAndRights() {
  const missingLicense = fixtureRegistry();
  missingLicense.assets[1].license = '';
  expectIssue(validateRegistry(missingLicense, { assetRoot: null }), 'asset-license-missing', 'asset.fixture-texture');

  const nonCommercial = fixtureRegistry();
  nonCommercial.assets[0].rights.commercialUse = 'prohibited';
  expectIssue(evaluateReleaseEligibility(nonCommercial, 'fixture-release'), 'commercial-use-not-allowed', 'asset.fixture-model');

  const noModification = fixtureRegistry();
  noModification.assets[1].rights.modification = 'prohibited';
  expectIssue(evaluateReleaseEligibility(noModification, 'fixture-release'), 'modification-not-allowed', 'asset.fixture-texture');

  const unknownLicense = fixtureRegistry();
  unknownLicense.assets[2].license = 'unknown';
  expectIssue(evaluateReleaseEligibility(unknownLicense, 'fixture-release'), 'license-unknown', 'asset.fixture-sound');

  const noRedistribution = fixtureRegistry();
  noRedistribution.assets[3].rights.redistribution = 'prohibited';
  expectIssue(evaluateReleaseEligibility(noRedistribution, 'fixture-release'), 'redistribution-not-allowed', 'asset.fixture-animation');
}

function testCurrentRegistry() {
  const registry = readRegistry();
  expectNoIssues(validateRegistry(registry), '当前浅海内容登记的内部构建校验');
  const currentReleaseIssues = evaluateReleaseEligibility(registry, 'current-release-readiness-audit');
  expectIssue(
    currentReleaseIssues,
    'commercial-use-not-allowed',
    'asset.species.carcharhinus-perezi.caribbean-reef-shark'
  );
  expectIssue(
    currentReleaseIssues,
    'redistribution-not-allowed',
    'asset.species.carcharhinus-perezi.caribbean-reef-shark'
  );
}

testAcceptedCompleteFixture();
testRequiredFieldsAndRights();
testCurrentRegistry();
console.log('内容登记回归测试通过：完整记录可发布，缺字段与 NC/禁止修改/未知许可/禁止再分发均被精确拒绝。');
