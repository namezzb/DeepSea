import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDirectory = path.dirname(fileURLToPath(import.meta.url));
export const repositoryRoot = path.resolve(scriptDirectory, '..');
export const defaultRegistryPath = path.join(repositoryRoot, 'content/registry/shallows-content-registry.json');
export const defaultAssetRoot = path.join(repositoryRoot, 'app/web/arkweb-g1/public/assets');

const stableIdPattern = /^[a-z][a-z0-9.-]{2,127}$/;
const datePattern = /^\d{4}-\d{2}-\d{2}$/;
const reviewStatuses = new Set(['approved-for-release', 'internal-only', 'pending-release-review']);
const rightStates = new Set(['allowed', 'prohibited', 'unknown']);
const assetTypes = new Set(['model', 'texture', 'image', 'sound', 'animation']);
const taxonRanks = new Set(['species', 'genus', 'family', 'suborder']);
const contentExtensions = new Set(['.glb', '.webp', '.png', '.ktx2']);

function issue(code, subject, detail) {
  return { code, subject, detail };
}

function isPlainObject(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function requireText(value, code, subject, label, issues) {
  if (typeof value !== 'string' || value.trim() === '') {
    issues.push(issue(code, subject, `${label} 必填`));
    return false;
  }
  return true;
}

function requireStableId(value, code, subject, label, issues) {
  if (!requireText(value, code, subject, label, issues)) return false;
  if (!stableIdPattern.test(value)) {
    issues.push(issue(code, subject, `${label} 必须是稳定 ID：${value}`));
    return false;
  }
  return true;
}

function isDate(value) {
  return typeof value === 'string' && datePattern.test(value);
}

function listContentFiles(assetRoot) {
  const files = [];
  const walk = (directory) => {
    for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
      const absolute = path.join(directory, entry.name);
      if (entry.isDirectory()) {
        walk(absolute);
      } else if (contentExtensions.has(path.extname(entry.name).toLowerCase())) {
        files.push(path.relative(assetRoot, absolute).split(path.sep).join('/'));
      }
    }
  };
  walk(assetRoot);
  return files.sort();
}

export function readRegistry(registryPath = defaultRegistryPath) {
  return JSON.parse(fs.readFileSync(registryPath, 'utf8'));
}

export function validateRegistry(registry, options = {}) {
  const issues = [];
  const assetRoot = options.assetRoot === undefined ? defaultAssetRoot : options.assetRoot;
  if (!isPlainObject(registry)) return [issue('registry-invalid', 'registry', '根节点必须是对象')];
  if (registry.$schema !== './schema.json') issues.push(issue('registry-schema-invalid', 'registry', '$schema 必须指向 ./schema.json'));
  if (registry.schemaVersion !== 1) issues.push(issue('schema-version-invalid', 'registry', 'schemaVersion 必须为 1'));
  requireStableId(registry.registryId, 'registry-id-invalid', 'registry', 'registryId', issues);
  requireText(registry.contentVersion, 'registry-version-missing', 'registry', 'contentVersion', issues);
  if (!isDate(registry.updatedAt)) issues.push(issue('registry-updated-at-invalid', 'registry', 'updatedAt 必须是 YYYY-MM-DD'));

  if (!Array.isArray(registry.sources) || registry.sources.length === 0) {
    issues.push(issue('sources-missing', 'registry', 'sources 至少需要一条来源记录'));
  }
  const sourceIds = new Set();
  for (const source of registry.sources ?? []) {
    const subject = source?.id ?? 'source.unknown';
    if (!isPlainObject(source)) {
      issues.push(issue('source-invalid', subject, '来源必须是对象'));
      continue;
    }
    const validId = requireStableId(source.id, 'source-id-invalid', subject, 'source.id', issues);
    if (validId && sourceIds.has(source.id)) issues.push(issue('source-id-duplicate', subject, `重复来源 ID：${source.id}`));
    if (validId) sourceIds.add(source.id);
    requireText(source.kind, 'source-kind-missing', subject, 'source.kind', issues);
    requireText(source.title, 'source-title-missing', subject, 'source.title', issues);
    if (!requireText(source.url ?? source.repositoryPath, 'source-locator-missing', subject, 'source.url 或 source.repositoryPath', issues)) {
      continue;
    }
    if (!isDate(source.accessedAt)) issues.push(issue('source-accessed-at-invalid', subject, 'accessedAt 必须是 YYYY-MM-DD'));
    if (typeof source.authoritative !== 'boolean') issues.push(issue('source-authority-missing', subject, 'authoritative 必须是 boolean'));
    if (source.runtimeDependency !== false) issues.push(issue('runtime-source-forbidden', subject, 'F-006 内容来源不得成为运行时依赖'));
  }

  if (!Array.isArray(registry.species) || registry.species.length === 0) {
    issues.push(issue('species-missing', 'registry', 'species 至少需要一条物种记录'));
  }
  const speciesIds = new Set();
  const speciesById = new Map();
  for (const species of registry.species ?? []) {
    const subject = species?.id ?? 'species.unknown';
    if (!isPlainObject(species)) {
      issues.push(issue('species-invalid', subject, '物种必须是对象'));
      continue;
    }
    const validId = requireStableId(species.id, 'species-id-invalid', subject, 'species.id', issues);
    if (validId && speciesIds.has(species.id)) issues.push(issue('species-id-duplicate', subject, `重复物种 ID：${species.id}`));
    if (validId) {
      speciesIds.add(species.id);
      speciesById.set(species.id, species);
    }
    requireText(species.scientificName, 'scientific-name-missing', subject, 'scientificName', issues);
    const hasTaxonRank = requireText(species.taxonRank, 'taxon-rank-missing', subject, 'taxonRank', issues);
    if (hasTaxonRank && !taxonRanks.has(species.taxonRank)) {
      issues.push(issue('taxon-rank-invalid', subject, `不支持的 taxonRank：${species.taxonRank}`));
    }
    const authority = species.authorityTaxon;
    if (!isPlainObject(authority)) {
      issues.push(issue('authority-taxon-missing', subject, 'authorityTaxon 必填'));
    } else {
      if (!sourceIds.has(authority.sourceId)) issues.push(issue('authority-source-invalid', subject, `authorityTaxon.sourceId 不存在：${authority.sourceId}`));
      requireText(authority.identifier, 'authority-identifier-missing', subject, 'authorityTaxon.identifier', issues);
      if (typeof authority.verified !== 'boolean') issues.push(issue('authority-verified-missing', subject, 'authorityTaxon.verified 必须是 boolean'));
    }
    const chineseName = species.chineseName;
    if (!isPlainObject(chineseName)) {
      issues.push(issue('chinese-name-missing', subject, 'chineseName 必填'));
    } else {
      requireText(chineseName.value, 'chinese-name-value-missing', subject, 'chineseName.value', issues);
      if (!sourceIds.has(chineseName.sourceId)) issues.push(issue('chinese-name-source-invalid', subject, `chineseName.sourceId 不存在：${chineseName.sourceId}`));
      if (typeof chineseName.verified !== 'boolean') issues.push(issue('chinese-name-verified-missing', subject, 'chineseName.verified 必须是 boolean'));
    }
    if (!Array.isArray(species.facts) || species.facts.length === 0) {
      issues.push(issue('facts-missing', subject, '至少需要一条可追溯事实'));
    }
    for (const fact of species.facts ?? []) {
      const factSubject = `${subject}.fact.${fact?.id ?? 'unknown'}`;
      requireStableId(fact?.id, 'fact-id-invalid', factSubject, 'fact.id', issues);
      requireText(fact?.field, 'fact-field-missing', factSubject, 'fact.field', issues);
      requireText(fact?.value, 'fact-value-missing', factSubject, 'fact.value', issues);
      if (!Array.isArray(fact?.sourceIds) || fact.sourceIds.length === 0) {
        issues.push(issue('fact-sources-missing', factSubject, 'fact.sourceIds 至少需要一条来源'));
      } else {
        for (const sourceId of fact.sourceIds) {
          if (!sourceIds.has(sourceId)) issues.push(issue('fact-source-invalid', factSubject, `事实来源不存在：${sourceId}`));
        }
      }
    }
    requireText(species.contentVersion, 'species-version-missing', subject, 'contentVersion', issues);
    if (!isDate(species.acquiredAt)) issues.push(issue('species-acquired-at-invalid', subject, 'acquiredAt 必须是 YYYY-MM-DD'));
    validateReview(species.review, subject, issues);
  }

  if (!Array.isArray(registry.assets) || registry.assets.length === 0) {
    issues.push(issue('assets-missing', 'registry', 'assets 至少需要一条资产记录'));
  }
  const assetIds = new Set();
  const assetById = new Map();
  const packagePathOwners = new Map();
  for (const asset of registry.assets ?? []) {
    const subject = asset?.id ?? 'asset.unknown';
    if (!isPlainObject(asset)) {
      issues.push(issue('asset-invalid', subject, '资产必须是对象'));
      continue;
    }
    const validId = requireStableId(asset.id, 'asset-id-invalid', subject, 'asset.id', issues);
    if (validId && assetIds.has(asset.id)) issues.push(issue('asset-id-duplicate', subject, `重复资产 ID：${asset.id}`));
    if (validId) {
      assetIds.add(asset.id);
      assetById.set(asset.id, asset);
    }
    if (!Array.isArray(asset.assetTypes) || asset.assetTypes.length === 0) {
      issues.push(issue('asset-types-missing', subject, 'assetTypes 至少需要一项'));
    } else {
      for (const assetType of asset.assetTypes) {
        if (!assetTypes.has(assetType)) issues.push(issue('asset-type-invalid', subject, `不支持的 assetType：${assetType}`));
      }
    }
    if (!Array.isArray(asset.packagePaths) || asset.packagePaths.length === 0) {
      issues.push(issue('asset-paths-missing', subject, 'packagePaths 至少需要一条随包路径'));
    } else {
      for (const packagePath of asset.packagePaths) {
        if (typeof packagePath !== 'string' || packagePath.trim() === '' || packagePath.startsWith('/') || packagePath.includes('..')) {
          issues.push(issue('asset-path-invalid', subject, `非法随包路径：${packagePath}`));
          continue;
        }
        if (packagePathOwners.has(packagePath)) {
          issues.push(issue('asset-path-duplicate', subject, `随包路径重复登记：${packagePath} 已属于 ${packagePathOwners.get(packagePath)}`));
        } else {
          packagePathOwners.set(packagePath, asset.id);
        }
      }
    }
    if (asset.subjectSpeciesId !== undefined && !speciesIds.has(asset.subjectSpeciesId)) {
      issues.push(issue('asset-species-invalid', subject, `subjectSpeciesId 不存在：${asset.subjectSpeciesId}`));
    }
    if (!sourceIds.has(asset.originSourceId)) issues.push(issue('asset-source-invalid', subject, `originSourceId 不存在：${asset.originSourceId}`));
    requireText(asset.author, 'asset-author-missing', subject, 'author', issues);
    requireText(asset.license, 'asset-license-missing', subject, 'license', issues);
    if (!isPlainObject(asset.rights)) {
      issues.push(issue('asset-rights-missing', subject, 'rights 必填'));
    } else {
      for (const right of ['commercialUse', 'modification', 'redistribution']) {
        if (!rightStates.has(asset.rights[right])) issues.push(issue('asset-right-invalid', subject, `rights.${right} 必须为 allowed、prohibited 或 unknown`));
      }
    }
    if (!isDate(asset.acquiredAt)) issues.push(issue('asset-acquired-at-invalid', subject, 'acquiredAt 必须是 YYYY-MM-DD'));
    requireText(asset.contentVersion, 'asset-version-missing', subject, 'contentVersion', issues);
    requireText(asset.derivation, 'asset-derivation-missing', subject, 'derivation', issues);
    validateReview(asset.review, subject, issues);
  }

  if (!Array.isArray(registry.releaseProfiles) || registry.releaseProfiles.length === 0) {
    issues.push(issue('release-profiles-missing', 'registry', 'releaseProfiles 至少需要一条配置'));
  }
  const profileIds = new Set();
  for (const profile of registry.releaseProfiles ?? []) {
    const subject = profile?.id ?? 'profile.unknown';
    const validId = requireStableId(profile?.id, 'profile-id-invalid', subject, 'profile.id', issues);
    if (validId && profileIds.has(profile.id)) issues.push(issue('profile-id-duplicate', subject, `重复 profile ID：${profile.id}`));
    if (validId) profileIds.add(profile.id);
    if (!Array.isArray(profile?.assetIds) || profile.assetIds.length === 0) {
      issues.push(issue('profile-assets-missing', subject, 'profile.assetIds 至少需要一条资产'));
    } else {
      for (const assetId of profile.assetIds) {
        if (!assetIds.has(assetId)) issues.push(issue('profile-asset-invalid', subject, `profile 引用了不存在的资产：${assetId}`));
      }
    }
  }

  if (assetRoot !== null) {
    if (!fs.existsSync(assetRoot)) {
      issues.push(issue('asset-root-missing', 'registry', `随包资产根目录不存在：${assetRoot}`));
    } else {
      for (const packagePath of packagePathOwners.keys()) {
        if (!fs.existsSync(path.join(assetRoot, packagePath))) {
          issues.push(issue('package-file-missing', `path.${packagePath}`, '登记的随包文件不存在'));
        }
      }
      for (const packagePath of listContentFiles(assetRoot)) {
        if (!packagePathOwners.has(packagePath)) {
          issues.push(issue('package-file-unregistered', `path.${packagePath}`, '随包内容文件尚未登记'));
        }
      }
    }
  }
  return issues;
}

function validateReview(review, subject, issues) {
  if (!isPlainObject(review) || !reviewStatuses.has(review.status)) {
    issues.push(issue('review-status-invalid', subject, 'review.status 必须为 approved-for-release、internal-only 或 pending-release-review'));
    return;
  }
  if (!isDate(review.reviewedAt)) issues.push(issue('reviewed-at-invalid', subject, 'review.reviewedAt 必须是 YYYY-MM-DD'));
  requireText(review.reviewer, 'reviewer-missing', subject, 'review.reviewer', issues);
}

export function evaluateReleaseEligibility(registry, profileId) {
  const issues = [];
  const profile = (registry.releaseProfiles ?? []).find((candidate) => candidate.id === profileId);
  if (!profile) return [issue('profile-not-found', `profile.${profileId}`, '找不到指定的发布配置')];
  const sourceById = new Map((registry.sources ?? []).map((source) => [source.id, source]));
  const speciesById = new Map((registry.species ?? []).map((species) => [species.id, species]));
  const assetById = new Map((registry.assets ?? []).map((asset) => [asset.id, asset]));
  for (const assetId of profile.assetIds ?? []) {
    const asset = assetById.get(assetId);
    if (!asset) continue;
    const subject = asset.id;
    if (asset.license === 'unknown') issues.push(issue('license-unknown', subject, '许可证未知，不能进入发布构建'));
    if (asset.rights?.commercialUse !== 'allowed') issues.push(issue('commercial-use-not-allowed', subject, `商业使用权为 ${asset.rights?.commercialUse ?? 'missing'}`));
    if (asset.rights?.modification !== 'allowed') issues.push(issue('modification-not-allowed', subject, `修改权为 ${asset.rights?.modification ?? 'missing'}`));
    if (asset.rights?.redistribution !== 'allowed') issues.push(issue('redistribution-not-allowed', subject, `再分发权为 ${asset.rights?.redistribution ?? 'missing'}`));
    if (asset.review?.status !== 'approved-for-release') issues.push(issue('asset-review-not-approved', subject, `审核状态为 ${asset.review?.status ?? 'missing'}`));
    if (asset.subjectSpeciesId) {
      const species = speciesById.get(asset.subjectSpeciesId);
      const speciesSubject = asset.subjectSpeciesId;
      if (!species) {
        issues.push(issue('species-not-found', subject, `关联物种不存在：${asset.subjectSpeciesId}`));
        continue;
      }
      if (species.review?.status !== 'approved-for-release') issues.push(issue('species-review-not-approved', speciesSubject, `审核状态为 ${species.review?.status ?? 'missing'}`));
      if (species.authorityTaxon?.verified !== true) issues.push(issue('authority-taxon-not-verified', speciesSubject, '权威分类标识未完成审核'));
      if (species.chineseName?.verified !== true) issues.push(issue('chinese-name-not-verified', speciesSubject, '中文名来源未完成审核'));
      for (const fact of species.facts ?? []) {
        const hasAuthoritativeSource = (fact.sourceIds ?? []).some((sourceId) => sourceById.get(sourceId)?.authoritative === true);
        if (!hasAuthoritativeSource) issues.push(issue('fact-source-not-authoritative', `${speciesSubject}.fact.${fact.id}`, '事实没有权威来源'));
      }
    }
  }
  return issues;
}

export function formatIssues(issues) {
  return issues.map((entry) => `- [${entry.code}] ${entry.subject}: ${entry.detail}`).join('\n');
}

function parseArguments(argv) {
  const options = { registryPath: defaultRegistryPath, target: 'internal', profileId: 'internal-g1-prototype' };
  for (let index = 0; index < argv.length; index += 1) {
    const argument = argv[index];
    if (argument === '--registry') options.registryPath = path.resolve(argv[++index] ?? '');
    else if (argument === '--target') options.target = argv[++index] ?? '';
    else if (argument === '--profile') options.profileId = argv[++index] ?? '';
    else if (argument === '--release') options.target = 'release';
    else if (argument === '--help') {
      console.log('用法：node scripts/verify-content-registry.mjs [--registry <path>] [--target internal|release] [--profile <id>]');
      process.exit(0);
    } else {
      throw new Error(`不支持的参数：${argument}`);
    }
  }
  if (!['internal', 'release'].includes(options.target)) throw new Error(`不支持的 target：${options.target}`);
  return options;
}

function main() {
  const options = parseArguments(process.argv.slice(2));
  const registry = readRegistry(options.registryPath);
  const structuralIssues = validateRegistry(registry);
  if (structuralIssues.length > 0) {
    console.error(`内容登记校验失败（${structuralIssues.length} 项）：\n${formatIssues(structuralIssues)}`);
    process.exit(1);
  }
  if (options.target === 'release') {
    const releaseIssues = evaluateReleaseEligibility(registry, options.profileId);
    if (releaseIssues.length > 0) {
      console.error(`内容发布资格校验失败（${releaseIssues.length} 项）：\n${formatIssues(releaseIssues)}`);
      process.exit(1);
    }
    console.log(`内容发布资格校验通过：${options.profileId}`);
    return;
  }
  const packageFileCount = new Set(registry.assets.flatMap((asset) => asset.packagePaths)).size;
  console.log(`内容登记内部构建校验通过：${registry.species.length} 个分类记录，${registry.assets.length} 个资产记录，${packageFileCount} 个随包内容文件。`);
}

const invokedAsCli = process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (invokedAsCli) main();
