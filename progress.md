# DeepSea 开发进度

这是交给下一个上下文窗口或下一个 agent 的交接文件。当前焦点区块必须简短、可验证；详细代码历史看 Git，长期经验看 `memory.md`。

<!-- harness:current-start -->
## 当前焦点

- 当前功能：`F-002` — 珊瑚花园生态行为 Spike。
- 状态：尚未开始；`F-001` 已通过工程基线验收。
- 最近验证：2026-07-16 — `./run.sh test quick` 通过宿主 Hypium；随后以 `DEEPSEA_HDC_TARGET=2MM0223A26000093 ./run.sh test feature F-001` 在 HUAWEI Mate 60 Pro 完成签名构建、安装、ArkXTest 1/1、应用进程、双 UI 快照、截图与异常日志门禁，证据目录为 `artifacts/test-runs/20260716-193354-feature-F-001/`。
- 工程与目标：`app/` 为 ArkTS Empty Ability；`runtimeOS=HarmonyOS`、目标 API 24、兼容 API 23。本地工程验证目标为 DevEco `Pura 90`（ARM）模拟器，使用 `phone_all_arm`、HarmonyOS 6.1.1 / API 24 系统镜像；它不是实体答辩性能目标。
- 开发运行器：日常入口为 `./run.sh dev`；测试入口为 `./run.sh test [quick|ui|all|feature <功能 ID>]`；`resume` 仅兼容人工恢复。测试契约在 `tests/manifest.json`，运行证据写入被 Git 忽略的 `artifacts/test-runs/`。
- 鸿蒙调研入口：项目 skill 为 `.agents/skills/harmonyos-research/`，用于 ArkTS、HarmonyOS API、官方 Samples/Codelabs、OpenHarmony 底层资料与优秀开源实现的版本化检索；关键结论仍须进入编译或真机验证。
- 下一步：为 F-002 先确定实体答辩旗舰机型号与图形性能采样方式，再做珊瑚花园的受控生态行为 Spike。
<!-- harness:current-end -->

## 阻塞项与待定决策

- 尚未选择图形性能答辩所用的实体旗舰机型号；当前 `phone_all_arm` 模拟器仅用于工程链路验证。
- 具体可用的 HarmonyOS 三维 SDK/API 与图形性能预算，必须在 `F-002` 中验证。
- 2026-07-17 仓库检查异常：`./run.sh check` 失败；`.codex/hooks.json` 的 `SessionStart` matcher 当前为 `startup|compact`，而 `scripts/check-codex-hooks.mjs` 要求 `startup|resume|compact`。本轮仅整理设计资产，未修改 Hook/harness。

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
