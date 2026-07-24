# DeepSea 脚本地图

根目录 [`run.sh`](../run.sh) 是唯一公共入口；脚本维护规则见 [`AGENTS.md`](AGENTS.md)，本机环境、手动操作与排障见 [开发运行手册](../docs/开发运行手册.md)。

| 文件 | 职责 |
| --- | --- |
| `build-web.sh` | 将 ArkWeb G1 源码与离线资产构建到 HAP 的 rawfile 目录；缺少依赖时失败关闭。 |
| `build.sh` | 先执行内容登记内部校验、构建 ArkWeb 离线包，再用 DevEco Studio 内置 Hvigor 构建应用 HAP；设 `DEEPSEA_CONTENT_BUILD_TARGET=release` 时按发布 profile 失败关闭。 |
| `find-hap.sh` | 按 HDC 目标定位应用或 ohosTest HAP；模拟器优先 unsigned，实体机优先 signed。 |
| `hap-selection.sh` | 封装 HDC 目标类别与 HAP 签名 lineage 选择规则，供产物选择与回归测试复用。 |
| `dev.sh` | 构建 HAP，再委托设备脚本部署并启动。 |
| `device.sh` | 等待本地 HDC 目标，按需启动模拟器，安装并启动应用。 |
| `test.sh` | 运行宿主单测、设备 UI 测试和运行证据门禁，并归档结果。 |
| `runtime-evidence-state.sh` | 供测试运行器记录首轮运行证据已开始采集，防止失败清理覆盖原始现场。 |
| `test-target-kind.sh` | 对功能闭环的实体机／显式临时模拟器目标分类，防止模拟器结果被误作真机验收。 |
| `record-device-review.sh` | 仅在显式指定的 Mate 60 Pro 上调用系统录屏：归档 F-003 的稳定生态片段，或 F-031 的真实“留白 → 汇入 → 稳定”连续评审视频。 |
| `check-test-manifest.mjs` | 校验功能测试契约与源码锚点。 |
| `check-exploration-boundaries.mjs` | 拒绝当前核心 feature（exploration、journey、ecology、observation、knowledge）的 domain/application 反向依赖 ArkUI、ArkWeb、Three.js 或 infrastructure。 |
| `verify-content-registry.mjs` | 校验随包内容登记；内部构建要求逐路径完整登记，发布构建还要求科学身份与商用、修改、再分发权均已审核。 |
| `test-content-registry.mjs` | 回归 F-006 的完整重点物种记录与发布拒绝条件（缺字段、NC、禁止修改、未知许可、禁止再分发）。 |
| `verify-runtime-evidence.mjs` | 校验双 UI 快照、可选运动探针和异常日志。 |
| `verify-frame-motion.mjs` | 对齐真机连续帧并校验开放水域背景动态，拒绝仅靠鱼群变化冒充水体变化。 |
| `collect-performance-gate.sh` | 在显式 Mate 60 Pro 上以单一受控会话采集 F-004 的帧时间、双进程 PSS、温区、CPU 频率与重复交互时序。 |
| `verify-performance-evidence.mjs` | 校验 F-004 的 10–15 分钟持续证据、首版图形预算和旅程阻断阈值。 |
| `test-performance-gate.sh` | 用合成通过/失败样本证明 F-004 verifier 会拒绝热态帧时间超预算。 |
| `test-test-harness.sh` | 用可控失败验证运行证据门禁确实会拒绝错误。 |
| `test-device-review.sh` | 验证真机评审会拒绝错误功能、隐式目标、模拟器与越界时长。 |
| `launchd/com.zzb.deepsea.emulator.plist` | 本地模拟器的一次性 macOS LaunchAgent 定义。 |
| `check-harness.sh` | 供 `./run.sh check` 校验仓库 harness。 |
| `harness-status.mjs` | 供 `status` 和 `resume` 输出恢复上下文。 |
| `test-harness-status.sh` | 验证恢复状态格式与当前焦点契约。 |
| `test-codex-hooks.sh` | 验证压缩前快照、自动恢复输出、8 秒快速预算及不经公共运行器递归调用。 |
