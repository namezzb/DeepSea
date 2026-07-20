# DeepSea agent 工作指南

这是给编码 agent 的简短导航图，不是产品规格书，也不是会话日志。

## 每次开始工作时

1. 先检查本轮是否已收到 `DeepSea 自动恢复状态（SessionStart: …）`。若已收到，以其中的实时 Git、harness、当前功能注册表状态和当前焦点为基线；不要重复运行 `./run.sh status`。
2. 若恢复输出缺失、Hook 未被信任或输出显示异常，在仓库根目录运行 `./run.sh status`，再开始读写。
3. 阅读当前焦点与有效经验区块；当前功能的机器状态以恢复输出中的“当前功能注册表状态”及 `features.json` 为准。
4. 阅读 `features.json` 的 `selectionPolicy`，选择一个依赖已就绪、最高优先级且状态既非 `verified` 也非 `deferred` 的工作项；根据 `kind` 区分用户功能、技术基础、Spike 与发布门禁。
5. 只阅读该功能相关的产品、决策与调研文档。
6. 新增工作前，先运行该功能已有的基线检查。若基线已损坏，应先诊断它，不要开始无关功能。

已信任的 Codex 项目 Hook 会在 `startup` 与上下文 `compact` 自动注入恢复状态。`./run.sh status` 是该自动流程的人工兜底；`./run.sh resume` 仅为兼容既有工作流的人工恢复命令，不属于自动 SessionStart 恢复来源，也不是压缩后的默认检查。

## 事实来源

需要时按以下顺序阅读：

- `docs/design/bioluminescent-editorial-ui-review/深境-PRD-v1.0.md`：产品范围、用户故事、验收 seam 与明确的范围外内容；同目录 `README.md` 与界面图仅用于视觉评审，不替代 PRD。
- `CONTEXT.md`：产品术语的唯一口径。不得悄悄重新定义其中的词。
- `docs/adr/`：已接受、且难以或不应轻易反转的关键决策。
- `docs/adr/0006-feature-first-ddd-lite-mobile-architecture.md`：鸿蒙移动端的 DDD-lite 分层、依赖方向、模块拆分阈值与渲染适配边界。
- `features.json`：机器可读的功能状态、依赖与验收条件。字段名、状态和验证枚举使用英文；功能标题、验收条件与状态释义使用中文。
- `features.schema.json`：`features.json` 的机器契约，定义必填字段、枚举、结构和版本；不承载产品内容。
- `progress.md`：当前任务、已验证基线、阻塞原因与下一步。
- `memory.md`：从真实开发或测试失败中沉淀的简短、长期有效经验。
- `docs/research/`：技术选择背后的证据与约束。
- `prototypes/`：可随时删除的实验性原型区，用于验证单个交互、视觉或技术假设；结论确认后必须回写正式文档，原型不替代产品或实现规范。

若这些文件与用户的直接指令冲突，以用户指令为准；其他情况不得未经说明就改变产品决策。

## 技术栈与代码架构

- 当前技术栈：HarmonyOS Stage 模型（target API 24／compatible API 23）+ ArkTS／ArkUI 原生产品外壳；首版 3D 有条件采用 ArkWeb + Three.js／WebGL2 与离线 GLB／glTF、KTX2／Meshopt 资产，ArkGraphics 3D 为真机门禁失败后的可替换回退。
- 代码架构采用 feature-first 模块化单体 + DDD-lite + Ports and Adapters；业务模块内部依赖方向固定为 `presentation -> application -> domain`，`infrastructure` 只实现向内层声明的端口，由 `app/composition` 组装。
- `domain` 必须保持纯 ArkTS，不得依赖 ArkUI、UIAbility、ArkWeb、Three.js、存储 SDK 或设备 API；渲染器、数据库、文件、AI 与系统 Kit 都是外部适配器。
- 跨 feature 只能依赖对方公开的 application contract、稳定 ID 或明确事件，不得导入内部目录；禁止全局 Service Locator、万能事件总线、`utils` 杂物箱和按表／接口机械生成 Repository。
- 当前先在单一 Entry HAP 内保持目录边界；只有复用、独立 Ability、按需加载或独立部署证据成立时，才拆 HAR、HSP 或 Feature HAP，不为模仿服务端微服务而分包。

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
- Agent 手工创建 worktree 时，必须放在仓库根目录的 `.codex/worktrees/<名称>/` 下；不得创建为仓库同级目录或其他仓库外路径。创建前使用 `git rev-parse --show-toplevel` 解析仓库根目录，不得依赖当前子目录或写死绝对路径。
- 未经用户直接授权，绝不 push、创建 PR、amend、改写历史或 reset。

## 产品红线

- 不得引入任务、得分、战斗、等级、强制收集、跳吓或强制镜头。
- 第一版个人端必须无需登录、跨端设备或实时网络即可完成核心探索。
- AI 只能由观察卡主动进入；不得做成自动旁白或通用聊天入口。
- 随包海洋事实与视觉资产必须记录来源、许可和审核状态；授权不明或仅限非商业的资源不得进入发布构建，核心体验不得依赖第三方在线内容服务。

## 命令

- `./run.sh status`：校验 harness 并显示恢复上下文。
- `./run.sh check`：校验 harness 文件与功能注册表。
- `./run.sh build`：只构建 HAP，不访问模拟器或真机。
- `./run.sh dev`：构建、部署并启动当前应用；日常开发使用此命令。
- `./run.sh test [quick|ui|all|feature <功能 ID>]`：执行分层测试并归档结构化证据。
- `./run.sh resume`：兼容人工恢复：先显示恢复上下文，再执行 `dev`。

`run.sh --help` 是公共命令行行为的即时说明。修改 `run.sh` 或 `scripts/` 前，阅读 `scripts/AGENTS.md`；本机环境、手动操作与排障见 [开发运行手册](docs/开发运行手册.md)。

## 工程信息的归位

- 已验证的工程与本机运行基线只写在 [开发运行手册](docs/开发运行手册.md)，避免在本指南中复制会变化的设备、SDK 与部署细节。
- `scripts/README.md` 只提供脚本地图；脚本修改边界与验证矩阵只写在 `scripts/AGENTS.md`。
