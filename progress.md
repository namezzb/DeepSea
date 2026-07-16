# DeepSea 开发进度

这是交给下一个上下文窗口或下一个 agent 的交接文件。当前焦点区块必须简短、可验证；详细代码历史看 Git，长期经验看 `memory.md`。

<!-- harness:current-start -->
## 当前焦点

- 当前功能：`F-002` — 珊瑚花园生态行为 Spike。
- 状态：尚未开始；F-012 已完成动态演示页与测试闭环基线。
- 最近验证：2026-07-16 — `./run.sh test feature F-012` 运行 `20260716-153057-F-012` 通过 2 条宿主单测、应用/测试 HAP 构建、1 条设备 UI 测试，并生成 UI 树、截图、PID 与日志；人工确认截图无黑色合成块。
- 工程与目标：`app/` 为 ArkTS Empty Ability；`runtimeOS=HarmonyOS`、目标 API 24、兼容 API 23。本地工程验证目标为 DevEco `Pura 90`（ARM）模拟器，使用 `phone_all_arm`、HarmonyOS 6.1.1 / API 24 系统镜像；它不是实体答辩性能目标。
- 开发运行器：日常入口为 `./run.sh dev`；`resume` 仅兼容人工恢复。环境、手动操作与排障见 `docs/开发运行手册.md`，脚本局部约定见 `scripts/AGENTS.md`。
- 下一步：以 `./run.sh test quick` 为快速基线，开始 F-002 前确定实体答辩旗舰机与图形性能采样方式；新增验收时同步登记 `tests/manifest.json`。
<!-- harness:current-end -->

## 阻塞项与待定决策

- 尚未选择图形性能答辩所用的实体旗舰机型号；当前 `phone_all_arm` 模拟器仅用于工程链路验证。
- 具体可用的 HarmonyOS 三维 SDK/API 与图形性能预算，必须在 `F-002` 中验证。

## 已验证基线

- 产品范围已收束在 `docs/深境-PRD.md`。
- 产品术语唯一口径在 `CONTEXT.md`。
- 珊瑚花园的生态行为方向必须先经过目标设备 Spike，才能扩大到其他生态带。

## 最近节点

- 2026-07-15 — 建立并验证长周期 harness：功能注册表、恢复 Hook、状态契约与本地 Git 工作流。详细实现历史以 Git 为准。
- 2026-07-16 — F-001 完成 ArkTS 工程、HDC 部署和一次性模拟器生命周期验证；模拟器按用户要求保持关闭。
- 2026-07-16 — 收敛运行文档职责：根 `AGENTS.md` 保留导航与约束，`scripts/AGENTS.md` 管理脚本局部规则，`docs/开发运行手册.md` 记录已验证环境与人工操作。
- 2026-07-16 — F-012 完成动态珊瑚花园演示与测试 harness：宿主单测、HAP 构建、设备 UI、报告级判定、截图/UI 树/日志证据和失败修复回归已实测闭环。
