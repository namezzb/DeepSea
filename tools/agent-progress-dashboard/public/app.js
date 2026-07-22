const statusMeta = Object.freeze({
  planned: { label: '计划中', tone: 'planned' },
  in_progress: { label: '进行中', tone: 'in-progress' },
  blocked: { label: '受阻', tone: 'blocked' },
  implemented: { label: '已实现待验收', tone: 'implemented' },
  verified: { label: '已验证', tone: 'verified' },
  deferred: { label: '延后', tone: 'deferred' },
});

const filters = {
  query: '',
  status: '',
  area: '',
};

let dashboardState = null;
let reconnectTimer = null;

function byId(id) {
  return document.getElementById(id);
}

function createElement(tagName, className, text) {
  const element = document.createElement(tagName);
  if (className) {
    element.className = className;
  }
  if (text !== undefined && text !== null) {
    element.textContent = String(text);
  }
  return element;
}

function replaceContents(element, children) {
  element.replaceChildren(...children);
}

function formatDate(value) {
  if (!value) {
    return '未记录';
  }
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    return value;
  }
  return new Intl.DateTimeFormat('zh-CN', {
    dateStyle: 'medium',
    timeStyle: 'medium',
  }).format(date);
}

function relativeTime(value) {
  if (!value) {
    return '未记录';
  }
  const seconds = Math.round((Date.now() - new Date(value).getTime()) / 1000);
  if (Number.isNaN(seconds)) {
    return value;
  }
  if (seconds < 15) {
    return '刚刚更新';
  }
  if (seconds < 60) {
    return seconds + ' 秒前更新';
  }
  if (seconds < 3600) {
    return Math.floor(seconds / 60) + ' 分钟前更新';
  }
  if (seconds < 86400) {
    return Math.floor(seconds / 3600) + ' 小时前更新';
  }
  return Math.floor(seconds / 86400) + ' 天前更新';
}

function statusChip(status) {
  const meta = statusMeta[status] || { label: status || '未知', tone: 'unknown' };
  return createElement('span', 'status-chip status-' + meta.tone, meta.label);
}

function copyFeature(feature) {
  const button = createElement('button', 'queue-item');
  button.type = 'button';
  button.append(
    createElement('span', 'queue-id', feature.id),
    createElement('strong', '', feature.title),
    statusChip(feature.status),
  );
  button.addEventListener('click', () => showFeature(feature));
  return button;
}

function renderAlerts(data) {
  const alerts = [];
  if (data.errors.length > 0) {
    const alert = createElement('div', 'alert alert-error');
    alert.append(
      createElement('strong', '', '某份状态文件暂时无法读取'),
      createElement('span', '', data.errors.join('；')),
    );
    alerts.push(alert);
  }
  if (data.git.available && data.git.sourceDirty.length > 0) {
    const alert = createElement('div', 'alert alert-warn');
    alert.append(
      createElement('strong', '', '状态文件存在未提交修改'),
      createElement('span', '', data.git.sourceDirty.join('、')),
    );
    alerts.push(alert);
  }
  replaceContents(byId('alerts'), alerts);
}

function renderSummary(data) {
  const registry = data.registry;
  if (!registry) {
    replaceContents(byId('summary-cards'), [
      createElement('div', 'summary-card summary-empty', '等待 features.json 恢复为有效 JSON 后显示进度。'),
    ]);
    return;
  }

  const verified = registry.counts.verified || 0;
  const progress = registry.activeScopeTotal > 0
    ? Math.round((verified / registry.activeScopeTotal) * 100)
    : 0;
  const current = registry.currentFeature;
  const cards = [
    { label: '功能注册表', value: registry.total + ' 项', hint: '更新时间 ' + registry.updatedAt },
    { label: '当前范围已验证', value: progress + '%', hint: verified + ' / ' + registry.activeScopeTotal + ' 项' },
    { label: '当前焦点', value: current ? current.id : '未匹配', hint: current ? current.title : '检查 progress.md' },
    { label: '待依赖解除', value: registry.waitingCount + ' 项', hint: '可立即开始 ' + registry.readyQueue.length + ' 项' },
  ];

  const cardNodes = cards.map((card) => {
    const node = createElement('div', 'summary-card');
    node.append(
      createElement('span', 'summary-label', card.label),
      createElement('strong', 'summary-value', card.value),
      createElement('span', 'summary-hint', card.hint),
    );
    return node;
  });
  replaceContents(byId('summary-cards'), cardNodes);
}

function renderCurrentFocus(data) {
  const currentStatus = byId('current-status-chip');
  const container = byId('current-focus');
  if (!data.registry || !data.registry.currentFeature) {
    replaceContents(currentStatus, []);
    replaceContents(container, [
      createElement('p', 'empty-state', '无法把 progress.md 的当前功能对应到 features.json。'),
    ]);
    return;
  }

  const feature = data.registry.currentFeature;
  replaceContents(currentStatus, [statusChip(feature.status)]);
  const heading = createElement('div', 'current-feature-title');
  heading.append(
    createElement('span', 'queue-id', feature.id),
    createElement('h3', '', feature.title),
  );

  const metadata = createElement('div', 'metadata-row');
  metadata.append(
    createElement('span', 'metadata-pill', feature.priority),
    createElement('span', 'metadata-pill', feature.kind),
    createElement('span', 'metadata-pill', feature.area),
    createElement('span', 'metadata-pill', '验证：' + feature.verification.state),
  );

  const focusItems = createElement('dl', 'focus-list');
  for (const item of data.documents.progress.focus.items) {
    const term = createElement('dt', '', item.label);
    const description = createElement('dd', '', item.value);
    focusItems.append(term, description);
  }

  const blockers = data.documents.progress.blockers;
  const blockerSection = createElement('div', 'blocker-section');
  blockerSection.append(createElement('h3', '', '待定边界'));
  const blockerList = createElement('ul', 'compact-list');
  for (const blocker of blockers.slice(0, 3)) {
    blockerList.append(createElement('li', '', blocker));
  }
  if (blockers.length === 0) {
    blockerList.append(createElement('li', '', '当前没有记录的阻塞项。'));
  }
  blockerSection.append(blockerList);

  replaceContents(container, [
    heading,
    metadata,
    createElement('p', 'feature-description', feature.description),
    focusItems,
    blockerSection,
  ]);
}

function renderQueue(data) {
  const queue = byId('ready-queue');
  if (!data.registry) {
    byId('queue-count').textContent = '';
    byId('selection-policy').textContent = '';
    replaceContents(queue, []);
    return;
  }
  const readyQueue = data.registry.readyQueue;
  byId('queue-count').textContent = readyQueue.length + ' 项可选';
  byId('selection-policy').textContent = data.registry.selectionPolicy.description;
  const items = readyQueue.slice(0, 6).map(copyFeature);
  if (items.length === 0) {
    items.push(createElement('p', 'empty-state', '当前没有依赖已满足、可开始的功能。'));
  }
  replaceContents(queue, items);
}

function populateAreaFilter(features) {
  const select = byId('area-filter');
  const areas = [...new Set(features.map((feature) => feature.area))].sort();
  const selected = filters.area;
  const options = [createElement('option', '', '全部领域')];
  options[0].value = '';
  for (const area of areas) {
    const option = createElement('option', '', area);
    option.value = area;
    option.selected = area === selected;
    options.push(option);
  }
  replaceContents(select, options);
}

function featureMatches(feature) {
  const query = filters.query.trim().toLocaleLowerCase();
  const haystack = [
    feature.id,
    feature.title,
    feature.description,
    feature.area,
    feature.kind,
    feature.priority,
  ].join(' ').toLocaleLowerCase();
  return (
    (!query || haystack.includes(query)) &&
    (!filters.status || feature.status === filters.status) &&
    (!filters.area || feature.area === filters.area)
  );
}

function featureCard(feature) {
  const card = createElement('button', 'feature-card');
  card.type = 'button';
  const top = createElement('div', 'feature-card-top');
  top.append(createElement('span', 'queue-id', feature.id), statusChip(feature.status));
  const metadata = createElement('div', 'metadata-row');
  metadata.append(
    createElement('span', 'metadata-pill', feature.priority),
    createElement('span', 'metadata-pill', feature.kind),
    createElement('span', 'metadata-pill', feature.area),
  );
  card.append(
    top,
    createElement('strong', 'feature-title', feature.title),
    createElement('span', 'feature-card-description', feature.description),
    metadata,
  );
  card.addEventListener('click', () => showFeature(feature));
  return card;
}

function renderFeatures(data) {
  const target = byId('feature-list');
  if (!data.registry) {
    byId('feature-count').textContent = '';
    replaceContents(target, []);
    return;
  }
  populateAreaFilter(data.registry.features);
  const visible = data.registry.features.filter(featureMatches);
  byId('feature-count').textContent = '显示 ' + visible.length + ' / ' + data.registry.total + ' 项';
  const nodes = visible.map(featureCard);
  if (nodes.length === 0) {
    nodes.push(createElement('p', 'empty-state', '没有符合当前筛选条件的功能。'));
  }
  replaceContents(target, nodes);
}

function fileCard(info) {
  const card = createElement('div', 'file-card');
  card.append(
    createElement('strong', '', info.path),
    createElement('span', '', info.available ? relativeTime(info.modifiedAt) : '不可读取'),
    createElement('small', '', info.available
      ? formatDate(info.modifiedAt) + ' · ' + info.bytes + ' bytes'
      : '等待文件恢复'),
  );
  return card;
}

function renderUpdates(data) {
  replaceContents(byId('file-updates'), [
    fileCard(data.files.features),
    fileCard(data.files.progress),
    fileCard(data.files.memory),
  ]);

  const milestones = data.documents.progress.milestones.slice(0, 8).map((milestone) => (
    createElement('li', '', milestone)
  ));
  if (milestones.length === 0) {
    milestones.push(createElement('li', '', 'progress.md 中尚未找到“最近节点”。'));
  }
  replaceContents(byId('milestones'), milestones);
  byId('progress-raw').textContent = data.documents.progress.raw;
}

function renderMemory(data) {
  const lessons = data.documents.memory.activeLessons;
  byId('lesson-count').textContent = lessons.length + ' 条当前经验';
  const list = [];
  const immediateLessons = lessons.slice(0, 8);
  for (const lesson of immediateLessons) {
    list.push(createElement('article', 'lesson-item', lesson));
  }
  if (lessons.length > immediateLessons.length) {
    const more = createElement('details', 'more-lessons');
    more.append(createElement('summary', '', '展开其余 ' + (lessons.length - immediateLessons.length) + ' 条经验'));
    const remainder = createElement('div', 'lesson-list');
    for (const lesson of lessons.slice(immediateLessons.length)) {
      remainder.append(createElement('article', 'lesson-item', lesson));
    }
    more.append(remainder);
    list.push(more);
  }
  if (list.length === 0) {
    list.push(createElement('p', 'empty-state', 'memory.md 中尚未找到当前有效经验。'));
  }
  replaceContents(byId('active-lessons'), list);
  byId('memory-raw').textContent = data.documents.memory.raw;
}

function renderGit(data) {
  const target = byId('git-state');
  const history = byId('git-history');
  if (data.git.loading) {
    replaceContents(target, [createElement('p', 'empty-state', '正在读取 Git 工作区信号…')]);
    replaceContents(history, []);
    return;
  }
  if (!data.git.available) {
    replaceContents(target, [createElement('p', 'empty-state', '当前目录没有可读取的 Git 状态。')]);
    replaceContents(history, []);
    return;
  }

  const nodes = [
    createElement('span', 'git-item', '分支：' + (data.git.branch || 'detached HEAD')),
    createElement('span', 'git-item', '未提交文件：' + data.git.dirtyCount),
    createElement('span', 'git-item', 'HEAD：' + (data.git.head || '未知')),
  ];
  replaceContents(target, nodes);
  const historyItems = data.git.history.map((commit) => {
    const item = createElement('li', '');
    item.append(
      createElement('code', '', commit.id),
      createElement('span', '', commit.date),
      createElement('span', '', commit.subject),
    );
    return item;
  });
  if (historyItems.length === 0) {
    historyItems.push(createElement('li', '', '三份状态文件尚无可读取的 Git 历史。'));
  }
  replaceContents(history, historyItems);
}

function detailSection(title, content) {
  const section = createElement('section', 'dialog-section');
  section.append(createElement('h3', '', title));
  section.append(content);
  return section;
}

function listContent(items) {
  const list = createElement('ul', 'dialog-list');
  for (const item of items) {
    list.append(createElement('li', '', item));
  }
  return list;
}

function showFeature(feature) {
  const dialog = byId('feature-dialog');
  const content = byId('feature-dialog-content');
  const heading = createElement('div', 'dialog-heading');
  heading.append(
    createElement('p', 'section-kicker', feature.id),
    createElement('h2', '', feature.title),
    createElement('p', 'feature-description', feature.description),
  );
  const metadata = createElement('div', 'metadata-row');
  metadata.append(
    statusChip(feature.status),
    createElement('span', 'metadata-pill', feature.priority),
    createElement('span', 'metadata-pill', feature.kind),
    createElement('span', 'metadata-pill', feature.area),
    createElement('span', 'metadata-pill', '验证：' + feature.verification.state),
  );
  const dependencies = feature.dependsOn.length > 0
    ? listContent(feature.dependsOn)
    : createElement('p', '', '无前置依赖。');
  const scenarios = createElement('ol', 'scenario-list');
  for (const scenario of feature.acceptanceScenarios) {
    const item = createElement('li', '');
    item.append(
      createElement('strong', '', scenario.id + ' · '),
      createElement('span', '', '给定：' + scenario.given + '；当：' + scenario.when + '；则：' + scenario.then),
    );
    scenarios.append(item);
  }
  const evidence = feature.verification.evidence.length > 0
    ? listContent(feature.verification.evidence)
    : createElement('p', '', '尚无验证证据。');
  const refs = listContent(feature.sourceRefs.map((reference) => (
    reference.path + ' · ' + reference.sections.join('、')
  )));

  replaceContents(content, [
    heading,
    metadata,
    detailSection('前置依赖', dependencies),
    detailSection('范围', listContent(feature.scope)),
    detailSection('范围外', listContent(feature.outOfScope)),
    detailSection('验收情境', scenarios),
    detailSection(
      '验证',
      createElement(
        'p',
        '',
        '状态：' + feature.verification.state + '；检查日期：' + (feature.verification.checkedAt || '未运行'),
      ),
    ),
    detailSection('证据', evidence),
    detailSection('事实来源', refs),
  ]);
  if (!dialog.open) {
    dialog.showModal();
  }
}

function render(data) {
  dashboardState = data;
  byId('last-refresh').textContent = '上次读取：' + formatDate(data.generatedAt) + ' · v' + data.revision;
  renderAlerts(data);
  renderSummary(data);
  renderCurrentFocus(data);
  renderQueue(data);
  renderFeatures(data);
  renderUpdates(data);
  renderMemory(data);
  renderGit(data);
}

async function loadState() {
  const response = await fetch('/api/state', { cache: 'no-store' });
  if (!response.ok) {
    throw new Error('状态接口返回 ' + response.status);
  }
  render(await response.json());
}

function setConnectionStatus(text, connected) {
  const status = byId('connection-status');
  status.textContent = text;
  status.classList.toggle('connection-offline', !connected);
}

function connectEvents() {
  clearTimeout(reconnectTimer);
  const events = new EventSource('/api/events');
  events.addEventListener('open', () => setConnectionStatus('实时同步已连接', true));
  events.addEventListener('state', () => {
    loadState().catch((error) => setConnectionStatus('刷新失败：' + error.message, false));
  });
  events.addEventListener('error', () => {
    events.close();
    setConnectionStatus('连接中断，正在重连…', false);
    reconnectTimer = setTimeout(connectEvents, 2000);
  });
}

function initializeControls() {
  byId('refresh-button').addEventListener('click', () => {
    loadState().catch((error) => setConnectionStatus('刷新失败：' + error.message, false));
  });
  byId('feature-search').addEventListener('input', (event) => {
    filters.query = event.target.value;
    if (dashboardState) {
      renderFeatures(dashboardState);
    }
  });
  byId('status-filter').addEventListener('change', (event) => {
    filters.status = event.target.value;
    if (dashboardState) {
      renderFeatures(dashboardState);
    }
  });
  byId('area-filter').addEventListener('change', (event) => {
    filters.area = event.target.value;
    if (dashboardState) {
      renderFeatures(dashboardState);
    }
  });
}

initializeControls();
loadState()
  .then(connectEvents)
  .catch((error) => {
    setConnectionStatus('首次读取失败：' + error.message, false);
    reconnectTimer = setTimeout(connectEvents, 2000);
  });
