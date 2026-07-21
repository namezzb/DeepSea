# DeepSea 开发进度

这是交给下一个上下文窗口或下一个 agent 的交接文件。当前焦点区块必须简短、可验证；详细代码历史看 Git，长期经验看 `memory.md`。

<!-- harness:current-start -->
## 当前焦点

- 当前功能：`F-003` — 竖屏浅海电影级黄金切片（G1）。
- 状态：`implemented/partial`。当前是可扩展的实时三维浅海基座，不再是 2.5D 场景：10 种/22 个离线生物、5 类运动、位移海床、动态焦散/水面、13 个海扇、42 株海草、摄影测量 PBR 珊瑚、项目自产水下 PMREM 辐照环境、动态光照和四层视差均已接入；高分辨率导演图只作为最远动态 shader 层。主角已由 660 面 Grouper 升级为 3864 面 CC0 尖吻鲈并保留内嵌 PBR，8 种鱼具备尾部体波和程序化胸鳍运动，转向使用平滑四元数且不再整体缩放脉冲。机器验收已通过，仍需用户查看真机连续画面确认“游动与整体真实感”，因此不得标为 verified。
- 最近验证：2026-07-21 — 最终仓库状态以 `DEEPSEA_HDC_TARGET=2MM0223A26000093 ./run.sh test feature F-003` 在 HUAWEI Mate 60 Pro 全量通过：Hypium/ArkXTest 2/2、运动探针 `336 -> 561`、motion-settled 46 fps、10/10 种产生位移且入镜、12 张连续帧为 12 个唯一哈希，3864 面 PBR 主角和 8 种程序化鱼鳍动画进入报告，shader/WebGL/资源/网络禁止日志无命中；报告确认 CSS `388×837`、设备 DPR 3.25、渲染 DPR 1.7、drawing buffer `659×1422` 与项目自产水下 PMREM。此前背靠背热态 24–25 fps 仍只作为 F-004 风险。最终回归证据在 `artifacts/test-runs/20260721-131813-feature-F-003/`。
- 工程与目标：`app/` 为 ArkTS Empty Ability；`runtimeOS=HarmonyOS`、目标 API 24、兼容 API 23。G0 实体目标为 HUAWEI Mate 60 Pro（ALN-AL80，HarmonyOS 6.1.0.115，Maleoon 910）；`Pura 90` 模拟器只用于工程链路，不是图形性能目标。
- 开发运行器：`build`、`dev` 与设备测试均先调用 `scripts/build-web.sh` 刷新 ArkWeb bundle，再构建 HAP；当前所有验收命令必须显式设置 `DEEPSEA_HDC_TARGET=2MM0223A26000093`。运行证据写入被 Git 忽略的 `artifacts/test-runs/`。
- 鸿蒙调研入口：项目 skill 为 `.agents/skills/harmonyos-research/`，用于 ArkTS、HarmonyOS API、官方 Samples/Codelabs、OpenHarmony 底层资料与优秀开源实现的版本化检索；关键结论仍须进入编译或真机验证。
- 下一步：用户在 Mate 60 Pro 上评审最终连续画面，或对照 `artifacts/test-runs/20260721-131813-feature-F-003/screenshot.jpeg` 与 `motion-frames/` 提出最多三个具体差异；通过后才把 F-003 标为 verified。随后由 F-004/G2 单独验证 10–15 分钟热稳定和动态分辨率预算，不把本轮短切片或连续压力复测外推为 G2 结论。
<!-- harness:current-end -->

## 阻塞项与待定决策

- 当前 G0 使用 Mate 60 Pro；若最终答辩机更换，F-002 必须在新机复跑，当前 `phone_all_arm` 模拟器仍只用于工程链路验证。
- 首版三维性能预算必须在 `F-004` 用代表性黄金切片验证，不能由 G0 的短时诊断 fps、模拟器或桌面帧率外推。
- G1 已是实时三维基座，但最远背景仍使用导演图来维持单一竖屏镜头的珊瑚密度，不证明任意自由镜头或四带完整大场景有同等细节。当前主角尖吻鲈为 CC0；其余 OceanViz 生物和海扇按 EUPL-1.2 保留随包许可、固定源 commit、Blender 源入口与派生记录。正式发布前仍需合规复核，用户视觉签字前 F-003 保持 partial。

## 已验证基线

- 产品范围已收束在 `docs/design/bioluminescent-editorial-ui-review/深境-PRD-v1.0.md`；同目录界面图是视觉探索稿，不替代交互规格或真机验证。
- 产品术语唯一口径在 `CONTEXT.md`。
- 珊瑚花园的生态行为方向必须先经过目标设备 Spike，才能扩大到其他生态带。

## 最近节点

- 2026-07-15 — 建立并验证长周期 harness：功能注册表、恢复 Hook、状态契约与本地 Git 工作流。详细实现历史以 Git 为准。
- 2026-07-16 — F-001 完成 ArkTS 工程、HDC 部署和一次性模拟器生命周期验证；模拟器按用户要求保持关闭。
- 2026-07-16 — 收敛运行文档职责：根 `AGENTS.md` 保留导航与约束，`scripts/AGENTS.md` 管理脚本局部规则，`docs/开发运行手册.md` 记录已验证环境与人工操作。
- 2026-07-16 — 将隔离实验验证出的通用开发—测试—验证—修复 harness 同步到主仓：宿主 Hypium、真机 ArkXTest、报告解析、双 UI 快照、截图/进程/日志证据、可选运动探针和受控失败自测；未合入实验场景资产，也未改变 `features.json` 状态。
- 2026-07-16 — 新增项目级 `harmonyos-research` skill，并用独立子 agent 以 ArkGraphics3D GLB 动画问题做压力测试与回归；已验证项目 skill 自动发现、API 23/24 上下文、本机 SDK 窄 lane 检索、声明注解上下文、Gitee MCP 降级、开源候选退出规则和 Git worktree 审计。
- 2026-07-17 — 将用户选定的“生物发光科学编辑”界面方向整理到 `docs/design/bioluminescent-editorial-ui-review/`：保存 5 张界面总览图、PRD v1.0 副本与评审索引；这些图片是视觉探索稿，不改变 F-002 状态，也不替代交互规格或真机 Spike。
- 2026-07-17 — 将上述目录内 `深境-PRD-v1.0.md` 设为产品定义唯一事实源；同步更新根 README、根 AGENTS、竞赛策略与进度引用，并移除旧位置的重复 PRD，避免双份内容漂移。
- 2026-07-17 — 将 Web 3D 首版与后续鸿蒙原生演进收束为“可替换渲染层”；同时把科学身份、来源、许可、国内可获取性、离线固化和模型审校加入 PRD、术语与功能验收，明确非商业或授权不明资源不得进入发布构建。
- 2026-07-17 — 新建 `prototypes/deepsea-shallows/`（R3F 重写）：序章+下潜+光之浅海观察域全链路，真实 GLB 资产（CC0/CC-BY 登记入册）+ 程序化镰鱼/海扇，有界环视与有限推移、三类观察卡、科学资料展开、问一问占位、声景；旧原型 `prototypes/threejs-coral-garden/` 按原型区约定删除，结论回写该目录 `NOTES.md`。
- 2026-07-17 — 根据用户真实感评审审计 R3F、资产与 HarmonyOS 图形能力：确认当前原型只通过交互/装载验证，视觉真实感未通过；Three.js 官方能力并未成为已证实瓶颈，ArkWeb 目标真机承载能力仍未验证。研究结论、证据矩阵、三层门禁与切换条件写入 `docs/research/2026-07-17-shallows-rendering-feasibility/`。
- 2026-07-17 — 将恢复 harness 同步到已调整的 `SessionStart(startup|compact)` Hook：校验器、行为测试、Agent 导航与调研文档不再把人工 `./run.sh resume` 当作自动 Hook 来源；`scripts/test-codex-hooks.sh`、`./run.sh check` 与 `./run.sh status` 均通过。
- 2026-07-20 — 根据 PRD、CONTEXT、ADR 与 feature-registry 最佳实践，将 `features.json` 升级为 schema v2：拆为 44 项垂直产品结果、技术基础、Spike 与发布门禁；新增独立 JSON Schema、旧 ID 映射、明确范围外内容、来源引用和结构化验收情境，并同步加强 harness 校验。
- 2026-07-20 — 基于 HarmonyOS API 24 工程上下文、华为官方分层／模块化指南和 DDD 资料，接受 feature-first 模块化单体 + DDD-lite + Ports and Adapters：技术栈与架构红线写入根 `AGENTS.md`，完整依赖、目录、渲染端口和 HAP/HAR/HSP 拆分阈值写入 ADR 0006；调研证据 9 条通过校验、0 warning，`./run.sh check` 通过；当前 F-002 优先级与未执行状态不变。
- 2026-07-20 — F-002/G0 在 Mate 60 Pro 完成：修复 `$rawfile` 页面子资源的 `resource://` CORS，改为私有 HTTPS 同源 + ArkTS 全量离线拦截；WebGL2、GLB、KTX2/Basis、三次异步往返、点选、反向调用和前后台恢复均通过。`./run.sh test feature F-002` 2/2 通过、运动探针 `185 -> 372`；正式焦点切换到 F-003。
- 2026-07-20 — F-003/G1 完成首个真机可评审实现：采用仓内自产视觉方向底板 + Three.js 实时形变鱼/鱼群/PBR 边缘珊瑚/水下光学，修复 ArkWeb 图片权限、私有同源 404、CSP blob 纹理和 WASM 边界；最终真机门禁 2/2、运动探针 `77 -> 264`、纹理截图通过。状态保持 implemented/partial，等待用户 95% 美学评审。
- 2026-07-20 — F-003/G1 第二轮真机收敛：启用沉浸式全屏，移除重复轨道、常显热点和低模珊瑚，按 OceanViz 方法修正鱼尾/脊柱形变、方向与群游分组，以 Smithsonian CC0 100k/2K 摄影测量珊瑚替代风格化低模；真机门禁 2/2、运动探针 `37 -> 285`、截图与 baseColor/normal/AO 载荷通过，仍待用户 95% 美学签字。
- 2026-07-20 — F-003/G1 第三轮真机收敛：以 OceanViz EUPL-1.2 Grouper 的 660 面网格和摄影式 baseColor/normal/roughness 替换近景银灰 Barramundi，保留 21 条 CC0 Barramundi 作为远景实例鱼群；主鱼按设计压暗、朝场景内并在左边缘裁切。最终真机门禁 2/2、运动探针 `26 -> 273`、3 个离线 GLB 与 PBR 纹理链路通过，仍待用户 95% 美学签字。
- 2026-07-20 — F-003/G1 高分辨率真实底板收敛：以 NPS Public Domain `Seafan` 的 4912×7360 原图生成 1800×2700 WebP，真机 A/B 淘汰居中裁切和 `Coral Wall` 候选，最终采用左对齐构图；同时收窄并放大三组暖色实例鱼，把 Smithsonian 摄影测量珊瑚移到右下前景。最终真机门禁 2/2、运动探针 `7 -> 142`、截图与全部离线载荷通过，仍待用户 95% 美学签字。
- 2026-07-20 — F-003/G1 设计语言收敛：只在 NPS 实拍底板启用设计稿右侧深度导轨，避免 `plate=design` A/B 出现双轨；实拍底板轻量压暗并叠加深海蓝和局部暖珊瑚分级，保持摄影纹理。最终真机门禁 2/2、运动探针 `90 -> 276`、1260×2720 截图通过，仍待用户 95% 美学签字。
- 2026-07-20 — F-003/G1 多源资产与构图收敛：补检 NOAA、Florida Keys NMS 与 Wikimedia Commons，并用三轮 Mate 60 Pro A/B 淘汰设计色彩叠层、低分辨率 NOAA 全屏图和 NPS/NOAA 合成图；最终保留单张 NPS 高分辨率实拍，放大并向画内移动 Grouper 主角鱼。真机门禁 2/2、运动探针 `7 -> 141`、1260×2720 截图通过，仍待用户 95% 美学签字。
- 2026-07-20 — F-003/G1 设计优先默认镜头：新增 CSIRO、NOAA Portal、Wikimedia 与 Smithsonian 检索仍无合格单张实拍后，将项目自产设计底板设为默认以恢复深蓝/橙色主视觉，保留 NPS 实拍为 A/B；OceanViz PBR 主鱼提高不透明度与粗糙度并压为青灰。真机门禁 2/2、运动探针 `26 -> 211`、1260×2720 截图通过，仍待用户 95% 美学签字。
- 2026-07-20 — F-003/G1 高分辨率设计同构写实底板：以设计 01 右上浅海分镜为构图和色彩参考，通过 OpenAI 内置 imagegen 生成 `864×1821` 项目自产底板并转换为随包 WebP，保留原设计和 NPS 两个 A/B 回退；Mate 60 Pro 真机门禁 2/2、运动探针 `29 -> 216`、1260×2720 截图通过。该方案解决旧裁切源像素与目标构图冲突，但不是自由镜头全三维生态，仍待用户 95% 美学签字。
- 2026-07-20 — F-003/G1 主角鱼材质收敛：审查 OceanViz 同库 Damselfish、Mahi Mahi 和 Parrotfish 后保留完整 2K PBR Grouper，把主角改为完全不透明、启用深度写入并压成深水青灰，消除旧版透底白腹；Mate 60 Pro 真机门禁 2/2、运动探针 `25 -> 212`、1260×2720 截图通过，仍待用户 95% 美学签字。
- 2026-07-21 — F-003/G1 从单主鱼/实例鱼/远景底板升级为实时三维生态基座：固定 OceanViz EUPL-1.2 commit 扩展到 10 种/22 个生物，加入物种化形变与两类骨骼动画、位移海床、动态水面/焦散、海扇和海草；明确 `img2threejs` 不是图生 3D 引擎，只采用其分阶段视觉门禁。运行器同步固化 Vite 先构建和语义就绪等待，最终 Mate 60 Pro 全量通过、运动探针 `268 -> 391`、10/10 位移、稳定阶段 45 fps；仍待用户连续画面签字。
- 2026-07-21 — F-003/G1 游姿与真机评审证据收敛：修正 SkinnedMesh 缩放前平移导致的骨骼模型偏心，8 个鱼类 GLB 的顶点端面共同证明尾鳍位于归一化后的 `-X`，据此把 shader 形变从鱼头改回尾鳍；鱼群改为同向紧相位巡游、尾频按物种分布为 1.15–3.8 Hz、常规鱼俯仰限制约 18°，软珊瑚与海草按对象错相摆动。runner 新增约 10–15 秒的 12 帧真机序列并拒绝低于 6 个唯一哈希；最终 Mate 60 Pro 2/2、运动探针 `141 -> 266`、46 fps、10/10 位移与入镜，仍待用户视觉签字。
- 2026-07-21 — F-003/G1 真机栅格预算审计：运行报告新增 CSS 视口、设备/渲染 DPR、drawing buffer 与物理像素覆盖率。Mate 60 Pro 实测 CSS `388×837`、设备 DPR 3.25；2.0× 为 `776×1674`、1.85× 为 `717×1548`，连续阶段约 20–24 fps，均被淘汰；恢复 1.7× 安全基线。连续多轮压力复测同时暴露热态降频，归入 F-004/G2，不把短时或热态单点 fps 当长期预算。
- 2026-07-21 — F-003/G1 鱼体精细度与水下光照收敛：主角升级为 3864 面 CC0 BarramundiFish 内嵌 PBR，8 种鱼加入程序化胸鳍、固定体型与平滑转向；用项目自产水下 PMREM 替换造成白色棚拍条纹的 RoomEnvironment。运动门禁从固定延时改为按真实渲染进度重试，修复冷启动/后台时 0/10 误报。Mate 60 Pro 最终 2/2、运动探针 `336 -> 561`、motion-settled 46 fps、10/10 位移与入镜、12/12 连续帧唯一，仍待用户视觉签字。
