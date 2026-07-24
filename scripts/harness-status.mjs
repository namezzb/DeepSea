import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDirectory = path.dirname(fileURLToPath(import.meta.url));
const repositoryRoot = path.resolve(scriptDirectory, '..');
// Only the regression test may point this script at an isolated fixture.
const root = process.env.NODE_ENV === 'test' && process.env.DEEPSEA_HARNESS_TEST_ROOT
  ? path.resolve(process.env.DEEPSEA_HARNESS_TEST_ROOT)
  : repositoryRoot;
// Fixture data is isolated, but sourceRefs still describe real repository documents.
const sourceRoot = process.env.NODE_ENV === 'test' ? repositoryRoot : root;
const checkOnly = process.argv.includes('--check-only');
const allowedStatuses = new Set([
  'planned',
  'in_progress',
  'blocked',
  'implemented',
  'verified',
  'deferred',
]);
const allowedKinds = new Set([
  'product_feature',
  'technical_enabler',
  'spike',
  'release_gate',
]);
const allowedPriorities = new Set(['P0', 'P1', 'P2']);
const allowedVerificationStates = new Set(['not-run', 'partial', 'passed', 'failed']);

function fail(message) {
  console.error(`Harness 校验失败：${message}`);
  process.exit(1);
}

function read(relativePath) {
  const absolutePath = path.join(root, relativePath);
  if (!fs.existsSync(absolutePath)) {
    fail(`缺少 ${relativePath}`);
  }
  return fs.readFileSync(absolutePath, 'utf8');
}

function markedSection(markdown, startMarker, endMarker, sourceName) {
  const start = markdown.indexOf(startMarker);
  const end = markdown.indexOf(endMarker);
  if (start === -1 || end === -1 || end <= start) {
    fail(`${sourceName} 中缺少或包含无效的标记区块`);
  }

  return markdown
    .slice(start + startMarker.length, end)
    .trim();
}

let registry;
try {
  registry = JSON.parse(read('features.json'));
} catch (error) {
  fail(`features.json 不是有效的 JSON（${error.message}）`);
}

let registrySchema;
try {
  registrySchema = JSON.parse(read('features.schema.json'));
} catch (error) {
  fail(`features.schema.json 不是有效的 JSON（${error.message}）`);
}

if (registry.$schema !== './features.schema.json') {
  fail('features.json 的 $schema 必须指向 ./features.schema.json');
}

if (registry.schemaVersion !== 3 || registrySchema.properties?.schemaVersion?.const !== 3) {
  fail('features.json 与 features.schema.json 的 schemaVersion 必须同为 3');
}

if (!/^\d{4}-\d{2}-\d{2}$/.test(registry.updatedAt ?? '')) {
  fail('features.json 的 updatedAt 必须使用 YYYY-MM-DD');
}

if (!Array.isArray(registry.selectionPolicy?.readyDependencyStatuses) ||
    registry.selectionPolicy.readyDependencyStatuses.length === 0 ||
    registry.selectionPolicy.readyDependencyStatuses.some((status) => status !== 'verified')) {
  fail('selectionPolicy.readyDependencyStatuses 当前必须明确为 verified');
}
const implementedDependencyGate = registry.selectionPolicy?.developmentReadyImplementedDependency;
if (!implementedDependencyGate ||
    implementedDependencyGate.developmentReadinessState !== 'passed' ||
    implementedDependencyGate.visualReviewState !== 'queued') {
  fail('selectionPolicy 必须明确 implemented 依赖仅在非视觉验收通过且视觉评审已排队时可用');
}

for (const status of allowedStatuses) {
  if (typeof registry.statusDefinitions?.[status] !== 'string' ||
      registry.statusDefinitions[status].trim() === '') {
    fail(`statusDefinitions 缺少状态说明：${status}`);
  }
}

for (const kind of allowedKinds) {
  if (typeof registry.kindDefinitions?.[kind] !== 'string' ||
      registry.kindDefinitions[kind].trim() === '') {
    fail(`kindDefinitions 缺少类型说明：${kind}`);
  }
}

if (!Array.isArray(registry.definitionOfDone) || registry.definitionOfDone.length === 0) {
  fail('features.json 至少需要一条 definitionOfDone');
}
const definitionOfDoneIds = new Set();
for (const rule of registry.definitionOfDone) {
  if (!/^DOD-\d{3}$/.test(rule.id ?? '') || definitionOfDoneIds.has(rule.id) ||
      typeof rule.description !== 'string' || rule.description.trim() === '') {
    fail(`definitionOfDone 包含格式无效或重复的条目：${rule.id}`);
  }
  definitionOfDoneIds.add(rule.id);
}

if (!Array.isArray(registry.features) || registry.features.length === 0) {
  fail('features.json 至少必须包含一个功能');
}

const ids = new Set();
const orders = new Set();
for (const feature of registry.features) {
  const requiredTextFields = ['id', 'kind', 'area', 'title', 'description', 'priority', 'release'];
  for (const field of requiredTextFields) {
    if (typeof feature[field] !== 'string' || feature[field].trim() === '') {
      fail(`每个功能都必须包含非空文本字段 ${field}`);
    }
  }
  if (!/^F-\d{3}$/.test(feature.id)) {
    fail(`功能 id 格式无效：${feature.id}`);
  }
  if (ids.has(feature.id)) {
    fail(`功能 id 重复：${feature.id}`);
  }
  ids.add(feature.id);
  if (!Number.isInteger(feature.order) || feature.order < 1) {
    fail(`功能 ${feature.id} 的 order 必须为正整数`);
  }
  if (orders.has(feature.order)) {
    fail(`功能 order 重复：${feature.order}`);
  }
  orders.add(feature.order);
  if (!allowedKinds.has(feature.kind)) {
    fail(`功能 ${feature.id} 使用了不支持的 kind：${feature.kind}`);
  }
  if (!allowedPriorities.has(feature.priority)) {
    fail(`功能 ${feature.id} 使用了不支持的 priority：${feature.priority}`);
  }
  if (!allowedStatuses.has(feature.status)) {
    fail(`功能 ${feature.id} 使用了不支持的状态：${feature.status}`);
  }
  if (!Array.isArray(feature.dependsOn)) {
    fail(`功能 ${feature.id} 的 dependsOn 必须为数组`);
  }
  for (const field of ['scope', 'outOfScope']) {
    if (!Array.isArray(feature[field]) || feature[field].length === 0 ||
        feature[field].some((item) => typeof item !== 'string' || item.trim() === '')) {
      fail(`功能 ${feature.id} 的 ${field} 至少需要一条非空说明`);
    }
  }
  if (!Array.isArray(feature.sourceRefs) || feature.sourceRefs.length === 0) {
    fail(`功能 ${feature.id} 至少需要一个 sourceRefs 条目`);
  }
  for (const sourceRef of feature.sourceRefs) {
    if (typeof sourceRef.path !== 'string' || sourceRef.path.trim() === '' ||
        !Array.isArray(sourceRef.sections) || sourceRef.sections.length === 0 ||
        sourceRef.sections.some((section) => typeof section !== 'string' || section.trim() === '')) {
      fail(`功能 ${feature.id} 包含无效的 sourceRefs 条目`);
    }
    if (path.isAbsolute(sourceRef.path)) {
      fail(`功能 ${feature.id} 的来源文件必须使用仓库相对路径：${sourceRef.path}`);
    }
    const absoluteSourcePath = path.resolve(sourceRoot, sourceRef.path);
    if (!absoluteSourcePath.startsWith(`${sourceRoot}${path.sep}`) ||
        !fs.existsSync(absoluteSourcePath)) {
      fail(`功能 ${feature.id} 引用了不存在的来源文件：${sourceRef.path}`);
    }
  }
  if (!Array.isArray(feature.acceptanceScenarios) || feature.acceptanceScenarios.length === 0) {
    fail(`功能 ${feature.id} 至少需要一条 acceptanceScenarios`);
  }
  const acceptanceIds = new Set();
  for (const scenario of feature.acceptanceScenarios) {
    if (!/^AC-\d{2}$/.test(scenario.id ?? '') || acceptanceIds.has(scenario.id)) {
      fail(`功能 ${feature.id} 包含格式无效或重复的验收情境 id：${scenario.id}`);
    }
    acceptanceIds.add(scenario.id);
    for (const field of ['given', 'when', 'then']) {
      if (typeof scenario[field] !== 'string' || scenario[field].trim() === '') {
        fail(`功能 ${feature.id} 的验收情境 ${scenario.id} 缺少 ${field}`);
      }
    }
  }
  if (!feature.verification || !allowedVerificationStates.has(feature.verification.state) ||
      !Array.isArray(feature.verification.evidence) ||
      feature.verification.evidence.some((item) => typeof item !== 'string' || item.trim() === '')) {
    fail(`功能 ${feature.id} 需要有效的 verification`);
  }
  if (feature.verification.checkedAt !== null &&
      !/^\d{4}-\d{2}-\d{2}$/.test(feature.verification.checkedAt ?? '')) {
    fail(`功能 ${feature.id} 的 verification.checkedAt 必须为 null 或 YYYY-MM-DD`);
  }
  if (feature.status === 'verified' &&
      (feature.verification.state !== 'passed' || !feature.verification.checkedAt ||
       feature.verification.evidence.length === 0)) {
    fail(`功能 ${feature.id} 标为 verified 时必须具有 passed、checkedAt 和真实 evidence`);
  }
  if (feature.status !== 'verified' && feature.verification.state === 'passed') {
    fail(`功能 ${feature.id} 的 verification.state 为 passed 时状态必须为 verified`);
  }
  if (feature.verification.state === 'not-run' &&
      (feature.verification.checkedAt !== null || feature.verification.evidence.length !== 0)) {
    fail(`功能 ${feature.id} 未运行验证时不得预填 checkedAt 或 evidence`);
  }
  if (['partial', 'failed'].includes(feature.verification.state) &&
      (!feature.verification.checkedAt || feature.verification.evidence.length === 0)) {
    fail(`功能 ${feature.id} 的部分或失败验证必须记录 checkedAt 和 evidence`);
  }
  if (feature.developmentReadiness) {
    const readiness = feature.developmentReadiness;
    if (!['not-ready', 'partial', 'passed', 'failed'].includes(readiness.state) ||
        !Array.isArray(readiness.evidence) ||
        readiness.evidence.some((item) => typeof item !== 'string' || item.trim() === '') ||
        (readiness.checkedAt !== null && !/^\d{4}-\d{2}-\d{2}$/.test(readiness.checkedAt ?? ''))) {
      fail(`功能 ${feature.id} 的 developmentReadiness 无效`);
    }
    if (readiness.state === 'not-ready' && (readiness.checkedAt !== null || readiness.evidence.length !== 0)) {
      fail(`功能 ${feature.id} 尚未具备开发依赖资格时不得预填 developmentReadiness 证据`);
    }
    if (['partial', 'passed', 'failed'].includes(readiness.state) &&
        (!readiness.checkedAt || readiness.evidence.length === 0)) {
      fail(`功能 ${feature.id} 的 developmentReadiness.${readiness.state} 必须记录 checkedAt 和 evidence`);
    }
    if (readiness.state === 'passed' && !['implemented', 'verified'].includes(feature.status)) {
      fail(`功能 ${feature.id} 只有 implemented 或 verified 才能标为 developmentReadiness.passed`);
    }
  }
  if (feature.visualReview) {
    const review = feature.visualReview;
    if (!['not-ready', 'queued', 'approved', 'changes-requested'].includes(review.state) ||
        !Array.isArray(review.evidence) ||
        review.evidence.some((item) => typeof item !== 'string' || item.trim() === '') ||
        (review.batch !== null && (typeof review.batch !== 'string' || review.batch.trim() === '')) ||
        (review.queuedAt !== null && !/^\d{4}-\d{2}-\d{2}$/.test(review.queuedAt ?? ''))) {
      fail(`功能 ${feature.id} 的 visualReview 无效`);
    }
    if (review.state === 'not-ready' &&
        (review.batch !== null || review.queuedAt !== null || review.evidence.length !== 0)) {
      fail(`功能 ${feature.id} 尚未具备视觉验收材料时不得预填 visualReview`);
    }
    if (['queued', 'approved', 'changes-requested'].includes(review.state) &&
        (!review.batch || !review.queuedAt || review.evidence.length === 0)) {
      fail(`功能 ${feature.id} 的 visualReview.${review.state} 必须记录批次、排队日期和证据`);
    }
  }
  // deferred is a scheduling state, not an implicit product-scope rewrite.
  // A user may postpone a v1 feature to a later implementation phase while
  // preserving its release target; post-v1 items remain expressible via the
  // independent release field.
}

for (const feature of registry.features) {
  for (const dependency of feature.dependsOn ?? []) {
    if (!ids.has(dependency)) {
      fail(`功能 ${feature.id} 引用了不存在的依赖：${dependency}`);
    }
    if (dependency === feature.id) {
      fail(`功能 ${feature.id} 不能依赖自身`);
    }
    const dependencyFeature = registry.features.find((candidate) => candidate.id === dependency);
    if (dependencyFeature.order >= feature.order) {
      fail(`功能 ${feature.id} 的依赖 ${dependency} 必须具有更小的 order`);
    }
  }
}

for (const [legacyId, replacements] of Object.entries(registry.legacyIdMap ?? {})) {
  if (!/^F-\d{3}$/.test(legacyId) || !Array.isArray(replacements) || replacements.length === 0) {
    fail(`legacyIdMap 条目无效：${legacyId}`);
  }
  for (const replacement of replacements) {
    if (!ids.has(replacement)) {
      fail(`legacyIdMap 的 ${legacyId} 引用了不存在的新功能：${replacement}`);
    }
  }
}

const progress = read('progress.md');
const memory = read('memory.md');
const currentFocus = markedSection(
  progress,
  '<!-- harness:current-start -->',
  '<!-- harness:current-end -->',
  'progress.md',
);
const activeLessons = markedSection(
  memory,
  '<!-- harness:active-lessons-start -->',
  '<!-- harness:active-lessons-end -->',
  'memory.md',
);
const currentFeatureMatch = currentFocus.match(/^\-\s*当前功能：\s*`(F-\d{3})`/m);
if (!currentFeatureMatch) {
  fail('progress.md 的当前焦点必须按“当前功能：`F-xxx`”格式声明一个功能');
}

const currentFeatureId = currentFeatureMatch[1];
const currentFeature = registry.features.find((feature) => feature.id === currentFeatureId);
if (!currentFeature) {
  fail(`progress.md 的当前焦点声明了 features.json 中不存在的功能：${currentFeatureId}`);
}
const readyDependencyStatuses = new Set(registry.selectionPolicy.readyDependencyStatuses);
function isDependencyReady(dependencyFeature) {
  if (readyDependencyStatuses.has(dependencyFeature.status)) return true;
  return dependencyFeature.status === 'implemented' &&
    dependencyFeature.developmentReadiness?.state === implementedDependencyGate.developmentReadinessState &&
    dependencyFeature.visualReview?.state === implementedDependencyGate.visualReviewState;
}
const unreadyDependencies = currentFeature.dependsOn.filter((dependency) => {
  const dependencyFeature = registry.features.find((feature) => feature.id === dependency);
  return !isDependencyReady(dependencyFeature);
});
if (unreadyDependencies.length > 0) {
  fail(`progress.md 的当前功能 ${currentFeatureId} 仍有未就绪依赖：${unreadyDependencies.join(', ')}`);
}

if (checkOnly) {
  process.exit(0);
}

const counts = Object.fromEntries(
  [...allowedStatuses].map((status) => [
    status,
    registry.features.filter((feature) => feature.status === status).length,
  ]),
);

console.log('深境 harness 状态');
console.log(`功能注册表：${registry.features.length} 项`);
console.log(
  `planned=${counts.planned} in_progress=${counts.in_progress} blocked=${counts.blocked} ` +
    `implemented=${counts.implemented} verified=${counts.verified} deferred=${counts.deferred}`,
);
const statusDefinition = registry.statusDefinitions?.[currentFeature.status];
console.log('\n当前功能注册表状态');
console.log(
  `${currentFeature.id} = ${currentFeature.status} ` +
    `[${currentFeature.kind}] ${currentFeature.title}` +
    (typeof statusDefinition === 'string' ? `（${statusDefinition}）` : ''),
);
console.log('\n当前焦点');
console.log(currentFocus);
console.log('\n当前有效经验');
console.log(activeLessons);
