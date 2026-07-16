# DeepSea 脚本地图

根目录 [`run.sh`](../run.sh) 是唯一公共入口；脚本维护规则见 [`AGENTS.md`](AGENTS.md)，本机环境、手动操作与排障见 [开发运行手册](../docs/开发运行手册.md)。

| 文件 | 职责 |
| --- | --- |
| `dev.sh` | 用 DevEco Studio 内置 Hvigor 构建 HAP，再委托部署。 |
| `device.sh` | 等待本地 HDC 目标，按需启动模拟器，安装并启动应用。 |
| `test.sh` | 编排宿主单测、HAP 构建、设备 UI 测试与运行证据。 |
| `check-test-manifest.mjs` | 校验功能注册表与测试清单的引用关系。 |
| `launchd/com.zzb.deepsea.emulator.plist` | 本地模拟器的一次性 macOS LaunchAgent 定义。 |
| `check-harness.sh` | 供 `./run.sh check` 校验仓库 harness。 |
| `harness-status.mjs` | 供 `status` 和 `resume` 输出恢复上下文。 |
| `test-harness-status.sh` | 验证恢复状态格式与当前焦点契约。 |
| `test-codex-hooks.sh` | 验证压缩前快照与自动恢复输出。 |
