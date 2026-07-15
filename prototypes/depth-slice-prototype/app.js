/*
 * PROTOTYPE ONLY — Three radically different interpretations of the same
 * question: how should a visitor inspect the ocean's depth structure without
 * turning an immersive visit into a data dashboard?
 * Variants: ?variant=A (glass cutaway), B (depth navigator), C (field guide).
 */

const layers = [
  { min: 0, max: 200, label: '光之浅海', scientific: '光照带 · Euphotic', short: '阳光仍能抵达，珊瑚和鱼群把海水变成一座花园。', color: '#35d3e6', icon: '✦', fact: '约 0–200 米', marker: '珊瑚花园', question: '为什么这里的颜色最丰富？' },
  { min: 200, max: 1000, label: '暮光漂流', scientific: '暮光带 · Dysphotic', short: '蓝光渐隐，迁徙生物与水母像漂浮的星群。', color: '#6b7bef', icon: '◌', fact: '约 200–1000 米', marker: '垂直迁徙', question: '它们为什么会发光？' },
  { min: 1000, max: 4000, label: '午夜流域', scientific: '午夜带 · Bathypelagic', short: '没有日光，微光、生物荧光和鲸落成为可见的方向。', color: '#a171f3', icon: '✧', fact: '约 1000–4000 米', marker: '鲸落绿洲', question: '鲸落为什么能养活这么多生命？' },
  { min: 4000, max: 6000, label: '深渊静域', scientific: '深渊带 · Abyssopelagic', short: '海雪缓慢降落，热泉在无边黑暗中孕育生命。', color: '#9e80bc', icon: '◒', fact: '约 4000–6000 米', marker: '热泉花园', question: '没有阳光，热泉边的生命吃什么？' },
  { min: 6000, max: 11000, label: '海沟之门', scientific: '海沟带 · Hadal', short: '地球最深的褶皱，压力极高，却依然藏着生命。', color: '#e589a8', icon: '⌁', fact: '6000 米以上', marker: '马里亚纳海沟', question: '这种压力下为什么仍有生命？' },
];

const labels = {
  A: 'A — 玻璃海洋柱',
  B: 'B — 深度导航仪',
  C: 'C — 现象标本册',
};

const state = {
  variant: getVariant(),
  depth: 800,
  isOpen: false,
  inspect: false,
};

const app = document.querySelector('#app');

function getVariant() {
  const value = new URLSearchParams(location.search).get('variant');
  return ['A', 'B', 'C'].includes(value) ? value : 'A';
}

function currentLayer() {
  return layers.find((layer) => state.depth >= layer.min && state.depth < layer.max) || layers[layers.length - 1];
}

function pct(value) {
  return Math.max(0, Math.min(100, (value / 11000) * 100));
}

function depthText(depth) {
  return `${Number(depth).toLocaleString('zh-CN')}m`;
}

function scientificStrip() {
  const layer = currentLayer();
  return `
    <aside class="state-strip" aria-label="原型当前状态">
      <span class="prototype-chip">PROTOTYPE</span>
      <span class="state-copy">当前深度 <b>${depthText(state.depth)}</b></span>
      <span class="state-dot" style="--accent:${layer.color}"></span>
      <span class="state-copy">${layer.label}</span>
      <span class="state-detail">${state.isOpen ? '切片已展开' : '沉浸观看'}${state.inspect ? ' · 正在查看资料' : ''}</span>
    </aside>`;
}

function oceanBackdrop() {
  const layer = currentLayer();
  const creature = state.depth < 200 ? 'coral' : state.depth < 1000 ? 'jellyfish' : state.depth < 4000 ? 'whale' : state.depth < 6000 ? 'vents' : 'trench';
  return `
    <div class="ocean-backdrop zone-${creature}" style="--accent:${layer.color};--depth:${pct(state.depth)}%">
      <div class="water-rays"></div><div class="grain"></div><div class="particles"></div>
      <div class="ambient-animals animal-one"></div><div class="ambient-animals animal-two"></div>
      <div class="scene-caption"><span>${layer.icon}</span><p>正在穿越</p><h2>${layer.label}</h2><small>${layer.scientific}</small></div>
      <div class="scene-wordmark">深境 <i>DEEPSEA</i></div>
    </div>`;
}

function layerList(className = '') {
  return `<div class="layer-list ${className}">${layers.map((layer) => `
    <button class="layer-row ${currentLayer() === layer ? 'is-active' : ''}" style="--accent:${layer.color}" data-depth="${Math.round((layer.min + layer.max) / 2)}">
      <span class="layer-icon">${layer.icon}</span><span><b>${layer.label}</b><small>${layer.fact}</small></span><i></i>
    </button>`).join('')}</div>`;
}

function rangeControl(kind) {
  const layer = currentLayer();
  return `
    <section class="depth-control ${kind}">
      <div class="control-head"><span>深度</span><output>${depthText(state.depth)}</output></div>
      <input class="depth-range" aria-label="调整观察深度" type="range" min="0" max="11000" step="50" value="${state.depth}" style="--range:${pct(state.depth)}%;--accent:${layer.color}">
      <div class="range-labels"><span>海面</span><span>11,000m</span></div>
    </section>`;
}

function openButton(label = '切开看看') {
  return `<button class="primary-button" data-action="toggle-slice"><span class="button-orb">✦</span>${state.isOpen ? '收起深度切片' : label}<span class="arrow">→</span></button>`;
}

function closeButton() {
  return `<button class="close-slice" data-action="toggle-slice" aria-label="回到海洋">× <span>回到海洋</span></button>`;
}

function inspectPanel() {
  const layer = currentLayer();
  return state.inspect ? `
    <section class="inspect-panel" style="--accent:${layer.color}">
      <button aria-label="关闭资料" data-action="inspect">×</button>
      <p class="eyebrow">典型深度关系 · 非实时观测</p>
      <h3>${layer.marker}</h3>
      <p>${layer.short}</p>
      <div class="fact-grid"><span><b>${layer.fact}</b>典型深度</span><span><b>${layer.scientific.split(' · ')[0]}</b>海洋分区</span></div>
      <div class="source-note">资料入口（原型）：权威海洋资料、物种资料、更新时间</div>
    </section>` : '';
}

function renderA() {
  const layer = currentLayer();
  return `
  <div class="prototype variant-a ${state.isOpen ? 'slice-open' : ''}">
    ${oceanBackdrop()}
    <header class="topbar"><span class="nav-label">个人探索 <b>／</b> ${layer.label}</span><button class="quiet-button" data-action="return">↗ 纯海洋画面</button></header>
    ${scientificStrip()}
    <section class="a-intro ${state.isOpen ? 'fade-away' : ''}">
      <p class="eyebrow">让海水暂时变得透明</p><h1>这一片海，<br>从上到下是什么样？</h1>
      <p class="body-copy">不是图表。把眼前的海轻轻“切开”，沿着一条深度线阅读光、压力和生命如何改变。</p>
      ${openButton()}
    </section>
    <aside class="a-rail ${state.isOpen ? 'is-hidden' : ''}">
      <span>11,000m</span><div class="rail-line"><i style="top:${pct(state.depth)}%"></i></div><span>0m</span>
      <b>${depthText(state.depth)}</b>
    </aside>
    <section class="glass-slice ${state.isOpen ? 'is-visible' : ''}" style="--accent:${layer.color};--position:${pct(state.depth)}%">
      ${closeButton()}
      <div class="slice-header"><p class="eyebrow">深度切片</p><h2>将海洋铺开阅读</h2><p>拖动发光切线，观察每个深度的典型环境。</p></div>
      <div class="slice-column" aria-label="海洋垂直切片">
        <div class="column-surface">海面</div>
        ${layers.map((item) => `<button class="column-zone ${currentLayer() === item ? 'active' : ''}" data-depth="${Math.round((item.min + item.max) / 2)}" style="--zone:${item.color};height:${((item.max - item.min) / 11000) * 100}%"><span>${item.icon}</span><b>${item.label}</b><small>${item.fact}</small></button>`).join('')}
        <div class="slice-line" style="top:${pct(state.depth)}%"><i></i><span>${depthText(state.depth)}</span></div>
      </div>
      <aside class="slice-reading"><p class="eyebrow">切到 ${depthText(state.depth)}</p><h3>${layer.label}</h3><span>${layer.scientific}</span><p>${layer.short}</p><button class="text-button" data-action="inspect">查看这一层的资料 <b>↗</b></button></aside>
      ${rangeControl('a-range')}
      ${inspectPanel()}
    </section>
    ${switcher()}
  </div>`;
}

function renderB() {
  const layer = currentLayer();
  return `
  <div class="prototype variant-b ${state.isOpen ? 'slice-open' : ''}">
    <div class="b-ocean-panel">${oceanBackdrop()}<div class="b-observation"><span>观察窗口</span><b>${layer.marker}</b><p>你正在 ${depthText(state.depth)} 观看 ${layer.label}</p></div></div>
    <section class="b-navigator">
      <header class="b-title"><div><span class="prototype-chip">PROTOTYPE</span><p>深境 / 数据观测</p><h1>深度导航仪</h1></div><button class="round-button" data-action="return" aria-label="回到海洋">⌁</button></header>
      <div class="b-meter" style="--position:${pct(state.depth)}%;--accent:${layer.color}">
        <div class="meter-axis"><span>0m</span><span>200m</span><span>1000m</span><span>4000m</span><span>6000m</span><span>11km</span></div>
        <div class="meter-water">${layers.map((item) => `<button class="meter-segment ${currentLayer() === item ? 'current' : ''}" data-depth="${Math.round((item.min + item.max) / 2)}" style="--zone:${item.color};height:${((item.max - item.min) / 11000) * 100}%"><span>${item.icon}</span><b>${item.label}</b></button>`).join('')}<i class="meter-cursor"><span>${depthText(state.depth)}</span></i></div>
      </div>
      <section class="b-reading" style="--accent:${layer.color}"><p class="eyebrow">你停在</p><h2>${layer.label}</h2><span>${layer.scientific}</span><p>${layer.short}</p>${state.isOpen ? `<button class="text-button" data-action="inspect">打开这一层资料 <b>↗</b></button>` : openButton('展开此深度') }</section>
      ${rangeControl('b-range')}
      <footer class="b-footnote">拖动深度标尺，海洋窗口与资料读数同步变化。</footer>
      ${state.isOpen ? `<div class="b-expanded"><div class="b-expanded-graphic"><span class="exp-light"></span><span class="exp-pressure">压力<br>渐增</span><span class="exp-life">${layer.icon}<b>${layer.marker}</b></span></div><div><p class="eyebrow">展开读取</p><h3>这个深度里，<br>什么在发生？</h3><p>把一段海水压缩为可读的“剖面条”，只呈现与当前深度相关的现象。</p>${closeButton()}</div></div>` : ''}
      ${inspectPanel()}
    </section>
    ${switcher()}
  </div>`;
}

function renderC() {
  const layer = currentLayer();
  return `
  <div class="prototype variant-c ${state.isOpen ? 'slice-open' : ''}">
    <header class="c-header"><div><span class="prototype-chip">PROTOTYPE</span><span class="c-section">深境 · 海洋档案</span></div><button class="quiet-button dark" data-action="return">回到正在看的海 →</button></header>
    <section class="c-hero"><p class="eyebrow">不是仪表盘，而是一册可以潜下去的海洋图鉴</p><h1>把深度，翻成一页页海。</h1><p>左右阅读每个生态层；打开某一页时，它会变成一片可检查的海水切面。</p></section>
    <section class="field-guide" style="--accent:${layer.color}">
      <div class="guide-spine"><span>深度图鉴</span><b>0–11,000m</b></div>
      <div class="guide-pages">
        ${layers.map((item, index) => `<button class="guide-page page-${index} ${currentLayer() === item ? 'selected' : ''}" data-depth="${Math.round((item.min + item.max) / 2)}" style="--zone:${item.color}"><span class="page-number">0${index + 1}</span><span class="page-sigil">${item.icon}</span><span class="page-info"><small>${item.fact}</small><b>${item.label}</b><em>${item.marker}</em></span></button>`).join('')}
      </div>
      <div class="page-readout"><p class="eyebrow">第 ${layers.indexOf(layer) + 1} 页 / 5</p><h2>${layer.label}</h2><span>${layer.scientific}</span><p>${layer.short}</p>${state.isOpen ? '<button class="text-button" data-action="inspect">翻开资料夹 <b>↗</b></button>' : openButton('翻开这一页') }</div>
    </section>
    <section class="c-slider-wrap"><div><span>选择深度</span><output>${depthText(state.depth)}</output></div>${rangeControl('c-range')}</section>
    ${state.isOpen ? `<div class="c-unfolded" style="--accent:${layer.color}"><button class="fold-back" data-action="toggle-slice">× 收起本页</button><div class="unfold-surface"><span class="unfold-sun"></span><span class="unfold-organism">${layer.icon}</span><span class="unfold-depth">${depthText(state.depth)}</span><span class="unfold-label">典型生态切面<br><b>${layer.marker}</b></span></div><div class="unfold-copy"><p class="eyebrow">空间化资料</p><h3>一页不是一张卡，<br>而是一段海水。</h3><p>用光、颗粒、压强和物种剪影表现资料关系；点对象才进入来源与细节。</p></div></div>` : ''}
    ${inspectPanel()}
    ${scientificStrip()}
    ${switcher()}
  </div>`;
}

function switcher() {
  return `<nav class="prototype-switcher" aria-label="切换原型方案"><button data-action="previous" title="上一个方案">←</button><span><small>方案</small><b>${labels[state.variant]}</b></span><button data-action="next" title="下一个方案">→</button></nav>`;
}

function render() {
  app.innerHTML = state.variant === 'A' ? renderA() : state.variant === 'B' ? renderB() : renderC();
  bindEvents();
}

function changeDepth(value) {
  state.depth = Number(value);
  render();
}

function setVariant(next) {
  state.variant = next;
  state.isOpen = false;
  state.inspect = false;
  const url = new URL(location.href);
  url.searchParams.set('variant', next);
  history.replaceState({}, '', url);
  render();
}

function cycleVariant(direction) {
  const index = ['A', 'B', 'C'].indexOf(state.variant);
  setVariant(['A', 'B', 'C'][(index + direction + 3) % 3]);
}

function bindEvents() {
  document.querySelectorAll('.depth-range').forEach((input) => {
    input.addEventListener('input', (event) => changeDepth(event.target.value));
  });
  document.querySelectorAll('[data-depth]').forEach((button) => {
    button.addEventListener('click', () => changeDepth(button.dataset.depth));
  });
  document.querySelectorAll('[data-action]').forEach((button) => {
    button.addEventListener('click', () => {
      const action = button.dataset.action;
      if (action === 'previous') cycleVariant(-1);
      if (action === 'next') cycleVariant(1);
      if (action === 'toggle-slice') { state.isOpen = !state.isOpen; state.inspect = false; render(); }
      if (action === 'inspect') { state.inspect = !state.inspect; render(); }
      if (action === 'return') { state.isOpen = false; state.inspect = false; render(); }
    });
  });
}

document.addEventListener('keydown', (event) => {
  const target = event.target;
  if (target.matches('input, textarea, [contenteditable="true"]')) return;
  if (event.key === 'ArrowLeft') cycleVariant(-1);
  if (event.key === 'ArrowRight') cycleVariant(1);
  if (event.key === 'Escape' && (state.isOpen || state.inspect)) { state.isOpen = false; state.inspect = false; render(); }
});

window.addEventListener('popstate', () => { state.variant = getVariant(); render(); });
render();
