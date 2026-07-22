import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDirectory = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(scriptDirectory, '..');

function fail(message) {
  console.error(`Codex Hook 校验失败：${message}`);
  process.exit(1);
}

function read(relativePath) {
  const absolutePath = path.join(root, relativePath);
  if (!fs.existsSync(absolutePath)) {
    fail(`缺少 ${relativePath}`);
  }
  return fs.readFileSync(absolutePath, 'utf8');
}

let config;
try {
  config = JSON.parse(read('.codex/hooks.json'));
} catch (error) {
  fail(`.codex/hooks.json 不是有效的 JSON（${error.message}）`);
}

function hasCommand(event, matcher, scriptName) {
  return (config.hooks?.[event] ?? []).some(
    (group) =>
      group.matcher === matcher &&
      group.hooks?.some(
        (handler) => handler.type === 'command' && handler.command?.includes(scriptName),
      ),
  );
}

if (!hasCommand('PreCompact', 'manual|auto', 'deepsea-precompact.sh')) {
  fail('未配置 PreCompact(manual|auto) 快照命令');
}

if (!hasCommand('SessionStart', 'startup|compact', 'deepsea-recover.sh')) {
  fail('未配置 SessionStart(startup|compact) 恢复命令');
}

const hookScripts = [
  '.codex/hooks/deepsea-precompact.sh',
  '.codex/hooks/deepsea-recover.sh',
];

for (const relativePath of hookScripts) {
  const absolutePath = path.join(root, relativePath);
  if (!fs.existsSync(absolutePath)) {
    fail(`缺少 ${relativePath}`);
  }
  if ((fs.statSync(absolutePath).mode & 0o111) === 0) {
    fail(`${relativePath} 必须可执行`);
  }
}

for (const relativePath of hookScripts) {
  const hookSource = read(relativePath);
  if (/\.\/run\.sh\s+(?:check|status)\b/.test(hookSource)) {
    fail(`${relativePath} 不得调用会再次运行 Hook 回归测试的 ./run.sh check 或 status`);
  }
}

if (!read('.gitignore').split(/\r?\n/).includes('.codex/runtime/')) {
  fail('.gitignore 必须忽略 .codex/runtime/');
}

console.log('Codex Hook 配置校验通过。');
