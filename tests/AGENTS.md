# `tests/` 工作约定

- `manifest.json` 只声明功能与测试套件的映射，不保存可变的通过状态；真实状态与验收证据仍写入 `features.json`。
- 自动化断言优先检查稳定语义、场景不变量和组件 ID，不依赖动画某一帧的坐标或固定延时截图比对。
- 设备测试必须解析 `OHOS_REPORT_RESULT` 与 `TestFinished-ResultCode`，不得只依据 `aa test` 的 shell 退出码。
- 失败产物统一写入被 Git 忽略的 `artifacts/test-runs/`；可复现命令、失败阶段、UI 树、截图、日志与进程状态应在同一运行目录中。
- 修改测试编排后，至少运行 `./run.sh test quick`、`./run.sh check`；涉及设备层时还要运行对应 `./run.sh test feature <ID>`。
