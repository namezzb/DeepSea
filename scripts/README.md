# DeepSea 脚本说明

根目录 `run.sh` 是给人和 agent 使用的稳定入口；本目录保存其具体实现与维护说明。

## 开发链路

- `dev.sh`：用 DevEco Studio 内置 Hvigor 构建 `entry-default-unsigned.hap`，随后调用 `device.sh`。
- `device.sh`：复用或通过 macOS `launchd` 托管启动已创建的 `Pura 90` 本地模拟器，等待 `127.0.0.1:5555` 出现在 HDC，覆盖安装 HAP、启动 `EntryAbility`，并轮询应用 PID 验证进程存在。DevEco 的模拟器宿主依赖其父进程存活，不能作为普通后台作业启动；目标未出现仍会超时失败，启动日志会保存在 `$TMPDIR/deepsea-emulator-start.log`。
- 已验证的默认目标是 HarmonyOS 6.1.1 / API 24、ARM 的 `Pura 90` 模拟器实例；它使用 `phone_all_arm` 系统镜像。

默认配置均可通过环境变量覆盖：

| 变量 | 默认值 | 用途 |
| --- | --- | --- |
| `DEVECO_APP` | `/Applications/DevEco-Studio.app` | DevEco Studio 安装位置 |
| `DEEPSEA_EMULATOR_NAME` | `Pura 90` | DevEco 已创建的模拟器实例名 |
| `DEEPSEA_HDC_TARGET` | `127.0.0.1:5555` | HDC 目标标识 |
| `DEEPSEA_DEVICE_WAIT_SECONDS` | `90` | 等待模拟器连接的最长秒数 |
| `DEEPSEA_APP_WAIT_SECONDS` | `15` | 等待应用进程出现的最长秒数 |
| `DEEPSEA_EMULATOR_LAUNCH_LABEL` | `com.zzb.deepsea.emulator` | 托管模拟器的 macOS `launchd` 服务标签 |

若改动包名、模块名或主 Ability，必须同步更新 `device.sh` 的默认值，或通过 `DEEPSEA_BUNDLE_NAME`、`DEEPSEA_MODULE_NAME`、`DEEPSEA_ABILITY_NAME` 覆盖后重新验证。

## Harness 脚本

- `check-harness.sh`：供 `./run.sh check` 调用，校验 harness 文件与状态契约。
- `harness-status.mjs`：供 `./run.sh status` 与 `resume` 显示恢复状态。
- `test-harness-status.sh`：修改恢复状态格式后运行。
- `test-codex-hooks.sh`：修改 `.codex/hooks.json` 或 Hook 实现后运行；它验证压缩前快照与恢复输出。

修改任一脚本后，至少执行 `bash -n <脚本>`、`./run.sh check`，以及受影响脚本对应的真实命令。不要把未验证的部署命令加入 `device.sh`。
