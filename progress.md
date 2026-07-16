# DeepSea 开发进度

这是交给下一个上下文窗口或下一个 agent 的交接文件。当前焦点区块必须简短、可验证；详细代码历史看 Git，长期经验看 `memory.md`。

<!-- harness:current-start -->
## 当前焦点

- 当前功能：`F-002` — 珊瑚花园生态行为 Spike。
- 状态：尚未开始；`F-001` 已通过工程基线验收。
- 最近验证：2026-07-16 — `./run.sh dev` 与 `./run.sh resume` 均成功调用 `scripts/dev.sh`，由 DevEco Studio 6.1.1 内置 Hvigor 生成 `app/entry/build/default/outputs/default/entry-default-unsigned.hap`。该页面已从默认 Hello World 替换为竖屏、无游戏化的“入海序章”静态占位页。
- 工程与目标：`app/` 为 ArkTS Empty Ability；`runtimeOS=HarmonyOS`、目标 API 24、兼容 API 23。本地工程验证目标为 DevEco `phone_all_arm`（ARM）模拟器镜像，HarmonyOS 6.1.1 / API 24；用户已确认通过 DevEco Studio 运行生成工程。
- 开发运行器：`scripts/dev.sh` 固化 SDK 根路径 `/Applications/DevEco-Studio.app/Contents/sdk` 与 Node 根路径 `/Applications/DevEco-Studio.app/Contents/tools/node`；`./run.sh dev` / `resume` 委托给它。终端产物尚未签名，部署仍由 DevEco Studio Run 完成。
- 下一步：为 F-002 先确定实体答辩旗舰机型号与图形性能采样方式，再做珊瑚花园的受控生态行为 Spike。
<!-- harness:current-end -->

## 阻塞项与待定决策

- 尚未选择图形性能答辩所用的实体旗舰机型号；当前 `phone_all_arm` 模拟器仅用于工程链路验证。
- 具体可用的 HarmonyOS 三维 SDK/API 与图形性能预算，必须在 `F-002` 中验证。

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
- 2026-07-16 — 用户安装 DevEco Studio 6.1.1（Mac ARM），并在 `app/` 创建 Empty Ability（ArkTS）工程。工程显式使用 HarmonyOS 6.1.0 / API 23 兼容基线与 6.1.1 / API 24 目标版本；本地模拟器镜像为 `phone_all_arm`（ARM）、HarmonyOS 6.1.1 / API 24。
- 2026-07-16 — F-001 验收完成：用 `DEVECO_SDK_HOME=/Applications/DevEco-Studio.app/Contents/sdk`、`NODE_HOME=/Applications/DevEco-Studio.app/Contents/tools/node` 调用 DevEco 内置 Hvigor，`scripts/dev.sh`、`./run.sh dev` 与 `./run.sh resume` 均构建成功；HAP 的 `pack.info` 记录 compatible=23、target=24。默认页已替换为深境“入海序章”占位页。用户已通过 DevEco Studio 运行生成工程；终端 HAP 尚未配置调试签名，未添加未经验证的 `hdc` 部署命令。
