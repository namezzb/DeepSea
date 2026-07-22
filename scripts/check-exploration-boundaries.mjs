import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '..');
const featureRoots = ['exploration', 'journey', 'ecology', 'observation', 'knowledge'].map((feature) => ({
  feature,
  root: path.join(root, 'app/entry/src/main/ets/features', feature)
}));

function filesUnder(directory) {
  if (!fs.existsSync(directory)) return [];
  return fs.readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const entryPath = path.join(directory, entry.name);
    return entry.isDirectory() ? filesUnder(entryPath) : [entryPath];
  }).filter((entryPath) => entryPath.endsWith('.ets'));
}

function rejectImports(feature, featureRoot, layer, patterns) {
  for (const file of filesUnder(path.join(featureRoot, layer))) {
    const source = fs.readFileSync(file, 'utf8');
    for (const pattern of patterns) {
      if (pattern.test(source)) {
        throw new Error(`${feature}/${layer} 层越界依赖：${path.relative(root, file)} 命中 ${pattern}`);
      }
    }
  }
}

const importFrom = (modulePattern) => new RegExp(`import\\s+[\\s\\S]*?from\\s+['\"]${modulePattern}`, 'm');

for (const featureRoot of featureRoots) {
  rejectImports(featureRoot.feature, featureRoot.root, 'domain', [
    importFrom('@kit/'),
    importFrom('@ohos/'),
    importFrom('three'),
    importFrom('.*infrastructure/')
  ]);
  rejectImports(featureRoot.feature, featureRoot.root, 'application', [
    importFrom('@kit/'),
    importFrom('@ohos/'),
    importFrom('.*infrastructure/')
  ]);
}

console.log('exploration/journey/ecology/observation/knowledge DDD-lite 边界校验通过。');
