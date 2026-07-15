# DeepSea 开发进度

这是交给下一个上下文窗口或下一个 agent 的交接文件。当前焦点区块必须简短、可验证；详细代码历史看 Git，长期经验看 `memory.md`。

<!-- harness:current-start -->
## 当前焦点

- 当前功能：`F-001` — HarmonyOS 工程初始化与目标设备基线。
- 状态：进行中；已完成本地工具链审计与官方安装路径调研，等待安装 DevEco Studio 后创建工程。
- 最近验证：2026-07-15 — `./run.sh check` 已通过；本机为 macOS 26.5.2（Apple Silicon），但未安装 DevEco Studio、HarmonyOS SDK、`hdc`、`ohpm` 或模拟器，且未发现连接真机。`./run.sh resume` 与 `./run.sh dev` 均在缺少 `scripts/dev.sh` 时明确以退出码 2 失败。
- Hook 实测：2026-07-15 — 已在 Codex 的 `/hooks` 审核并信任；手动 `/compact` 已生成 `PreCompact` 快照，并触发 `SessionStart(compact)` 恢复注入。固定输入行为测试与真实生命周期验证均通过。
- 阻塞：需人工下载并安装官方最新版 DevEco Studio 的 Mac（ARM）版，完成首次启动的许可确认；尚未确定答辩目标设备和 HarmonyOS API 版本。
- 下一步：安装完成后，由 agent 在 DevEco 创建与已装 SDK 匹配的 Empty Ability（ArkTS）工程，替换为深境占位页，执行构建并在模拟器或真机运行。
<!-- harness:current-end -->

## 阻塞项与待定决策

- 尚未选择答辩目标设备型号与 HarmonyOS 版本。
- 具体可用的 HarmonyOS 三维 SDK/API、构建工具链与本地启动命令，必须在 `F-001` 中验证。

## 已验证基线

- 产品范围已收束在 `docs/深境-PRD.md`。
- 产品术语唯一口径在 `CONTEXT.md`。
- 珊瑚花园的生态行为方向必须先经过目标设备 Spike，才能扩大到其他生态带。

## 会话记录

- 2026-07-15 — 建立初始长周期 agent harness：AGENTS.md、features.json、progress.md、memory.md、run.sh 及校验脚本。`./run.sh check` 已通过；`./run.sh resume` 已验证为不会伪造开发运行器。
- 2026-07-15 — 统一 `features.json` 语言约定：字段名、状态和验证枚举保持英文；功能标题、验收条件与状态释义改为中文。同步将 harness 面向人的输出改为中文；机器校验契约不变。
- 2026-07-15 — 完成 Codex 压缩 Hook 调研；确定采用仓库级 `PreCompact` 机器快照与 `SessionStart(compact)` 自动恢复，不修改全局 Hook，也不自动编造 progress／memory 内容。
- 2026-07-15 — 已实现并完成真实验证的仓库级 Codex 压缩 Hook：压缩前写入被忽略的 `.codex/runtime/last-compaction.md`，会话启动、恢复或压缩后注入实时 Git 与 harness 状态。`scripts/test-codex-hooks.sh`、`./run.sh check`、`git diff --check` 与手动 `/compact` 均已通过。
- 2026-07-15 — 增加当前焦点与功能注册表一致性守卫：`progress.md` 必须以 `当前功能：F-xxx` 声明已登记功能，恢复状态同时显示其 `features.json` 真实状态。正例与临时 `F-999` 负例均由 `scripts/test-harness-status.sh` 验证。
- 2026-07-15 — 更新 AGENTS.md 启动约定：已信任 Hook 的自动恢复输出为默认入口，`./run.sh status` 仅在输出缺失或异常时执行；当前功能状态以 `features.json` 的机器状态为准。
- 2026-07-15 — 完成 harness 同步审计：Hook 调研文档改为已实施／已实测状态，AGENTS.md 补充 Hook 修改后的行为测试要求；未将 `scripts/test-codex-hooks.sh` 放入 `./run.sh check`，以避免其 `PreCompact → run.sh check` 的递归。
- 2026-07-15 — 创建本地基线 commit `8b2f31d`（未 push），包含产品定稿、原型、调研与 harness；用户的 `docs/鸿蒙快速入门-Android&iOS开发者版.md` 保持未跟踪。启动 F-001：确认本机尚无鸿蒙工具链，等待安装 DevEco Studio Mac（ARM）版后创建并运行最小 ArkTS Demo。
