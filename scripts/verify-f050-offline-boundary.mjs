import fs from 'node:fs';

const [modulePath, cmakePath] = process.argv.slice(2);

if (!modulePath || !cmakePath) {
  console.error('用法：node scripts/verify-f050-offline-boundary.mjs <module.json5> <CMakeLists.txt>');
  process.exit(2);
}

const moduleSource = fs.readFileSync(modulePath, 'utf8');
const cmakeSource = fs.readFileSync(cmakePath, 'utf8');

if (/['"]ohos\.permission\.INTERNET['"]/i.test(moduleSource)) {
  console.error('F-050 离线边界失败：应用声明了 ohos.permission.INTERNET。');
  process.exit(1);
}

for (const option of ['LLAMA_BUILD_SERVER', 'LLAMA_CURL']) {
  const disabled = new RegExp(`^set\\(${option}\\s+OFF\\s+CACHE\\s+BOOL\\s+""\\s+FORCE\\)$`, 'm');
  if (!disabled.test(cmakeSource)) {
    console.error(`F-050 离线边界失败：${option} 必须以 FORCE 方式固定为 OFF。`);
    process.exit(1);
  }
}

console.log('F-050 离线边界通过：未声明 INTERNET，llama.cpp server 与 CURL 均已禁用。');
