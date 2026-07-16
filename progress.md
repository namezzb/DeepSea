# DeepSea 开发进度

这是交给下一个上下文窗口或下一个 agent 的交接文件。当前焦点区块必须简短、可验证；详细代码历史看 Git，长期经验看 `memory.md`。

<!-- harness:current-start -->
## 当前焦点

- 当前功能：`F-002` — 珊瑚花园生态行为 Spike。
- 状态：尚未开始；`F-001` 已通过工程基线验收。
- 最近验证：2026-07-16 — 从停止的 `Pura 90` 执行 `./run.sh dev`：DevEco Studio 6.1.1 内置 Hvigor 构建 HAP，`launchd` 一次性启动模拟器，等待 HDC `127.0.0.1:5555`，再覆盖安装并启动 `com.zzb.deepsea`。随后停止模拟器并观察 12 秒，HDC 为 `[Empty]`、实例为未运行、LaunchAgent 为 `not running`，未自动重启；该页面已从默认 Hello World 替换为竖屏、无游戏化的“入海序章”静态占位页。
- 工程与目标：`app/` 为 ArkTS Empty Ability；`runtimeOS=HarmonyOS`、目标 API 24、兼容 API 23。本地工程验证目标为 DevEco `Pura 90`（ARM）模拟器实例，使用 `phone_all_arm`、HarmonyOS 6.1.1 / API 24 系统镜像。
- 开发运行器：`./run.sh dev` / `resume` 为稳定入口；具体 SDK 路径、构建与模拟器部署实现位于 `scripts/`。模板未配置 `signingConfigs`，但该 HAP 已在当前模拟器经 HDC 实测可安装并启动；`Pura 90` 由禁用 `KeepAlive` 的一次性 LaunchAgent 启动，以避免 CLI 宿主退出导致模拟器关闭、又不阻止用户主动关闭；真机部署仍需单独验证。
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
- 2026-07-16 — 补齐 F-001 终端部署链路：DevEco `Pura 90` 模拟器实例从未运行状态启动后以 `127.0.0.1:5555` 出现在 HDC；HAP 已真实执行 `hdc install -r`、`aa start`，并由 `pidof com.zzb.deepsea` 确认运行。`./run.sh dev` / `resume` 现会复现这条链路；脚本细节下沉至 `scripts/README.md`。
- 2026-07-16 — 修复开发运行器的冷启动边界：DevEco 的模拟器 CLI 依赖宿主进程心跳，普通后台任务会使实例退出。`scripts/device.sh` 改由 macOS `launchd` 托管；从停机执行 `./run.sh dev` 后，HDC、应用 PID 与托管服务均在 15 秒观察窗口持续存在。根目录 AGENTS.md 的脚本细节已下沉至 `scripts/README.md`。
- 2026-07-16 — 修正模拟器托管策略：此前 `launchctl submit` 隐式启用 `keepalive`，会在用户关闭模拟器后重启。改为固定设备的 LaunchAgent plist，显式 `KeepAlive=false`；必须验证由运行器启动后可手动关闭且不会重启。
- 2026-07-16 — 完成一次性 LaunchAgent 回归：`./run.sh dev` 可从停机状态构建、启动 `Pura 90`、安装并启动应用；随后停止实例，12 秒观察内 HDC、实例与 LaunchAgent 均未恢复运行。模拟器按用户要求保持关闭。
