# DeepSea 开发经验库

这是一个小而长期有效的防错经验库。它不是项目日志、功能待办，也不能替代测试输出。

## 何时添加经验

只有当一次真实的开发、真机、构建或测试错误，揭示出未来很可能重复发生的教训时，才新增条目。规则必须能被执行，并在可能时链接到 `progress.md`、测试、调研笔记或提交记录中的具体证据。

```markdown
### YYYY-MM-DD — 简短的经验标题

- **现象：** 出了什么问题，或浪费了什么时间？
- **原因：** 经过确认，实际情况是什么？
- **规则：** 未来 agent 必须怎样做，才能避免重犯？
- **证据：** 对应命令、测试、真机结果或文档链接。
```

<!-- harness:active-lessons-start -->
## 当前有效经验

- 仅记录真实、可复用的开发或测试失败；不得编造经验。
- 症状：Hook 快照测试出现 `printf: - : invalid option`。原因：Bash 的 `printf` 把以 `-` 开头的字面量误当作选项。规则：输出可能以 `-` 开头的固定文本时，使用 `printf '%s' '文本'` 或 `printf -- '文本'`。证据：2026-07-15 的 `scripts/test-codex-hooks.sh` 首次运行 stderr。
- 症状：Hook 快照将中文 Git 路径显示为 `\346...` 八进制转义。原因：Git 默认 `core.quotepath=true`。规则：面向中文恢复上下文的 Git 状态与 diff 命令使用 `git -c core.quotepath=false`。证据：2026-07-15 首次恢复包预览。
- 症状：脱离 DevEco Studio 直接调用 Hvigor 报 `Invalid value of 'DEVECO_SDK_HOME'` 或 `SDK component missing`。原因：Hvigor 需要 IDE 的 SDK 根目录，而不是 `hms` 或 `openharmony` 组件子目录。规则：本机脚本使用 `DEVECO_SDK_HOME=/Applications/DevEco-Studio.app/Contents/sdk` 与 `NODE_HOME=/Applications/DevEco-Studio.app/Contents/tools/node`，再执行实际 Hvigor 命令。证据：2026-07-16，错误路径两次失败；该组合构建 HAP 成功。
- 症状：终端构建只生成 `entry-default-unsigned.hap`，并提示跳过签名。原因：模板的 `signingConfigs` 为空。规则：不要因文件名含 `unsigned` 就假设不能部署；2026-07-16 已在本机 `Pura 90` 模拟器通过 `hdc install -r` 成功覆盖安装，并用 `aa start` 启动。若改为真机或改动签名配置，必须重新验证后再复用该结论。证据：2026-07-16 实际 HDC 安装与启动输出。
- 症状：部署脚本在应用已经启动后报 `BUNDLE_NAME…: unbound variable`。原因：Bash 在紧跟中文全角标点时会把 `$变量名` 继续解析为含非 ASCII 字节的变量名。规则：变量后紧跟中文文字或全角标点时，一律写作 `${变量名}`。证据：2026-07-16 `scripts/device.sh` 的启动完成日志。
- 症状：以普通后台作业启动 DevEco `Emulator -start` 后，模拟器在数秒内因 `Client heartbeat lost, exit` 正常退出。原因：模拟器 CLI 宿主负责心跳，随终端会话清理会失联。规则：需要在脚本返回后持续运行的本机模拟器，使用显式 `KeepAlive=false` 的 macOS LaunchAgent 托管，并以 HDC、应用 PID、服务状态及手动关闭后不重启四项验证；不要用会隐式常驻的 `launchctl submit`。证据：2026-07-16 `Pura 90/Log/Emulator.log`、一次性 LaunchAgent 启动成功与停止后 12 秒未重启。
- 症状：动态页面的 HAP 编译报 `Property 'size' ... is not assignable ... CustomComponent`，但宿主单测仍通过。原因：ArkUI `@Component` 的成员名会成为组件属性，`size` 与已有 `CommonAttribute.size(...)` 冲突。规则：自定义组件入参使用 `diameter` 等领域名；页面改动至少同时运行宿主单测和 HAP 编译。证据：2026-07-16 F-012 首次 `assembleHap` 编译输出。
- 症状：Hypium 断言明确失败，但 Hvigor 仍输出 `BUILD SUCCESSFUL` 并返回 0。原因：当前 DevEco 6.1.1 的宿主 `test` 任务没有用进程退出码表达用例失败，真实结果写在 `.test/.../test_result.txt`。规则：测试 harness 必须解析报告中的 `Failure: 0, Error: 0`，不得只信 Hvigor 退出码或构建字样。证据：2026-07-16 F-012 受控失败运行 `20260716-152814-F-012`。
- 症状：首次使用自动生成的 ohosTest 模板执行 UiTest 时，`aa test` 返回 shell 退出码 0，但报告为 `TestFinished-ResultCode: -2`、`TestAbility onDestroy unexpectedly!`。原因：测试用例没有按官方 UiTest 模式通过 `AbilityDelegator` 拉起被测 `EntryAbility`，且生成的 TestAbility 在销毁时主动终止测试。规则：保留显式的 `src/ohosTest/ets/testability/TestAbility.ets`，用例内启动目标 Ability；同时解析 OHOS 报告结果和 TestFinished 结果码。证据：2026-07-16 首次 F-012 设备 UI 测试与随后修复回归。
- 症状：多条鱼首屏可见后，设备截图出现覆盖大半屏的黑色矩形，但 UI 树与测试断言均正常。原因：HarmonyOS 6.1.1 ARM 模拟器对彩色 emoji `Text` 使用负 X `scale` 时出现合成纹理异常。规则：emoji 占位素材不使用负缩放镜像；必须检查完整功能测试生成的截图，UI 树通过不能替代视觉验收。证据：2026-07-16 F-012 运行 `20260716-152930-F-012` 截图及去除负缩放后的回归。
<!-- harness:active-lessons-end -->

## 已退休经验

仅当某条经验对应的风险已经被经过验证的防护措施消除时，才将它移到这里。保留原条目，并说明是什么机制替代了它。
