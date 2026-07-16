# `scripts/` 工作约定

根目录 `AGENTS.md` 仍是全仓库的基线；本文件只补充运行器脚本的局部规则。

## 边界

- `run.sh` 是唯一公共 CLI 门面。保留其已公布的命令语义；新增日常命令前先更新 `run.sh --help`、[开发运行手册](../docs/开发运行手册.md) 与相关验证。
- 本目录的脚本只负责本地构建、部署、测试、证据归档、harness 与恢复状态，不承载产品规则、功能状态或会话日志。
- `scripts/README.md` 只维护文件职责地图；环境事实、人工操作与排障只写在开发运行手册，避免三处复制。

## 运行器约束

- 任何设备、SDK、包名、模块或 Ability 的变更，都要重新验证构建、安装、启动和目标可见性；不得将猜测的命令写入脚本。
- 本地模拟器可以由运行器启动，但用户手动关闭后不得自动重启。改动 `launchd` 定义、启动方式或设备识别时，必须回归这个边界。
- `Pura 90` 模拟器只是工程链路验证目标，不能据此宣称已经完成实体答辩设备、性能或真机验证。
- 签名文件、证书密码和自动签名配置是本机私密状态，不得写入脚本、测试证据或 Git；产物选择必须优先签名 HAP，并允许模拟器使用未签名 HAP。
- 设备测试不得只看 Hvigor、HDC 或 `aa test` 的退出码。必须解析真实测试报告，并检查进程、UI 快照、截图和运行日志；证据统一写入被 Git 忽略的 `artifacts/test-runs/`。

## 最小验证矩阵

| 改动范围 | 至少验证 |
| --- | --- |
| Bash 脚本 | `bash -n` 覆盖受影响脚本，`./run.sh check`。 |
| 恢复状态 / harness | `./run.sh check`；修改恢复输出时再运行 `scripts/test-harness-status.sh`。 |
| Codex Hook | `scripts/test-codex-hooks.sh`、`./run.sh check`，并在 `/hooks` 重新审核。 |
| 构建、部署或模拟器生命周期 | 上述静态检查，加受影响的真实运行命令；记录其结果到 `progress.md`。 |
| 测试契约或闭环 runner | `scripts/test-test-harness.sh`、`./run.sh check`、`./run.sh test quick`；设备相关改动再跑 `./run.sh test feature <功能 ID>`。 |
