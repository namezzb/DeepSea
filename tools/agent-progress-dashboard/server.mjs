#!/usr/bin/env node

import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { createServer } from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDirectory = path.dirname(fileURLToPath(import.meta.url));
const repositoryRoot = path.resolve(scriptDirectory, '../..');
const root = process.env.NODE_ENV === 'test' && process.env.DEEPSEA_DASHBOARD_ROOT
  ? path.resolve(process.env.DEEPSEA_DASHBOARD_ROOT)
  : repositoryRoot;
const publicDirectory = path.join(scriptDirectory, 'public');
const host = '127.0.0.1';

const trackedFiles = Object.freeze({
  features: 'features.json',
  progress: 'progress.md',
  memory: 'memory.md',
});

const statusOrder = [
  'planned',
  'in_progress',
  'blocked',
  'implemented',
  'verified',
  'deferred',
];

const priorityOrder = Object.freeze({
  P0: 0,
  P1: 1,
  P2: 2,
});

function usage() {
  return [
    '用法：./run.sh dashboard [--port <端口>]',
    '',
    '启动只绑定 127.0.0.1 的 DeepSea Agent 开发面板。',
    '默认端口：4318；端口 0 可让系统分配空闲端口。',
  ].join('\n');
}

function parseArguments(argumentsList) {
  let port = Number(process.env.DEEPSEA_DASHBOARD_PORT || '4318');

  for (let index = 0; index < argumentsList.length; index += 1) {
    const argument = argumentsList[index];
    if (argument === '--help' || argument === '-h') {
      return { help: true, port };
    }
    if (argument === '--port') {
      index += 1;
      if (index >= argumentsList.length) {
        throw new Error('--port 需要一个端口号。');
      }
      port = Number(argumentsList[index]);
      continue;
    }
    if (argument.startsWith('--port=')) {
      port = Number(argument.slice('--port='.length));
      continue;
    }
    throw new Error('不支持的参数：' + argument);
  }

  if (!Number.isInteger(port) || port < 0 || port > 65535) {
    throw new Error('端口必须是 0 到 65535 之间的整数。');
  }
  return { help: false, port };
}

let configuration;
try {
  configuration = parseArguments(process.argv.slice(2));
} catch (error) {
  console.error('启动开发面板失败：' + error.message);
  console.error(usage());
  process.exit(2);
}

if (configuration.help) {
  console.log(usage());
  process.exit(0);
}

function checksum(value) {
  return createHash('sha256').update(value).digest('hex').slice(0, 12);
}

function readTrackedFile(name, relativePath) {
  const absolutePath = path.join(root, relativePath);
  try {
    const stats = fs.statSync(absolutePath);
    if (!stats.isFile()) {
      throw new Error('目标不是文件');
    }
    const content = fs.readFileSync(absolutePath, 'utf8');
    return {
      name,
      content,
      error: null,
      info: {
        path: relativePath,
        available: true,
        modifiedAt: stats.mtime.toISOString(),
        modifiedAtMs: Math.round(stats.mtimeMs),
        bytes: stats.size,
        checksum: checksum(content),
      },
    };
  } catch (error) {
    return {
      name,
      content: '',
      error: relativePath + '：' + error.message,
      info: {
        path: relativePath,
        available: false,
        modifiedAt: null,
        modifiedAtMs: null,
        bytes: 0,
        checksum: null,
      },
    };
  }
}

function extractMarkedSection(markdown, startMarker, endMarker) {
  const start = markdown.indexOf(startMarker);
  const end = markdown.indexOf(endMarker);
  if (start === -1 || end === -1 || end <= start) {
    return '';
  }
  return markdown.slice(start + startMarker.length, end).trim();
}

function extractSection(markdown, title) {
  const lines = markdown.split(/\r?\n/);
  const start = lines.findIndex((line) => line.trim() === '## ' + title);
  if (start === -1) {
    return '';
  }
  let end = lines.length;
  for (let index = start + 1; index < lines.length; index += 1) {
    if (/^##\s+/.test(lines[index])) {
      end = index;
      break;
    }
  }
  return lines.slice(start + 1, end).join('\n').trim();
}

function extractListItems(markdown) {
  return markdown
    .split(/\r?\n/)
    .filter((line) => /^\s*-\s+/.test(line))
    .map((line) => line.replace(/^\s*-\s+/, '').trim())
    .filter(Boolean);
}

function extractFocus(markdown) {
  const section = extractMarkedSection(
    markdown,
    '<!-- harness:current-start -->',
    '<!-- harness:current-end -->',
  );
  const items = [];
  for (const line of section.split(/\r?\n/)) {
    const match = line.match(/^\s*-\s*([^：:]+)[：:]\s*(.+)$/);
    if (match) {
      items.push({
        label: match[1].trim(),
        value: match[2].trim(),
      });
    }
  }
  const featureMatch = section.match(/F-\d{3}/);
  return {
    items,
    currentFeatureId: featureMatch ? featureMatch[0] : null,
  };
}

function readGit(argumentsList) {
  try {
    return execFileSync(
      'git',
      ['-c', 'core.quotepath=false', ...argumentsList],
      {
        cwd: root,
        encoding: 'utf8',
        stdio: ['ignore', 'pipe', 'ignore'],
        timeout: 2500,
      },
    ).trim();
  } catch {
    return null;
  }
}

function lines(value) {
  return value ? value.split(/\r?\n/).filter(Boolean) : [];
}

function gitSnapshot() {
  const status = readGit(['status', '--short']);
  const sourceStatus = readGit([
    'status',
    '--short',
    '--',
    trackedFiles.features,
    trackedFiles.progress,
    trackedFiles.memory,
  ]);
  const history = readGit([
    'log',
    '-6',
    '--date=short',
    '--format=%h%x1f%ad%x1f%s',
    '--',
    trackedFiles.features,
    trackedFiles.progress,
    trackedFiles.memory,
  ]);

  return {
    available: status !== null,
    branch: readGit(['branch', '--show-current']),
    head: readGit(['log', '-1', '--format=%h %s']),
    dirtyCount: lines(status).length,
    sourceDirty: lines(sourceStatus).map((entry) => entry.slice(3).trim()),
    history: lines(history).map((entry) => {
      const [id, date, subject] = entry.split('\x1f');
      return { id, date, subject };
    }),
  };
}

function createRegistrySummary(registry, currentFeatureId) {
  if (!registry || !Array.isArray(registry.features)) {
    throw new Error('缺少 features 数组。');
  }
  if (!registry.selectionPolicy || !Array.isArray(registry.selectionPolicy.readyDependencyStatuses) ||
      !registry.selectionPolicy.developmentReadyImplementedDependency) {
    throw new Error('缺少 selectionPolicy 的依赖就绪规则。');
  }
  const counts = Object.fromEntries(statusOrder.map((status) => [status, 0]));
  for (const feature of registry.features) {
    counts[feature.status] = (counts[feature.status] || 0) + 1;
  }

  const byId = new Map(registry.features.map((feature) => [feature.id, feature]));
  const readyStatuses = new Set(registry.selectionPolicy?.readyDependencyStatuses || []);
  const implementedGate = registry.selectionPolicy.developmentReadyImplementedDependency;
  const isDependencyReady = (dependency) => dependency && (
    readyStatuses.has(dependency.status) ||
    (dependency.status === 'implemented' &&
      dependency.developmentReadiness?.state === implementedGate.developmentReadinessState &&
      dependency.visualReview?.state === implementedGate.visualReviewState)
  );
  const readyQueue = registry.features
    .filter((feature) => (
      feature.status !== 'verified' &&
      feature.status !== 'deferred' &&
      feature.dependsOn.every((dependencyId) => {
        const dependency = byId.get(dependencyId);
        return isDependencyReady(dependency);
      })
    ))
    .sort((left, right) => {
      const priorityDifference = (priorityOrder[left.priority] || 99) - (priorityOrder[right.priority] || 99);
      return priorityDifference || left.order - right.order;
    });

  const waitingCount = registry.features.filter((feature) => (
    feature.status !== 'verified' &&
    feature.status !== 'deferred' &&
    !readyQueue.some((candidate) => candidate.id === feature.id)
  )).length;
  const activeScopeTotal = registry.features.length - counts.deferred;

  return {
    project: registry.project,
    updatedAt: registry.updatedAt,
    registryPurpose: registry.registryPurpose,
    statusDefinitions: registry.statusDefinitions,
    kindDefinitions: registry.kindDefinitions,
    selectionPolicy: registry.selectionPolicy,
    definitionOfDone: registry.definitionOfDone,
    total: registry.features.length,
    activeScopeTotal,
    counts,
    currentFeature: currentFeatureId ? byId.get(currentFeatureId) || null : null,
    readyQueue,
    waitingCount,
    features: registry.features,
  };
}

let cachedGitSnapshot = {
  available: false,
  loading: true,
  branch: null,
  head: null,
  dirtyCount: 0,
  sourceDirty: [],
  history: [],
};

function buildState() {
  const sources = Object.fromEntries(
    Object.entries(trackedFiles).map(([name, relativePath]) => [name, readTrackedFile(name, relativePath)]),
  );
  const errors = Object.values(sources)
    .filter((source) => source.error)
    .map((source) => source.error);
  const focus = extractFocus(sources.progress.content);
  let registry = null;
  let registrySummary = null;

  if (sources.features.content) {
    try {
      registry = JSON.parse(sources.features.content);
    } catch (error) {
      errors.push('features.json 无法解析：' + error.message);
    }
  }
  if (registry) {
    try {
      registrySummary = createRegistrySummary(registry, focus.currentFeatureId);
    } catch (error) {
      errors.push('features.json 结构不完整：' + error.message);
    }
  }

  const git = cachedGitSnapshot;
  const files = Object.fromEntries(
    Object.entries(sources).map(([name, source]) => [name, source.info]),
  );
  const documents = {
    progress: {
      raw: sources.progress.content,
      focus,
      blockers: extractListItems(extractSection(sources.progress.content, '阻塞项与待定决策')),
      milestones: extractListItems(extractSection(sources.progress.content, '最近节点')).reverse(),
    },
    memory: {
      raw: sources.memory.content,
      activeLessons: extractListItems(extractMarkedSection(
        sources.memory.content,
        '<!-- harness:active-lessons-start -->',
        '<!-- harness:active-lessons-end -->',
      )),
    },
  };
  const state = {
    generatedAt: new Date().toISOString(),
    errors,
    files,
    registry: registrySummary,
    documents,
    git,
  };
  state.fingerprint = checksum(JSON.stringify({
    files: Object.fromEntries(Object.entries(files).map(([name, info]) => [name, info.checksum])),
    errors,
    git,
  }));
  return state;
}

let state = buildState();
let revision = 1;
const eventClients = new Set();

function stateForClient() {
  const { fingerprint, ...payload } = state;
  return { ...payload, revision };
}

function writeJson(response, statusCode, payload) {
  response.writeHead(statusCode, {
    'Cache-Control': 'no-store',
    'Content-Type': 'application/json; charset=utf-8',
  });
  response.end(JSON.stringify(payload));
}

function writeSse(response, eventName, payload) {
  response.write('event: ' + eventName + '\n');
  response.write('data: ' + JSON.stringify(payload) + '\n\n');
}

function publishState(reason) {
  const event = {
    revision,
    changedAt: state.generatedAt,
    reason,
  };
  for (const response of eventClients) {
    try {
      writeSse(response, 'state', event);
    } catch {
      eventClients.delete(response);
    }
  }
}

function refreshState(reason) {
  const nextState = buildState();
  if (nextState.fingerprint === state.fingerprint) {
    return;
  }
  state = nextState;
  revision += 1;
  publishState(reason);
}

let gitRefreshTimer = null;
function scheduleGitSnapshot(delayMs) {
  clearTimeout(gitRefreshTimer);
  gitRefreshTimer = setTimeout(() => {
    const nextSnapshot = gitSnapshot();
    if (JSON.stringify(nextSnapshot) !== JSON.stringify(cachedGitSnapshot)) {
      cachedGitSnapshot = nextSnapshot;
      refreshState('git');
    }
  }, delayMs);
}

const staticRoutes = new Map([
  ['/', { file: 'index.html', type: 'text/html; charset=utf-8' }],
  ['/app.js', { file: 'app.js', type: 'application/javascript; charset=utf-8' }],
  ['/style.css', { file: 'style.css', type: 'text/css; charset=utf-8' }],
]);

function serveStatic(response, route) {
  try {
    const content = fs.readFileSync(path.join(publicDirectory, route.file));
    response.writeHead(200, {
      'Cache-Control': 'no-store',
      'Content-Type': route.type,
    });
    response.end(content);
  } catch (error) {
    writeJson(response, 500, { error: '无法读取面板资源：' + error.message });
  }
}

const server = createServer((request, response) => {
  const url = new URL(request.url || '/', 'http://' + host);

  if (request.method !== 'GET') {
    writeJson(response, 405, { error: '只支持 GET 请求。' });
    return;
  }
  if (url.pathname === '/api/state') {
    writeJson(response, 200, stateForClient());
    return;
  }
  if (url.pathname === '/api/events') {
    response.writeHead(200, {
      'Cache-Control': 'no-cache, no-transform',
      Connection: 'keep-alive',
      'Content-Type': 'text/event-stream; charset=utf-8',
    });
    response.write(': DeepSea dashboard connected\n\n');
    eventClients.add(response);
    writeSse(response, 'state', {
      revision,
      changedAt: state.generatedAt,
      reason: 'initial',
    });
    request.on('close', () => eventClients.delete(response));
    return;
  }
  if (url.pathname === '/favicon.ico') {
    response.writeHead(204);
    response.end();
    return;
  }

  const route = staticRoutes.get(url.pathname);
  if (route) {
    serveStatic(response, route);
    return;
  }
  writeJson(response, 404, { error: '未找到此面板资源。' });
});

let scheduledRefresh = null;
function scheduleRefresh(reason) {
  clearTimeout(scheduledRefresh);
  scheduledRefresh = setTimeout(() => refreshState(reason), 75);
}

let watcher = null;
try {
  watcher = fs.watch(root, { persistent: true }, (_eventType, filename) => {
    const changedName = filename ? String(filename) : '';
    if (!changedName || Object.values(trackedFiles).includes(changedName)) {
      scheduleRefresh('file-watch');
    }
  });
} catch (error) {
  console.error('文件监听不可用，将使用轮询：' + error.message);
}

const requestedPollInterval = Number(process.env.DEEPSEA_DASHBOARD_POLL_INTERVAL_MS || '1500');
const pollInterval = process.env.NODE_ENV === 'test'
  ? Math.max(50, requestedPollInterval)
  : Math.max(500, requestedPollInterval);
const poller = setInterval(() => refreshState('poll'), pollInterval);
const gitPoller = setInterval(() => scheduleGitSnapshot(0), 15000);

let stopping = false;
function stopServer() {
  if (stopping) {
    return;
  }
  stopping = true;
  clearInterval(poller);
  clearInterval(gitPoller);
  clearTimeout(scheduledRefresh);
  clearTimeout(gitRefreshTimer);
  watcher?.close();
  for (const response of eventClients) {
    response.end();
  }
  eventClients.clear();
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(0), 500).unref();
}

process.on('SIGINT', stopServer);
process.on('SIGTERM', stopServer);

server.once('error', (error) => {
  console.error('启动开发面板失败：' + error.message);
  process.exit(1);
});

server.listen({ host, port: configuration.port }, () => {
  const address = server.address();
  const selectedPort = typeof address === 'object' && address ? address.port : configuration.port;
  console.log('DeepSea Agent 开发面板已启动：http://' + host + ':' + selectedPort);
  console.log('正在监听 features.json、progress.md、memory.md；按 Ctrl+C 停止。');
  scheduleGitSnapshot(350);
});
