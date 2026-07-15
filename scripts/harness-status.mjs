import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDirectory = path.dirname(fileURLToPath(import.meta.url));
const repositoryRoot = path.resolve(scriptDirectory, '..');
// Only the regression test may point this script at an isolated fixture.
const root = process.env.NODE_ENV === 'test' && process.env.DEEPSEA_HARNESS_TEST_ROOT
  ? path.resolve(process.env.DEEPSEA_HARNESS_TEST_ROOT)
  : repositoryRoot;
const checkOnly = process.argv.includes('--check-only');
const allowedStatuses = new Set([
  'planned',
  'in_progress',
  'blocked',
  'implemented',
  'verified',
  'deferred',
]);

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

if (registry.schemaVersion !== 1) {
  fail('features.json 的 schemaVersion 必须为 1');
}

if (!Array.isArray(registry.features) || registry.features.length === 0) {
  fail('features.json 至少必须包含一个功能');
}

const ids = new Set();
for (const feature of registry.features) {
  if (!feature.id || !feature.title || !feature.priority || !feature.release) {
    fail('每个功能都必须包含 id、title、priority 和 release');
  }
  if (ids.has(feature.id)) {
    fail(`功能 id 重复：${feature.id}`);
  }
  ids.add(feature.id);
  if (!allowedStatuses.has(feature.status)) {
    fail(`功能 ${feature.id} 使用了不支持的状态：${feature.status}`);
  }
  if (!Array.isArray(feature.acceptance) || feature.acceptance.length === 0) {
    fail(`功能 ${feature.id} 至少需要一条验收条件`);
  }
  if (!feature.verification || !feature.verification.state) {
    fail(`功能 ${feature.id} 需要 verification.state`);
  }
}

for (const feature of registry.features) {
  for (const dependency of feature.dependsOn ?? []) {
    if (!ids.has(dependency)) {
      fail(`功能 ${feature.id} 引用了不存在的依赖：${dependency}`);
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
  `${currentFeature.id} = ${currentFeature.status}` +
    (typeof statusDefinition === 'string' ? `（${statusDefinition}）` : ''),
);
console.log('\n当前焦点');
console.log(currentFocus);
console.log('\n当前有效经验');
console.log(activeLessons);
