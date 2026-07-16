# DeepSea agent 工作指南

这是给编码 agent 的简短导航图，不是产品规格书，也不是会话日志。

## 每次开始工作时

1. 先检查本轮是否已收到 `DeepSea 自动恢复状态（SessionStart: …）`。若已收到，以其中的实时 Git、harness、当前功能注册表状态和当前焦点为基线；不要重复运行 `./run.sh status`。
2. 若恢复输出缺失、Hook 未被信任或输出显示异常，在仓库根目录运行 `./run.sh status`，再开始读写。
3. 阅读当前焦点与有效经验区块；当前功能的机器状态以恢复输出中的“当前功能注册表状态”及 `features.json` 为准。
4. 阅读 `features.json`，选择一个最高优先级、状态既非 `verified` 也非 `deferred` 的功能。
5. 只阅读该功能相关的产品、决策与调研文档。
6. 新增工作前，先运行该功能已有的基线检查。若基线已损坏，应先诊断它，不要开始无关功能。

已信任的 Codex 项目 Hook 会在 `startup`、`resume` 与上下文 `compact` 自动注入恢复状态。`./run.sh status` 是该自动流程的人工兜底；`./run.sh resume` 仅用于需要同时启动已配置开发运行器的人工恢复，不是压缩后的默认检查。

## 事实来源

需要时按以下顺序阅读：

- `docs/深境-PRD.md`：产品范围、用户故事、验收 seam 与明确的范围外内容。
- `CONTEXT.md`：产品术语的唯一口径。不得悄悄重新定义其中的词。
- `docs/adr/`：已接受、且难以或不应轻易反转的关键决策。
- `features.json`：机器可读的功能状态、依赖与验收条件。字段名、状态和验证枚举使用英文；功能标题、验收条件与状态释义使用中文。
- `progress.md`：当前任务、已验证基线、阻塞原因与下一步。
- `memory.md`：从真实开发或测试失败中沉淀的简短、长期有效经验。
- `docs/research/`：技术选择背后的证据与约束。
- `prototypes/`：可随时删除的实验性原型区，用于验证单个交互、视觉或技术假设；结论确认后必须回写正式文档，原型不替代产品或实现规范。

若这些文件与用户的直接指令冲突，以用户指令为准；其他情况不得未经说明就改变产品决策。

## 工作约定

- 增量工作：一次只处理一个功能或一个边界清晰的缺陷。
- 没有真实命令、真机检查或其他具体证据时，不得把功能状态标为 `verified`；证据必须写入 `features.json`。
- 每次会话结束时保持工作区可继续使用。若存在已知的无关损坏，必须明确记录。
- 结束实质性会话前更新 `progress.md`：当前状态、验证结果、阻塞项和准确的下一步。
- 仅当一次真实错误或测试失败能防止未来重复踩坑时，才向 `memory.md` 添加内容；它不是聊天记录，也不是状态日志。
- 保留用户已有改动。不得删除、重置或改写无关工作。

## Git

- 在已验证或可恢复的工作节点创建本地 commit；提交前检查本次 diff 并运行可用验证，未运行或失败的验证如实写入 `progress.md`。
- 只暂存当前任务文件；提交信息使用 `type(scope): 简短说明`。
- 未经用户直接授权，绝不 push、创建 PR、amend、改写历史或 reset。

## 产品红线

- 不得引入任务、得分、战斗、等级、强制收集、跳吓或强制镜头。
- 第一版个人端必须无需登录、跨端设备或实时网络即可完成核心探索。
- AI 只能由观察卡主动进入；不得做成自动旁白或通用聊天入口。

## 命令

- `./run.sh status`：校验 harness 并显示恢复上下文。
- `./run.sh check`：校验 harness 文件与功能注册表。
- `./run.sh resume`：显示恢复上下文；若已配置，则启动 `scripts/dev.sh`。
- `./run.sh dev`：只启动已配置的开发运行器；在工程初始化前会明确失败。
- `scripts/test-codex-hooks.sh`：以固定输入验证压缩前快照和恢复输出；修改 Hook 或恢复状态内容后先运行它。
- `.codex/hooks.json`：压缩前保存 `.codex/runtime/last-compaction.md`，并在会话启动、恢复或压缩后自动注入实时状态；修改后必须运行 Hook 行为测试，并在 Codex 的 `/hooks` 中重新审核并信任。

## 已验证工程基线

- 应用工程位于 `app/`，为 ArkTS Stage 模型的 `Empty Ability`；首个页面是 `app/entry/src/main/ets/pages/Index.ets`。
- 工程声明 `runtimeOS: "HarmonyOS"`、`targetSdkVersion: "6.1.1(24)"` 与 `compatibleSdkVersion: "6.1.0(23)"`。
- 本机验证的模拟器镜像是 `phone_all_arm`（ARM）、HarmonyOS 6.1.1 / API 24；它是工程链路验证目标，不等同于后续图形 Spike 的实体答辩旗舰机。
- `scripts/dev.sh` 是真实的可复现构建入口；它以 `DEVECO_SDK_HOME=/Applications/DevEco-Studio.app/Contents/sdk`、`NODE_HOME=/Applications/DevEco-Studio.app/Contents/tools/node` 调用 DevEco 内置 Hvigor，产出 `app/entry/build/default/outputs/default/entry-default-unsigned.hap`。
- `./run.sh dev` 与 `./run.sh resume` 会委托给该脚本。当前 HAP 未配置调试签名，安装与启动仍通过 DevEco Studio 的 Run 操作完成；不要在未验证签名和 `hdc` 目标前猜测安装命令。
