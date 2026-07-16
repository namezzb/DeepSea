# `tests/` 工作约定

- `manifest.json` 只声明功能、稳定 UI 锚点与运行证据契约，不保存可变的通过状态；真实功能状态仍由 `features.json` 管理。
- 自动化优先断言稳定语义、场景不变量和组件 ID，不依赖动画某一帧的坐标或固定像素。
- 动态功能应提供可单调变化或可比较的 `motionProbe`；静态基线可设为 `null`，但仍必须通过 UI、截图、日志和进程门禁。
- 设备测试必须解析 Hypium/ArkXTest 的真实报告，不得只依据 Hvigor、`aa test` 或 shell 退出码。
- 运行证据统一写入被 Git 忽略的 `artifacts/test-runs/`，失败和成功都保留同样的目录结构。
- 修改测试编排后至少运行 `scripts/test-test-harness.sh`、`./run.sh test quick` 和 `./run.sh check`；涉及设备层时再运行 `./run.sh test feature <功能 ID>`。
