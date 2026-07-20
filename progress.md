# DeepSea 开发进度

这是交给下一个上下文窗口或下一个 agent 的交接文件。当前焦点区块必须简短、可验证；详细代码历史看 Git，长期经验看 `memory.md`。

<!-- harness:current-start -->
## 当前焦点

- 当前功能：`F-002` — ArkWeb 三维渲染目标真机兼容门禁（G0）。
- 状态：2026-07-20 已将旧版 14 项粗粒度注册表重构为 schema v2 的 44 项执行注册表；F-002 现在只验证 WebGL2、离线 GLB/KTX2、ArkTS 异步桥接、前后台恢复和稳定性，不再混入黄金画面、性能预算、生态行为和资产合规。尚未开始 G0 真机执行。
- 最近验证：2026-07-20 — 标准 JSON Schema validator 报告 `features.json valid`；feature-registry 调研的 8 条证据通过、0 warning；`./run.sh check` 全部通过，受控负例会拒绝空描述和无证据的 `verified` 状态。
- 工程与目标：`app/` 为 ArkTS Empty Ability；`runtimeOS=HarmonyOS`、目标 API 24、兼容 API 23。本地工程验证目标为 DevEco `Pura 90`（ARM）模拟器，使用 `phone_all_arm`、HarmonyOS 6.1.1 / API 24 系统镜像；它不是实体答辩性能目标。
- 开发运行器：日常入口为 `./run.sh dev`；测试入口为 `./run.sh test [quick|ui|all|feature <功能 ID>]`；`resume` 仅兼容人工恢复。测试契约在 `tests/manifest.json`，运行证据写入被 Git 忽略的 `artifacts/test-runs/`。
- 鸿蒙调研入口：项目 skill 为 `.agents/skills/harmonyos-research/`，用于 ArkTS、HarmonyOS API、官方 Samples/Codelabs、OpenHarmony 底层资料与优秀开源实现的版本化检索；关键结论仍须进入编译或真机验证。
- 下一步：先为 F-002 在 HUAWEI Mate 60 Pro 或用户确认的最终答辩真机建立最小 ArkWeb 测试载荷并执行 G0；通过后按注册表顺序进入 F-003 竖屏黄金切片，失败则保存最小复现并形成 ArkGraphics 3D 切换结论。
<!-- harness:current-end -->

## 阻塞项与待定决策

- 尚未选择图形性能答辩所用的实体旗舰机型号；当前 `phone_all_arm` 模拟器仅用于工程链路验证。
- ArkWeb 必需能力先在 `F-002` 验证；首版三维性能预算必须在 `F-004` 用代表性载荷验证，不能由模拟器或桌面帧率外推。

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
- 2026-07-20 — 根据 PRD、CONTEXT、ADR 与 feature-registry 最佳实践，将 `features.json` 升级为 schema v2：拆为 44 项垂直产品结果、技术基础、Spike 与发布门禁；新增独立 JSON Schema、旧 ID 映射、明确范围外内容、来源引用和结构化验收情境，并同步加强 harness 校验。
- 2026-07-20 — 基于 HarmonyOS API 24 工程上下文、华为官方分层／模块化指南和 DDD 资料，接受 feature-first 模块化单体 + DDD-lite + Ports and Adapters：技术栈与架构红线写入根 `AGENTS.md`，完整依赖、目录、渲染端口和 HAP/HAR/HSP 拆分阈值写入 ADR 0006；调研证据 9 条通过校验、0 warning，`./run.sh check` 通过；当前 F-002 优先级与未执行状态不变。
