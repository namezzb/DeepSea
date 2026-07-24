# DeepSea 开发进度

这是交给下一个上下文窗口或下一个 agent 的交接文件。当前焦点区块必须简短、可验证；详细代码历史看 Git，长期经验看 `memory.md`。

<!-- harness:current-start -->
## 当前焦点

- 当前功能：`F-061` — 将普通相遇留住此刻；已实现，等待统一视觉验收。
- 状态：2026-07-24 — 先通过 `bash -n scripts/test.sh`、宿主 ArkTS/Hypium 22/22、`./run.sh check`、`./run.sh test quick` 和 `node --check app/web/arkweb-g1/src/main.js`，再按当前 HDC 策略在实体目标不可用时使用 Pura 90 模拟器执行 `DEEPSEA_HDC_TARGET=127.0.0.1:5555 DEEPSEA_ALLOW_SIMULATOR_FEATURE=1 ./run.sh test feature F-061`；工件 `artifacts/test-runs/20260724-124735-simulator-feature-F-061/` 标记 `test_target_kind=simulator`、`physical_device_evidence=false`，ArkXTest `DeepSeaF061KeptMomentTest` 1/1 通过，运动探针 154→296，F-061 运行证据契约通过。真实 UI 交互证明普通观察可主动留住此刻、重复提交稳定回到已存在，不把它呈现为图鉴或媒体；未批准前不标 `verified`，真机恢复后补同一行为回归。用户要求只允许 F-050–F-053 离线能力后置；视觉评审继续统一排队且不阻塞下一 feature。
- F-011 已完成：2026-07-23 — 新增纯 ArkTS 四带首潜路线（0–6000m 连续、建议 8–10 分钟、每带可停留），复用已验证的 F-031–F-034 真实 Three.js 转场，不引入进度条、任务、奖励或强制镜头。`DEEPSEA_HDC_TARGET=FMRGK24522000171 ./run.sh test feature F-011` 在 HUAWEI Mate 60 Pro（ALN-AL00，HarmonyOS 6.1.0.117 / API 23）通过，工件 `artifacts/test-runs/20260723-190251-feature-F-011/`：Hypium 18/18、ArkXTest 1/1；四次真实纵向手势在 3416 / 16605 / 30234 / 44076ms 依次到达浅海／暮光／午夜／深渊。快速 44076ms 完成被明确记录为 `shorter-than-target`，证明目标时长是观察建议而非等待门槛；路线层 camera/task/reward directives 均为 0，各带渲染器的三类强制控制写入也均为 0。
- 路线与发布边界：F-073 不再依赖延期语音，仍验证所有已实现核心路径的零预授权；F-080/F-090 从本轮核心资源和闭环中排除 F-050–F-053 的延期问答，F-091 改为内部竞赛资格与未来公开发布资格分离。专项视觉验收继续统一排队但不阻断实现；`verified` 仍必须等待用户视觉批准。
- F-013 已完成：与 F-010 首潜重播隔离，新增当前稳定观察域的临时操作提示会话；在暮光漂流的真实横向拖动、纵向拖动和生命点选依序完成，纵向动作被提示会话消费，未进入午夜。Mate 60 Pro 的 `artifacts/test-runs/20260723-194437-feature-F-013/` 通过：Hypium 19/19、ArkXTest 1/1，视觉评审已排入统一队列。
- F-020 已完成：新增纯 ArkTS 会话态连续深度导航、application renderer port、ArkWeb adapter 与独立 composition；每一带只在真实 settled 回调后记录本次会话已抵达状态，深度仪只提供连续深度语义，不创建航迹、不重置 F-010。Mate 60 Pro（HDC `FMRGK24522000171`）的直接 ArkXTest 通过：`artifacts/test-runs/20260723-210000-manual-F-020/ui-test.log` 为 1/1，`hilog-ui-test.log` 记录四带依次到达、深渊→暮光重访、生态重新进入、再次展开／收起和零自动镜头／选择写入。视觉评审已排入统一队列。
- F-021 实现：新增探索 feature 的纯 ArkTS 深度切片会话、use case/renderer port、ArkWeb adapter 与 composition；入口仅为已展开 F-020 内的当前带节点，切片浏览保持原 scene、zone、view revision、yaw 与距离，关闭时精确返回。`node --check app/web/arkweb-g1/src/main.js`、`./run.sh check`、ohosTest HAP 构建与 `./run.sh test quick` 均通过；完整模拟器功能回归见上述 `20260724-095932-simulator-feature-F-021/`。
- 当前基线：此前 `./run.sh build`、`./run.sh test quick`、`scripts/test-test-harness.sh`、F-011 与 F-013 真机全链路均通过；F-020 的签名 HAP 构建和直接真机 ArkXTest 已通过，完成归档后 `./run.sh check` 也通过。实体目标保持 HDC `FMRGK24522000171`；目标在线时用真机，否则按用户策略用模拟器并明确标记证据边界。
- 下一步：注册表当前候选为 `F-062`（退出后续潜与有变化的重访）；`F-060` 与 `F-061` 已实现且都进入统一视觉队列，`F-041` 已验证。继续一次只处理一个垂直切片；F-004 性能优化继续按用户指令后置。手机恢复可用时补 F-021 与 F-060/F-061 的真机行为回归，统一视觉审批继续排队且不阻塞下一 feature。
<!-- harness:current-end -->

## 阻塞项与待定决策

- 当前 ALN-AL00 已分别通过 F-002/G0（`20260721-165009`）与 F-003/G1（`20260721-171325`）；若最终答辩机再次更换，两项都必须在新机复跑，当前 `phone_all_arm` 模拟器仍只用于工程链路验证。
- 首版三维性能预算仍必须在 `F-004` 用代表性黄金切片验证，不能由 G0 的短时诊断 fps、模拟器或桌面帧率外推；但依据用户 2026-07-22 的直接指令，性能优化后置到核心功能完成之后。
- G1 已是经用户确认路线的实时三维基座，但最远背景仍使用导演图维持单一竖屏镜头的珊瑚密度，不证明任意自由镜头或四带完整大场景有同等细节。当前骨骼鲨鱼已跑通近景技术路线，但为 CC BY-NC 内部竞赛资产；发布前必须采购授权或等价替换。6 种低面数 OceanViz 鱼仍只有 346–787 源 triangles，其余 OceanViz 生物和海扇按 EUPL-1.2 保留固定源 commit、源入口与派生记录。
- F-020 的 `./run.sh test feature F-020` 包装器曾在宿主 Hypium 报告 20/20 后被 DevEco Previewer 命令管道卡住；这不是产品或真机用例失败，已改用签名 HAP + 固定实体目标的直接 ArkXTest 取得 1/1 证据。后续需要单独修复该 harness 收尾问题，但它不阻塞 F-021。
- F-021 尚待补充当前目标真机的同一回归；目标在线且已解锁时优先真机，否则按用户策略回退 Pura 90，并将工件明确标为 simulator，不能替代真机或视觉验收。
- F-060 尚待补充当前目标真机的同一航迹记录／深度仪回访回归；当前模拟器证据只证明开发就绪，不替代真机、性能或统一视觉验收。

## 已验证基线

- 产品范围已收束在 `docs/design/bioluminescent-editorial-ui-review/深境-PRD-v1.0.md`；同目录界面图是视觉探索稿，不替代交互规格或真机验证。
- 产品术语唯一口径在 `CONTEXT.md`。
- 珊瑚花园的生态行为方向必须先经过目标设备 Spike，才能扩大到其他生态带。

## 最近节点

- 2026-07-24 — F-061 将普通相遇留住此刻完成：新增 observation memory contract、kept-moment voyage node、ArkWeb memory action 与独立 device test；`./run.sh test feature F-061` 在 Pura 90 模拟器通过，工件 `artifacts/test-runs/20260724-124735-simulator-feature-F-061/` 标记 `test_target_kind=simulator`、`physical_device_evidence=false`，ArkXTest `DeepSeaF061KeptMomentTest` 1/1，运动探针 154→296。feature runner 已在部署前清 bundle data，避免 simulator 上上一轮航迹污染本轮验证；`DEEPSEA_F061_MOMENT_RECORDED` / `ALREADY_PRESENT` 都被日志门禁覆盖，视觉评审排入统一队列。

- 2026-07-24 — F-060 自动形成的非收集式深境航迹完成：新增 voyage 的纯 ArkTS domain/application/ports、ArkData 本地持久化、ArkWeb 航迹投影与独立 composition；生态 settled 和 F-030 编排的关键相遇各自只保留稀疏节点，按稳定事件／环境去重，不引入完成率、稀有度、奖励、成就、任务或媒体导出。宿主 Hypium 22/22、Pura 90 模拟器 ArkXTest 1/1、运动探针 130→266 与 F-060 运行契约通过；真实深度仪航迹节点回望浅海并回到同一生态，视觉评审排入 `v1-unified-visual-review`，真机恢复后需补同一回归。

- 2026-07-23 — F-020 连续深度仪与主生态带重访完成：建立只保留本次进程已抵达带的导航会话，真实四带 settled 后才开放右缘深度仪；深渊静域中选择暮光漂流会直接切换已加载的真实 Three.js 系统、重新进入暮光生态且不重放首潜。Mate 60 Pro 的签名 HAP 直接 ArkXTest 通过（1/1）：86m／620m／1680m／4820m 均依序落账，`abyssal-stillness → twilight-drift` 保持 `visited=4`，相机和自动选择写入均为 0，随后能够再次展开／收起。`ui-test.log`、`hilog-ui-test.log` 和 1260×2720 真机截图归档于 `artifacts/test-runs/20260723-210000-manual-F-020/`；视觉审批排入 `v1-unified-visual-review`，焦点切换至 F-021。
- 2026-07-23 — F-013 当前观察域操作提示重播完成：新增 journey 的纯 ArkTS 提示会话、application contract/use case、ArkWeb renderer adapter 与独立 composition，不复用会重置浅海的 F-010。Mate 60 Pro 的 `artifacts/test-runs/20260723-194437-feature-F-013/` 通过：Hypium 19/19、ArkXTest 1/1；真实进入并稳定停留暮光漂流后，从可见“设置 · 操作提示”依序完成环视、被提示会话消费的纵向手势与玻璃乌贼点选。日志精确记录 `orbit → descend → focus → completed`，禁止的 F-033 午夜入口不存在，仍为暮光漂流。视觉评审排入 `v1-unified-visual-review`，焦点切换至 F-020。
- 2026-07-23 — F-011 四带引导式首潜完成：新增 journey 的纯 ArkTS 领域路线、application contract/use case 与无外部 adapter 的 composition；首次有效下潜后才启动，四个生态带各自在真实稳定事件后严格按顺序落账。Mate 60 Pro 的 `artifacts/test-runs/20260723-190251-feature-F-011/` 通过：Hypium 18/18、ArkXTest 1/1、真实 UI 四次竖向手势 62.832 秒完成；路线深度严格为 0–200／200–1000／1000–4000／4000–6000m，建议 480000–600000ms，实际 44076ms 被接受为非强制的 `shorter-than-target`，相机／任务／奖励路线指令全为 0。视觉评审排入 `v1-unified-visual-review`，焦点切换至 F-013。
- 2026-07-23 — F-034 深渊静域完成：修复两个已被真机证实的合同边界（环境现象不能伪装为生态对象／镜头目标；全局光影没有对象目标）以及慢粒子包装对象访问错误；`./run.sh build`、`./run.sh check`、`./run.sh test quick`、Three.js 地形烟测和 Mate 60 Pro F-034 全链路均通过。工件 `artifacts/test-runs/20260723-184423-feature-F-034/` 记录第四次真实下潜 351px、5605ms、2 种／3 个生命体／7 个地形主体、三类强制控制为 0，并验证鲨形剪影与压力脊的完整观察—科学资料路径；视觉审批仍排队，焦点切换至 F-011。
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
- 2026-07-21 — F-003/G1 动态真实感与证据门禁收敛：鱼尾/胸鳍改由路线速度、转向和滑行状态驱动，移除点选累乘体型；背景加入双尺度折射流和移动辐照。runner 用 6 个真机时刻验证尾频实测跨度与标题上方纯水域变化，拒绝了背景偏静的一轮后增强实现；最终 Mate 60 Pro 2/2、尾频跨度 0.372、纯水域动态 4/5 组通过、12/12 帧唯一，仍待用户视觉签字。
- 2026-07-21 — F-003/G1 鱼群可读性与真机连续评审收敛：雀鲷/鳀鱼/沙丁鱼扩为 4/6/6 条，场景总量增至 27，并让 8 种鱼用真实 baseColor 驱动克制后向散射；Mate 60 Pro 2/2、10/10 位移与入镜、尾频跨度 0.350、纯水域动态 4/5、12/12 帧唯一。新增 `./run.sh review F-003` 严格拒绝模拟器，官方系统录屏实跑得到 13.866 秒、890×1920 的连续 MP4；7 种非主角鱼仍为 346–787 面，保持 partial 等待用户视觉签字。
- 2026-07-21 — F-003/G1 生物力学游姿收敛：6 种鱼采用后向传播的 body-caudal 体波，雀鲷与鹦嘴鱼采用胸鳍主推进，全部叠加 burst–coast、路线/转向耦合力度和有符号侧倾；没有接纳 img2threejs、Hunyuan3D-2、Stable Fast 3D 或社区低模候选为发布资产。Mate 60 Pro 最终 2/2、10/10 位移与入镜、42 次 burst–coast 切换、最大侧倾 16.04°、纯水域动态 4/5；最新 13.460 秒连续真机录屏已归档，仍待用户视觉签字。
- 2026-07-21 — F-003/G1 新真机迁移：目标切换到另一台 Mate 60 Pro（ALN-AL00，HarmonyOS 6.1.0.117 / API 23）；先由两轮 `9568423` 安装拒绝证明 HDC 授权不等于 Profile 设备授权，刷新 DevEco 自动签名后完整测试通过。新机最终 2/2、42 fps、10/10 位移与入镜、12/12 帧唯一、尾部/胸鳍力度跨度 0.781/0.818、纯水域动态 3/5；13.396 秒连续 MP4 已归档。旧 ALN-AL80 结果降级为历史回归，F-003 仍待用户视觉签字。
- 2026-07-21 — F-003/G1 水下鱼体光学收敛：拒绝了机器门禁虽通过、主鱼仍近黑且有白色背部条纹的第一版，最终让 8 种鱼使用 source-albedo 驱动的视角散射，并对主鱼约束环境反射、粗糙度与镜面峰值；新 ALN-AL00 最终 2/2、运动探针 `114 -> 231`、12/12 帧唯一、纯水域动态 3/5。连续画面抽查通过本轮暗部/白条目标，13.695 秒真机 MP4 已归档；源模型解剖与用户电影级签字仍未完成。录屏 runner 同时为 Spotlight 索引延迟增加同步 test-import 兜底，并经真实复录通过。
- 2026-07-22 — F-003/G1 骨骼主角路线跑通：淘汰虽有 152333 面但静态、粗糙且截断的摄影测量鹦嘴鱼，改用 DigitalLife3D 加勒比礁鲨的完整 PBR/蒙皮/动画 GLB；渲染层保留分部材质、汇总全模型 21200 面，并按 `-X` 模型前向修正游动方向。新 ALN-AL00 完整门禁通过、10/10 位移且入镜、连续帧确认整鱼可读；13.354 秒真机 MP4 已归档。该资产仅限内部非商业竞赛，F-003 仍待用户视觉签字。
- 2026-07-22 — F-003/G1 正式收口：用户在确认完整 Rigged PBR GLB 及其资产路线后明确表示“路线确定”，与现有 13.354 秒真机视频和全量自动化证据共同覆盖 AC-01/AC-02/AC-03；注册表更新为 `verified/passed`。该结论是 Spike 的继续路线，不外推 G2、发布授权或四带产品完成度；当前焦点切换到 F-004。
- 2026-07-22 — F-004/G2 先行诊断：建立 10–15 分钟真机时序、双进程 PSS、ThermalService 温区、CPU 频率、点选和前后台恢复证据链；600 秒实测无崩溃、无 PSS 增长、温度未超当前门限，但热态持续帧时间未过。用户要求优先实现全部产品功能，故不继续当前性能优化；F-004 以 `implemented/partial` 后置到 F-080 后，焦点切换至 F-005。
- 2026-07-22 — F-005 场景契约完成：建立纯 ArkTS SceneDocument 校验、光之浅海示例、OceanRenderer port、ArkWeb adapter 与组合根；真机场景装配和鲨鱼热点命中均仅经 versioned envelope、sceneId/objectId 回到业务层。Mate 60 Pro 2/2、运动探针 69→162、双快照和禁止日志门禁通过；当前焦点切换至 F-006。
- 2026-07-22 — 修复 Codex `SessionStart` 的 15 秒超时：根因是 `SessionStart -> status -> Hook 回归测试 -> PreCompact -> check` 的公共运行器递归。两个 Hook 改为只做功能注册表、当前焦点与 Hook 配置的快速一致性检查；静态门禁禁止再次调用公共运行器，行为测试要求两个 Hook 各自低于 8 秒。真实 `SessionStart` 命令三次为 1169、1123、988 ms；`scripts/test-codex-hooks.sh`、`./run.sh check` 与 `./run.sh status` 均通过。
- 2026-07-22 — F-006 可追溯内容资产登记完成：建立版本化登记 schema、当前浅海 10 个分类／10 个资产／40 个随包文件的逐路径清单，以及日常内部构建与 release 资格两级门禁。完整重点物种 fixture 可发布；缺字段、NC、禁止修改、未知许可与禁止再分发均被精确拒绝。当前加勒比礁鲨和待审核资产继续可作为内部原型输入，但 `DEEPSEA_CONTENT_BUILD_TARGET=release ./scripts/build.sh` 会在 HAP 构建前失败关闭。Mate 60 Pro 的 F-006 全量验收通过：Hypium 3/3、ArkXTest 2/2、运行证据与内容回归均通过；焦点切换至 F-010。
- 2026-07-22 — F-010 直接入海序章与第一次下潜提示完成：首次打开无登录、无权限或功能大厅，用户只看见明亮浅海、光粒子与一行克制提示；有效纵向拖动使提示立即淡出并揭示实时珊瑚与完整鲨鱼。初版 ArkWeb localStorage 在强制停止后重置，真机证据暴露该缺陷后改为 ArkData `Preferences.put + flush` 作为进度端口，渲染器退回纯呈现 adapter。Mate 60 Pro 全量验收通过：Hypium 4/4、ArkXTest 3/3、真实手势完成、强制停止重启后双 UI 快照均显示完成状态，运动探针 110→204，1260×2720 截图已归档于 `artifacts/test-runs/20260722-165251-feature-F-010/`；焦点切换至 F-012。
- 2026-07-22 — F-012 生态观察域局部环视与靠近控制完成：引入纯 ArkTS 的局部观察空间、应用端 renderer port 和 ArkWeb 相机 adapter；单指横向拖动只在 `light-shallows` 的 ±24° 局部轨道内移动，纵向靠近限制为 6.6–8.6，没有角色、驾驶舱或跨海域自由飞行。Mate 60 Pro 全量验收通过：Hypium 5/5、ArkXTest 4/4，真实横向拖动得到 `yaw=-24.00`、`yaw-left` 边界事件；强制停止重启后局部环视重新装配，运动探针 103→208，1260×2720 截图已归档于 `artifacts/test-runs/20260722-171707-feature-F-012/`；焦点切换至 F-030。
- 2026-07-22 — F-030 分层生态行为与非强制观赏保障完成：以 feature-first DDD-lite 建立纯 ArkTS 的四层生态程序、有限 scene cue、ArkData 访问序号和 ArkWeb adapter；真实横向观察才触发 dwell，渲染侧连续可见 12 帧/1.1 秒后才上报呈现，禁止相机写入、自动选择和主角路线改写。Mate 60 Pro 全量验收通过：宿主 Hypium 6/6、ArkXTest 5/5；真实呈现为 39 帧，view/selection 不变且三类禁止写入皆为 0，两次强制停止并重启形成 visit=10/11 的不同路线变体，运动探针 132→254、1260×2720 截图通过。测试 runner 同时修复 UI 完成后默认约 15 分钟等待，并将手势事件与重访日志分快照归档后合并验证；焦点切换至 F-040。
- 2026-07-22 — F-040 直接点选、自然归属与观察聚焦完成：以 feature-first DDD-lite 建立主角／群体／环境候选的纯 ArkTS 归属规则、ArkWeb renderer port 和短时扫描／轻柔跟随 adapter；F-040 只接收用户主动点选，主角优先，双指缩放只在聚焦内生效，观察卡由后续 F-041 接入。Mate 60 Pro 全量验收通过：宿主 Hypium 7/7、ArkXTest 6/6，真实主角聚焦记录 `zoomGestures=9`、自动姿态写入 0、控制归还、未请求卡片且自然结束；同时修复 ArkWeb TouchEvent／PointerEvent 兼容路径把 pinch 尾部误当单指拖动，以及纵向首潜错误触发 F-030 dwell 的边界。运动探针 165→284、1260×2720 截图通过，证据在 `artifacts/test-runs/20260722-201423-feature-F-040/`；焦点切换至 F-041。
- 2026-07-22 — F-041 轻量观察卡与原处收起完成：观察 feature 内新增纯 ArkTS 卡片内容／收起规则和 ArkWeb renderer port，F-040 的自然完成事件才可生成 hero/group/phenomenon 卡片；底部薄卡显示名称、环境、一个特征及科学资料／问一问入口，空白点按或下滑只收起信息层、保持用户视角。Mate 60 Pro 全量验收通过：宿主 Hypium 8/8、ArkXTest 7/7；真实日志证明全部内容字段、主体无遮挡，以及 6 次空白点按／下滑的 view 13→13、18→18。完成契约还显式保留自动姿态写入为零、控制归还和未提前请求观察卡的已校验事实，日志不再硬编码这些证据。测试修复了前序点选自然完成后卡片会正确接管后续横向手势的共享会话边界，改为在下一个生态用例前真实收起并精确断言。证据在 `artifacts/test-runs/20260722-212752-feature-F-041/`；下一项为 F-042。
- 2026-07-22 — F-042 可追溯科学展开层完成：新增 knowledge feature 的纯 ArkTS 领域记录、应用端口、ArkWeb adapter 和组合根；observation 只通过公开的科学入口意图跨 feature 交接，随包记录以 `species.carcharhinus-perezi`、`source.fishbase.carcharhinus-perezi-depth` 连接 F-006 内容登记，不在运行时抓取外部网站。Mate 60 Pro 全量验收通过：Hypium 9/9、ArkXTest 8/8；真实卡片开启科学层，用户点击出处链接后关闭资料回到同一 card，日志记录同一 sheet/card 的 view 27→27。首次真机回归暴露静态坐标没有命中出处链接，改为从 ArkWeb 无障碍树真实点击链接/返回按钮后通过。证据在 `artifacts/test-runs/20260722-220051-feature-F-042/`；下一项为 F-050。
- 2026-07-22 — 新增独立本地 Agent 开发面板：通过 ./run.sh dashboard 在 127.0.0.1 启动只读 H5，集中显示 features.json 统计、当前焦点、依赖就绪队列、progress/memory 更新、Git 信号与功能详情；文件监听和同源 SSE 会在保存三份状态文件后自动刷新。node tools/agent-progress-dashboard/test-dashboard.mjs 已验证静态页、API、SSE 与 features.json 临时结构不完整后的自动恢复，./run.sh check 通过；该工具不进入 HAP，也不改变当前 F-006 焦点。
