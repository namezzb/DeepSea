# DeepSea 开发进度

这是交给下一个上下文窗口或下一个 agent 的交接文件。当前焦点区块必须简短、可验证；详细代码历史看 Git，长期经验看 `memory.md`。

<!-- harness:current-start -->
## 当前焦点

- 当前功能：`F-002` — 珊瑚花园生态行为 Spike。
- 状态：`prototypes/deepsea-shallows/`（R3F）已证明交互链路、状态机与离线资产装载成立，但用户视觉评审明确判定鱼群、珊瑚、光照和水体真实感未通过；尚未开始 ArkWeb 真机门禁。技术审计暂不支持因当前占位画面切换引擎，Three.js/ArkWeb 仍为有条件首选，ArkGraphics 3D 为门禁失败后的回退。
- 最近验证：2026-07-17 — 完成 `docs/research/2026-07-17-shallows-rendering-feasibility/` 审计并通过 16 条证据校验：当前主要差距是无骨骼/形变动画、低细节材质、程序海扇 273 个独立 mesh、简化水体/光柱与横屏构图；桌面 61fps 不能外推为 HarmonyOS 真机画质预算。
- 工程与目标：`app/` 为 ArkTS Empty Ability；`runtimeOS=HarmonyOS`、目标 API 24、兼容 API 23。本地工程验证目标为 DevEco `Pura 90`（ARM）模拟器，使用 `phone_all_arm`、HarmonyOS 6.1.1 / API 24 系统镜像；它不是实体答辩性能目标。
- 开发运行器：日常入口为 `./run.sh dev`；测试入口为 `./run.sh test [quick|ui|all|feature <功能 ID>]`；`resume` 仅兼容人工恢复。测试契约在 `tests/manifest.json`，运行证据写入被 Git 忽略的 `artifacts/test-runs/`。
- 鸿蒙调研入口：项目 skill 为 `.agents/skills/harmonyos-research/`，用于 ArkTS、HarmonyOS API、官方 Samples/Codelabs、OpenHarmony 底层资料与优秀开源实现的版本化检索；关键结论仍须进入编译或真机验证。
- 下一步：为 F-002 分三层门禁：G0 在目标答辩真机验证 ArkWeb WebGL2、离线 GLB/KTX2、异步桥接与前后台恢复；G1 用一条可动画主角鱼、一个 PBR hero coral cluster、代表性水体/光柱和竖屏构图制作 10–15 秒 golden slice；G2 用同一载荷持续运行 10–15 分钟记录帧时间分位数、内存、温升与降频。G0 失败再切 ArkGraphics 3D 对照，G2 失败先降级再比较原生或 2.5D 混合方案。
<!-- harness:current-end -->

## 阻塞项与待定决策

- 尚未选择图形性能答辩所用的实体旗舰机型号；当前 `phone_all_arm` 模拟器仅用于工程链路验证。
- 具体可用的 HarmonyOS 三维 SDK/API 与图形性能预算，必须在 `F-002` 中验证。

## 已验证基线

- 产品范围已收束在 `docs/design/bioluminescent-editorial-ui-review/深境-PRD-v1.0.md`；同目录界面图是视觉探索稿，不替代交互规格或真机验证。
- 产品术语唯一口径在 `CONTEXT.md`。
- 珊瑚花园的生态行为方向必须先经过目标设备 Spike，才能扩大到其他生态带。

## 最近节点

- 2026-07-15 — 建立并验证长周期 harness：功能注册表、恢复 Hook、状态契约与本地 Git 工作流。详细实现历史以 Git 为准。
- 2026-07-16 — F-001 完成 ArkTS 工程、HDC 部署和一次性模拟器生命周期验证；模拟器按用户要求保持关闭。
- 2026-07-16 — 收敛运行文档职责：根 `AGENTS.md` 保留导航与约束，`scripts/AGENTS.md` 管理脚本局部规则，`docs/开发运行手册.md` 记录已验证环境与人工操作。
- 2026-07-16 — 将隔离实验验证出的通用开发—测试—验证—修复 harness 同步到主仓：宿主 Hypium、真机 ArkXTest、报告解析、双 UI 快照、截图/进程/日志证据、可选运动探针和受控失败自测；未合入实验场景资产，也未改变 `features.json` 状态。
- 2026-07-16 — 新增项目级 `harmonyos-research` skill，并用独立子 agent 以 ArkGraphics3D GLB 动画问题做压力测试与回归；已验证项目 skill 自动发现、API 23/24 上下文、本机 SDK 窄 lane 检索、声明注解上下文、Gitee MCP 降级、开源候选退出规则和 Git worktree 审计。
- 2026-07-17 — 将用户选定的“生物发光科学编辑”界面方向整理到 `docs/design/bioluminescent-editorial-ui-review/`：保存 5 张界面总览图、PRD v1.0 副本与评审索引；这些图片是视觉探索稿，不改变 F-002 状态，也不替代交互规格或真机 Spike。
- 2026-07-17 — 将上述目录内 `深境-PRD-v1.0.md` 设为产品定义唯一事实源；同步更新根 README、根 AGENTS、竞赛策略与进度引用，并移除旧位置的重复 PRD，避免双份内容漂移。
- 2026-07-17 — 将 Web 3D 首版与后续鸿蒙原生演进收束为“可替换渲染层”；同时把科学身份、来源、许可、国内可获取性、离线固化和模型审校加入 PRD、术语与功能验收，明确非商业或授权不明资源不得进入发布构建。
- 2026-07-17 — 新建 `prototypes/deepsea-shallows/`（R3F 重写）：序章+下潜+光之浅海观察域全链路，真实 GLB 资产（CC0/CC-BY 登记入册）+ 程序化镰鱼/海扇，有界环视与有限推移、三类观察卡、科学资料展开、问一问占位、声景；旧原型 `prototypes/threejs-coral-garden/` 按原型区约定删除，结论回写该目录 `NOTES.md`。
- 2026-07-17 — 根据用户真实感评审审计 R3F、资产与 HarmonyOS 图形能力：确认当前原型只通过交互/装载验证，视觉真实感未通过；Three.js 官方能力并未成为已证实瓶颈，ArkWeb 目标真机承载能力仍未验证。研究结论、证据矩阵、三层门禁与切换条件写入 `docs/research/2026-07-17-shallows-rendering-feasibility/`。
- 2026-07-17 — 将恢复 harness 同步到已调整的 `SessionStart(startup|compact)` Hook：校验器、行为测试、Agent 导航与调研文档不再把人工 `./run.sh resume` 当作自动 Hook 来源；`scripts/test-codex-hooks.sh`、`./run.sh check` 与 `./run.sh status` 均通过。
