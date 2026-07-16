import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '..');
const features = JSON.parse(fs.readFileSync(path.join(root, 'features.json'), 'utf8'));
const manifest = JSON.parse(fs.readFileSync(path.join(root, 'tests/manifest.json'), 'utf8'));
const knownFeatures = new Set(features.features.map((feature) => feature.id));
const pageSource = fs.readFileSync(path.join(root, 'app/entry/src/main/ets/pages/Index.ets'), 'utf8');

if (manifest.schemaVersion !== 1 || typeof manifest.features !== 'object') {
  throw new Error('tests/manifest.json 的 schemaVersion 或 features 无效。');
}
if (!manifest.features[manifest.defaultFeature]) {
  throw new Error(`默认测试功能不存在：${manifest.defaultFeature}`);
}

for (const [featureId, config] of Object.entries(manifest.features)) {
  if (!knownFeatures.has(featureId)) throw new Error(`测试清单引用了不存在的功能：${featureId}`);
  if (!Array.isArray(config.suites) || config.suites.length === 0) throw new Error(`${featureId} 未声明测试套件。`);
  for (const entry of [config.unitEntry, config.deviceEntry]) {
    if (!entry || !fs.existsSync(path.join(root, entry))) throw new Error(`${featureId} 的测试入口不存在：${entry}`);
  }
  for (const anchor of config.anchors ?? []) {
    if (!pageSource.includes(`.id('${anchor}')`) && !pageSource.includes(`.id(\`${anchor}\`)`)) {
      throw new Error(`${featureId} 的页面测试锚点不存在：${anchor}`);
    }
  }
  const runtime = config.runtime;
  if (!runtime || !Array.isArray(runtime.requiredTexts) || runtime.requiredTexts.length === 0) {
    throw new Error(`${featureId} 未声明 requiredTexts。`);
  }
  if (runtime.motionProbe !== null) {
    if (!runtime.motionProbe?.pattern || !runtime.motionProbe?.group) throw new Error(`${featureId} 的 motionProbe 无效。`);
    new RegExp(runtime.motionProbe.pattern);
  }
  for (const pattern of runtime.forbiddenLogPatterns ?? []) new RegExp(pattern, 'i');
}

console.log('测试清单校验通过。');
