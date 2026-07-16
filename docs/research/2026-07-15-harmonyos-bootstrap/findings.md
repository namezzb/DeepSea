# Conclusion

DeepSea 已使用 DevEco Studio 6.1.1 Release（Mac ARM）创建 ArkTS `Empty Ability` 工程，并将首个页面替换为非游戏化的“深境”入海序章占位页。终端开发运行器已真实完成构建、启动 `Pura 90` 本地模拟器、HDC 覆盖安装并启动应用；该实例使用 `phone_all_arm` ARM、HarmonyOS 6.1.1 / API 24 系统镜像。

## Bootstrap path

1. 已人工安装官方 DevEco Studio Mac（ARM）版并完成首次启动。
2. 已由 DevEco Studio 的项目向导创建 `app/` 下的 `Empty Ability`（ArkTS）工程。
3. 已将入口页替换为“深境”海洋占位页，保留无登录、无权限、非游戏化的产品红线。
4. 已用真实 Hvigor 构建 HAP；用户已通过 DevEco 本地模拟器运行生成工程。
5. 已实测从停止状态经禁用 `KeepAlive` 的一次性 LaunchAgent 启动 `Pura 90`，等待 HDC `127.0.0.1:5555`，用 `hdc install -r` 覆盖安装 HAP，再用 `aa start` 启动 `EntryAbility` 并以 PID 确认运行；随后停止模拟器，12 秒后 HDC、实例与 LaunchAgent 均未恢复运行。
6. 已将实际 SDK、设备、命令与构建结果写入 [开发运行手册](../../开发运行手册.md)、`scripts/`、`features.json` 与 `progress.md`。

## Verified host facts

- macOS 26.5.2，Apple Silicon；DevEco Studio 6.1.1 Release 已安装。
- DevEco 内置 SDK 根路径为 `/Applications/DevEco-Studio.app/Contents/sdk`；`scripts/dev.sh` 使用该路径和 DevEco 内置 Node/Hvigor 构建 HAP。
- 工程目标 API 为 24、兼容 API 为 23，运行平台为 HarmonyOS。
- 已安装 `phone_all_arm` ARM、HarmonyOS 6.1.1 / API 24 本地模拟器系统镜像，并创建了可由一次性 macOS LaunchAgent 启动、且可正常关闭的 `Pura 90` 实例。

## Open boundary

图形性能答辩所用的实体旗舰机型号尚未确定。当前 HDC 部署仅在本机 `Pura 90` 模拟器实例上验证；真机的签名、连接与部署必须独立验证。不得依据旧的 API 12 示例或历史 DevEco 3.1 下载包手工伪造工程。
