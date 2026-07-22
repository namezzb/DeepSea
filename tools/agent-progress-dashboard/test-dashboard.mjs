import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { copyFile, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const toolDirectory = path.dirname(fileURLToPath(import.meta.url));
const repositoryRoot = path.resolve(toolDirectory, '../..');
const serverPath = path.join(toolDirectory, 'server.mjs');

function waitForUrl(child) {
  return new Promise((resolve, reject) => {
    let output = '';
    let errors = '';
    const timer = setTimeout(() => {
      reject(new Error('开发面板未在时限内启动。\n' + output + errors));
    }, 5000);
    child.stdout.on('data', (chunk) => {
      output += String(chunk);
      const match = output.match(/http:\/\/127\.0\.0\.1:\d+/);
      if (match) {
        clearTimeout(timer);
        resolve(match[0]);
      }
    });
    child.stderr.on('data', (chunk) => {
      errors += String(chunk);
    });
    child.on('exit', (code) => {
      clearTimeout(timer);
      reject(new Error('开发面板意外退出，code=' + code + '\n' + output + errors));
    });
  });
}

async function nextSseEvent(stream, timeoutMs) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    const boundary = stream.buffer.indexOf('\n\n');
    if (boundary !== -1) {
      const raw = stream.buffer.slice(0, boundary);
      stream.buffer = stream.buffer.slice(boundary + 2);
      const event = { event: 'message', data: null };
      for (const line of raw.split('\n')) {
        if (line.startsWith('event: ')) {
          event.event = line.slice('event: '.length);
        }
        if (line.startsWith('data: ')) {
          event.data = JSON.parse(line.slice('data: '.length));
        }
      }
      if (event.data) {
        return event;
      }
      continue;
    }

    const remaining = deadline - Date.now();
    const result = await Promise.race([
      stream.reader.read(),
      new Promise((_, reject) => setTimeout(() => reject(new Error('SSE 事件等待超时。')), remaining)),
    ]);
    if (result.done) {
      throw new Error('SSE 连接在收到事件前关闭。');
    }
    stream.buffer += stream.decoder.decode(result.value, { stream: true });
  }
  throw new Error('SSE 事件等待超时。');
}

async function waitForState(baseUrl, predicate, timeoutMs) {
  const deadline = Date.now() + timeoutMs;
  let latest = null;
  while (Date.now() < deadline) {
    latest = await (await fetch(baseUrl + '/api/state')).json();
    if (predicate(latest)) {
      return latest;
    }
    await new Promise((resolve) => setTimeout(resolve, 60));
  }
  throw new Error('状态未在时限内达到预期：' + JSON.stringify(latest?.errors));
}

async function stop(child) {
  if (child.exitCode !== null) {
    return;
  }
  await new Promise((resolve) => {
    const timer = setTimeout(resolve, 1500);
    child.once('exit', () => {
      clearTimeout(timer);
      resolve();
    });
    child.kill('SIGTERM');
  });
}

const fixture = await mkdtemp(path.join(os.tmpdir(), 'deepsea-dashboard-'));
let child = null;

try {
  for (const source of ['features.json', 'progress.md', 'memory.md']) {
    await copyFile(path.join(repositoryRoot, source), path.join(fixture, source));
  }

  child = spawn(process.execPath, [serverPath, '--port', '0'], {
    cwd: repositoryRoot,
    env: {
      ...process.env,
      NODE_ENV: 'test',
      DEEPSEA_DASHBOARD_ROOT: fixture,
      DEEPSEA_DASHBOARD_POLL_INTERVAL_MS: '50',
    },
    stdio: ['ignore', 'pipe', 'pipe'],
  });
  const baseUrl = await waitForUrl(child);

  const page = await fetch(baseUrl + '/');
  assert.equal(page.status, 200);
  assert.match(await page.text(), /DeepSea 开发看板/);

  const initialResponse = await fetch(baseUrl + '/api/state');
  assert.equal(initialResponse.status, 200);
  const initial = await initialResponse.json();
  assert.ok(initial.registry);
  assert.equal(initial.registry.total, initial.registry.features.length);
  assert.ok(initial.documents.progress.focus.items.length > 0);
  assert.ok(initial.documents.memory.activeLessons.length > 0);
  assert.equal(initial.files.features.available, true);
  assert.equal(initial.files.progress.available, true);
  assert.equal(initial.files.memory.available, true);

  const eventResponse = await fetch(baseUrl + '/api/events');
  assert.equal(eventResponse.status, 200);
  const stream = {
    reader: eventResponse.body.getReader(),
    decoder: new TextDecoder(),
    buffer: '',
  };
  const firstEvent = await nextSseEvent(stream, 3000);
  assert.equal(firstEvent.event, 'state');

  const featuresPath = path.join(fixture, 'features.json');
  const changedRegistry = JSON.parse(await readFile(featuresPath, 'utf8'));
  changedRegistry.updatedAt = '2099-12-31';
  await writeFile(featuresPath, JSON.stringify(changedRegistry, null, 2) + '\n');

  let updateEvent = await nextSseEvent(stream, 4000);
  while (updateEvent.data.revision <= firstEvent.data.revision) {
    updateEvent = await nextSseEvent(stream, 4000);
  }
  assert.equal(updateEvent.event, 'state');

  const updated = await (await fetch(baseUrl + '/api/state')).json();
  assert.equal(updated.registry.updatedAt, '2099-12-31');
  assert.ok(updated.revision > initial.revision);
  await stream.reader.cancel();

  await writeFile(featuresPath, '{}\n');
  const malformed = await waitForState(
    baseUrl,
    (candidate) => candidate.registry === null && candidate.errors.some((error) => error.includes('缺少 features 数组')),
    4000,
  );
  assert.equal(malformed.registry, null);

  await writeFile(featuresPath, JSON.stringify(changedRegistry, null, 2) + '\n');
  const recovered = await waitForState(
    baseUrl,
    (candidate) => candidate.registry?.updatedAt === '2099-12-31',
    4000,
  );
  assert.equal(recovered.registry.updatedAt, '2099-12-31');

  console.log('开发面板 API、静态页面与文件变更 SSE 验证通过。');
} finally {
  if (child) {
    await stop(child);
  }
  await rm(fixture, { recursive: true, force: true });
}
