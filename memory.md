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
- 症状：Codex `SessionStart` 报 `hook timed out after 15s`。原因：Hook 调用 `run.sh status/check`，而完整 harness 会再运行 Hook 回归测试，形成 `SessionStart -> status -> Hook test -> PreCompact -> check` 递归。规则：生命周期 Hook 只能调用快速、无递归的一致性检查；静态门禁禁止其调用公共运行器，并用独立计时测试保留至少 7 秒余量。证据：2026-07-22 三次真实 SessionStart 为 1169、1123、988 ms，`scripts/test-codex-hooks.sh` 与 `./run.sh check` 通过。
- 症状：Hook 快照测试出现 `printf: - : invalid option`。原因：Bash 的 `printf` 把以 `-` 开头的字面量误当作选项。规则：输出可能以 `-` 开头的固定文本时，使用 `printf '%s' '文本'` 或 `printf -- '文本'`。证据：2026-07-15 的 `scripts/test-codex-hooks.sh` 首次运行 stderr。
- 症状：Hook 快照将中文 Git 路径显示为 `\346...` 八进制转义。原因：Git 默认 `core.quotepath=true`。规则：面向中文恢复上下文的 Git 状态与 diff 命令使用 `git -c core.quotepath=false`。证据：2026-07-15 首次恢复包预览。
- 症状：脱离 DevEco Studio 直接调用 Hvigor 报 `Invalid value of 'DEVECO_SDK_HOME'` 或 `SDK component missing`。原因：Hvigor 需要 IDE 的 SDK 根目录，而不是 `hms` 或 `openharmony` 组件子目录。规则：本机脚本使用 `DEVECO_SDK_HOME=/Applications/DevEco-Studio.app/Contents/sdk` 与 `NODE_HOME=/Applications/DevEco-Studio.app/Contents/tools/node`，再执行实际 Hvigor 命令。证据：2026-07-16，错误路径两次失败；该组合构建 HAP 成功。
- 症状：终端构建只生成 `entry-default-unsigned.hap`，并提示跳过签名。原因：模板的 `signingConfigs` 为空。规则：不要因文件名含 `unsigned` 就假设不能部署；2026-07-16 已在本机 `Pura 90` 模拟器通过 `hdc install -r` 成功覆盖安装，并用 `aa start` 启动。若改为真机或改动签名配置，必须重新验证后再复用该结论。证据：2026-07-16 实际 HDC 安装与启动输出。
- 症状：部署脚本在应用已经启动后报 `BUNDLE_NAME…: unbound variable`。原因：Bash 在紧跟中文全角标点时会把 `$变量名` 继续解析为含非 ASCII 字节的变量名。规则：变量后紧跟中文文字或全角标点时，一律写作 `${变量名}`。证据：2026-07-16 `scripts/device.sh` 的启动完成日志。
- 症状：以普通后台作业启动 DevEco `Emulator -start` 后，模拟器在数秒内因 `Client heartbeat lost, exit` 正常退出。原因：模拟器 CLI 宿主负责心跳，随终端会话清理会失联。规则：需要在脚本返回后持续运行的本机模拟器，使用显式 `KeepAlive=false` 的 macOS LaunchAgent 托管，并以 HDC、应用 PID、服务状态及手动关闭后不重启四项验证；不要用会隐式常驻的 `launchctl submit`。证据：2026-07-16 `Pura 90/Log/Emulator.log`、一次性 LaunchAgent 启动成功与停止后 12 秒未重启。
- 症状：Pura 90 已在 HDC 中可见，ArkXTest 仍以 `10106102 device screen is locked` 拒绝启动，后续 `ensureEntryAbility` 可能只报空配置错误。原因：模拟器锁屏状态不由 HDC 在线状态表达。规则：本机模拟器功能回归前先确认主页已可见；若实例确认处于休眠，可发送 `uinput` 电源键唤醒并重新运行，不得把这类启动前失败归因于产品功能。证据：2026-07-23 F-031 首次模拟器回归失败；唤醒后 `20260723-132518-simulator-feature-F-031` ArkXTest 1/1 通过。
- 症状：Pura 90 的系统录屏服务返回有效格式的媒体 URI，但 `mediatool recv` 报 `open source media file failed`，导出的远端与本地 MP4 都是 0 bytes。原因：当前模拟器媒体库发布的录屏源文件不可读，URI 的存在不能证明可导出。规则：模拟器视觉审看先验证导出文件的真实字节数；若无效，改用 `uitest screenCap` 在同一真实手势前后采集连续 PNG，并清楚标为模拟器证据。证据：2026-07-23 F-031 的首次导出和三次延迟重试均为 0 bytes，`20260723-134524-f031-simulator-arrival-frames` 的 4 张有效 PNG 成功保留实际到达过程。
- 症状：未签名 HAP 可在模拟器安装，但 HUAWEI Mate 60 Pro 返回 `9568320 no signature file`。原因：模拟器与真机的签名门槛不同。规则：真机验证必须使用 DevEco 本机自动签名，并由脚本优先选择 `*-signed.hap`；签名配置、证书和密码不得提交或写入测试证据。证据：2026-07-16 真机首次拒绝未签名包，随后 signed 应用与 ohosTest HAP 均安装成功。
- 症状：ArkTS 单元断言失败时，Hvigor 外层仍可能显示任务完成或成功退出。原因：命令退出状态不足以表达 Hypium 断言结果。规则：宿主单测必须解析 `test_result.txt`，要求测试数与通过数大于零且 Failure/Error 都为零。证据：2026-07-16 隔离闭环的受控失败，以及主仓 `scripts/test.sh` 真实报告验证。
- 症状：`aa test` 的 shell 命令可能返回成功，但测试 Ability 已异常退出。原因：HDC/命令层成功不等于测试运行器成功。规则：设备测试必须同时解析 `OHOS_REPORT_RESULT` 的计数和 `TestFinished-ResultCode: 0`，再继续检查运行证据。证据：2026-07-16 隔离闭环受控失败；主仓真机 ArkXTest 1/1 报告通过。
- 症状：ArkWeb 用 `$rawfile(index.html)` 打开 Vite 页面时，HTML 可见但 `resource://rawfile` 下的 module script 与 CSS 被 `origin null` CORS 拒绝，且拦截回调收不到请求。原因：Chromium 在请求分发前拒绝不受支持的 scheme。规则：离线多资源 Web 应使用应用私有 HTTPS 同源地址，并由 `onInterceptRequest` 对入口及全部子资源返回 `$rawfile`、正确 MIME 和 CORS 响应；不得用真实网络兜底。证据：2026-07-20 Mate 60 Pro 的 F-002 首轮失败与 `20260720-125928-feature-F-002` 通过记录。
- 症状：持续动画页面的 ArkXTest 调用 `waitForIdle` 会耗尽超时，随后下一用例报 UiTest Driver 并发调用。原因：Three.js animation loop 使页面永远不进入 UI-idle。规则：动画页面改用有界 `delayMs` 加稳定语义锚点；设备测试 runner 为真实 UI 操作配置足够的单例超时，并仍解析完整报告。证据：2026-07-20 F-002 两次受控失败后，2/2 UiTest 与运动探针通过。
- 症状：私有 HTTPS 页面中的视觉底板在桌面可见，但 Mate 60 Pro 不发出对应图片拦截请求，G1 的 GLB 检查一直停在 `running`。原因：ArkWeb 的 `onlineImageAccess(false)` 会在 `onInterceptRequest` 前阻止 HTTP/HTTPS 图片，包括本应由 `$rawfile` 返回的私有同源图片。规则：私有 HTTPS 离线图片必须使用 `onlineImageAccess(true)`，同时用 CSP 限制为 `'self'`，并让 ArkTS 对私有源未知路径强制返回 404，不能依赖真实网络兜底。证据：2026-07-20 F-003 运行 `20260720-132900`、`20260720-133228` 失败，`20260720-134419` 通过。
- 症状：GLB 几何加载成功但鱼和珊瑚成为白模，KTX2 也曾永久停在 `running`。原因：GLTFLoader 会通过 `blob:` 连接解码 GLB 内嵌 WebP，Basis Worker 需要实例化 WASM；过严 CSP 分别阻断 `connect-src blob:` 和 WASM 执行。规则：这条 ArkWeb/Three.js 离线管线的 CSP 至少允许 `img-src blob:`、`connect-src blob:`、`worker-src blob:` 与 WASM 执行，并把必需 PBR 贴图存在性及 `Couldn't load texture` 日志写入门禁。证据：2026-07-20 F-003 真机白模截图 `20260720-133856`，修复后 `20260720-134419` 的纹理截图与运行契约通过。
- 症状：沉浸式应用的 UiTest 已结束且页面进程仍存在，随后证据采集却截到桌面；普通 `aa start` 没有把残留生命周期中的应用可靠切回前台。原因：测试 Ability 结束后的前台状态不能由应用 PID 或一次无状态启动命令推断。规则：设备 UI 测试通过后，运行证据采集必须先 `aa force-stop` 目标包，再全新 `aa start`，并用目标语义锚点、进程、双快照与截图共同证明前台状态。证据：2026-07-20 `20260720-140444-feature-F-003` 失败，修正后 `20260720-144515-feature-F-003` 通过。
- 症状：去掉常显热点后，ArkXTest 连续两次在 `hotspot.click()` 处得到空对象。原因：主角鱼沿左向路径跑出竖屏相机视锥，跟随鱼投影的 Web 按钮也移出可访问树；仅调整透明度不能修复几何可见性。规则：跟随动态对象的自动化交互目标必须保持在验收视锥内，并在真机 UI dump 中同时验证 `clickable=true`、非空屏幕 bounds 和稳定文本，再运行完整点选用例。证据：2026-07-20 `20260720-142326`、`20260720-142709` 失败，`20260720-144515` 2/2 通过。
- 症状：ArkWeb 源码中的 shader 已修复，但连续两次 Mate 60 Pro 复测仍出现相同旧 shader 错误。原因：Hvigor 只打包 `rawfile/g1`，旧运行器没有先执行 Vite，导致 `src/` 改动从未进入 HAP。规则：`build`、`dev` 与设备测试都必须先运行受控的 `scripts/build-web.sh` 刷新 ArkWeb 离线 bundle，再构建 HAP；不得把 HAP 构建成功等同于前端源码已打包。证据：2026-07-21 首轮旧 bundle 失败与显式 `npm run build` 后真机 shader 错误消失；该顺序已固化进三个公共流程。
- 症状：Mate 60 Pro 的 ArkXTest 2/2 已通过且页面稍后正常，但固定延时采集运行证据会间歇性报双 UI 快照缺少 `光之浅海`。原因：ArkWeb 子可访问树注册和重资产场景完成时间不固定；失败退出 trap 的第二次采集会覆盖首次早到快照，事后容易误判。规则：运行证据必须先轮询一个代表最终业务状态的稳定语义（F-003 为 `10 种生物均已产生可测三维运动`），命中后才采集双快照；不得用固定 `sleep` 猜就绪。证据：2026-07-21 `20260721-110543-feature-F-003` 早到失败，加入语义等待后 `20260721-111209-feature-F-003` 全量通过，等待 7 秒。
- 症状：F-003 已能正常完成三维加载，但 ArkXTest 在固定等待 2.2 秒后读取到“页面已加载，等待三维载荷”，导致第二用例失败。原因：重资产 ArkWeb 的完成时间会随冷启动与设备状态波动，固定延时不能作为就绪证明。规则：ArkXTest 中依赖异步载荷的断言必须用 `waitForComponent` 等待最终业务语义；`delayMs` 只允许作为有界预热，不能替代条件等待。证据：2026-07-21 `20260721-115812-feature-F-003` 失败，改为等待 `原生反向调用已通过` 后 `20260721-120007-feature-F-003` 2/2 通过。
- 症状：为改善鱼体边缘把 ArkWeb 渲染 DPR 从 1.7 提到 1.8–2.0 后，Mate 60 Pro 的连续阶段从冷态 40–46 fps 降到约 20–25 fps；连续多轮复测后连 1.7 也出现热态降频。原因：当前 22 个体、PBR 与动态栖息地已接近 Maleoon 910 的像素填充/热预算拐点，截图分辨率不能代表 WebGL drawing buffer，背靠背压力跑的单点 fps 也不能代表冷态。规则：运行报告必须记录 CSS 视口、设备/渲染 DPR 和 drawing buffer；G1 保持经证实的 1.7 上限，任何升档、动态分辨率或长期预算必须在 F-004 用独立冷态/热态真机时序验证。证据：2026-07-21 `20260721-120850`、`20260721-121055`、`20260721-121303`、`20260721-121524`、`20260721-121724`、`20260721-121929` 与最终状态回归 `20260721-122318` 的 Mate 60 Pro A/B。
- 症状：ArkXTest 2/2 通过后，重启的第一实例在后台期间触发固定 1.8 秒运动断言，日志误报 0/10 种移动；稍后的前台实例实际为 10/10。原因：冷启动 PMREM/GLB 初始化和前后台调度不会服从固定墙钟延时，时间到了不等于渲染帧已经推进。规则：动画运行门禁必须按真实累计位移与可见帧状态进行有界重试，只在条件满足时发布 `motion-settled`，超时后才失败；不得用一次固定 `setTimeout` 代表动画就绪。证据：2026-07-21 `20260721-124950-feature-F-003` 失败，改为真实进度重试后 `20260721-125601-feature-F-003` 与最终 `20260721-131813-feature-F-003` 通过。
- 症状：F-003 的背景运动配置曾误放到 F-002，随后单用首尾一对周期动画帧又因相位接近得到 9.68% 的偶发失败。原因：功能归属未由 schema 约束，单端点比较也不能稳定代表周期视觉变化。规则：功能专属探针必须由 manifest checker 同时校验“本功能必有、其他功能禁有”；周期动画要采多个宽间隔时刻并要求其中若干组通过，不用单一首尾帧下结论。证据：2026-07-21 `20260721-135152-feature-F-003`、`20260721-135841-feature-F-003` 失败，`20260721-140855-feature-F-003` 的多时刻回放通过。
- 症状：包含静态标题的所谓“开放水域”ROI 会稀释真实变化，而标题上方纯水域回放又暴露旧背景最高仅 3.88% 变化。原因：测量区域没有隔离被声称的视觉层，且旧 shader 的折射与辐照幅度确实偏弱。规则：视觉运动门禁必须把静态 UI 和主要生物排除在 ROI 外；发现纯目标区域不足时修实现而不是降低阈值。证据：2026-07-21 `20260721-141721-feature-F-003` 失败，增强双尺度折射与移动辐照后 `20260721-142405-feature-F-003` 在纯水域 4/5 组通过。
- 症状：从 HarmonyOS 媒体库导出的真机 MP4 可以正常播放，但紧接着用 `mdls` 读取时长和分辨率全部得到 null；即使已执行普通 `mdimport` 和 6 次重试仍可能误报失败。原因：新导出文件尚未提交到 Spotlight 索引，索引延迟不能代表录屏损坏。规则：macOS 侧先执行 `mdimport` 并有界重试 `mdls`；仍无数值时必须用 `mdimport -t -d2` 对该文件同步 test-import，再解析时长和分辨率，只有两条路径都失败才拒绝证据。证据：`artifacts/device-reviews/20260721-172043-f003/` 的 9.36 MB 有效 MP4 被旧逻辑误判，修复后真实复录 `20260721-172651-f003` 通过并归档 13.695 秒、890×1920 元数据。
- 症状：鱼体细分在浏览器构建中通过，但 Mate 60 Pro 加载 GLB 时抛出 `TypeError: Cannot add property flatOnly, object is not extensible`。原因：`three-subdivide` 会向参数对象补默认字段，而调用方把冻结的事实配置直接传给了它。规则：调用可能补默认值或规范化参数的第三方函数时，保留冻结配置作为内部事实源，但必须传展开后的可变副本；以完整真机功能回归验证契约，而不是只凭构建通过。证据：`artifacts/test-runs/20260721-152936-feature-F-003` 失败，改传副本后 `artifacts/test-runs/20260721-153851-feature-F-003` 全量通过。
- 症状：更换为另一台可被 HDC 正常识别的 Mate 60 Pro 后，signed HAP 仍以 `9568423 device is unauthorized` 拒绝安装。原因：USB 调试/HDC 授权与签名 Profile 的设备授权是两条独立链路；旧自动签名 Profile 没有包含新机 UDID。规则：每次更换实体目标先用 `bm get --udid` 与 DevEco/AGC 重新注册调试设备并刷新 Profile，再运行完整功能测试；不得把 HDC connected 当作 HAP 可部署，也不得用旧设备通过结果代表新机。证据：`artifacts/test-runs/20260721-162534-feature-F-003`、`artifacts/test-runs/20260721-163006-feature-F-003` 均在设备部署阶段失败。
- 症状：F-030 真机 UI 用例曾把“分层生态观赏保障已触发”的旧 Web 无障碍文本当作当前状态，随后在真实 12 帧/1.1 秒呈现门槛前断言失败；重启后再导出日志又丢失了早期 dwell/presentation 证据。原因：ArkWeb 可短暂保留历史语义节点，高频日志也会挤出单一缓冲快照中的早期事件。规则：对 ArkWeb 异步状态只轮询原生 ArkUI 的稳定 ID 与精确文本；涉及真实手势和后续重启的功能，必须在 UI 测试刚完成时冻结第一份 Hilog，再在重启后采第二份并合并验证，不能用历史 `ON.text` 或最终单快照替代。证据：`artifacts/test-runs/20260722-192043-feature-F-030` 中 5/5 UI、39 帧呈现和 visit=10/11 重访通过。
- 症状：Mate 60 Pro 的真实 `pinchOut` 先以 TouchEvent 到达 ArkWeb，随后兼容 PointerEvent 一度把其尾部误判为单指拖动；纵向首潜/缩放也曾被错误上报为 F-030 的横向 dwell。原因：多点输入不是单一事件流，且“姿态变了”不等于“发生横向观察”。规则：多点手势必须在实际 pose 写入处仲裁 TouchEvent/PointerEvent，并为尾部保留短暂 handoff；F-030 只接收横向主导的局部观察，F-040 pinch 通过聚焦 attention 路径而不伪造 dwell。证据：`artifacts/test-runs/20260722-195122-feature-F-040` 暴露 `zoomGestures=0`，中间真机复现暴露 `reason=user-drag`，最终 `artifacts/test-runs/20260722-201423-feature-F-040` 以 `zoomGestures=9`、`reason=elapsed` 和 6/6 UI 通过。
- 症状：连续 ArkXTest 中，前序离线用例的真实点选自然完成后，F-041 观察卡在共享 ArkWeb 会话中正确持留，下一条 F-030 横向拖动被卡片接管而误判为生态回归。原因：异步自然完成不是用例结束的同步边界，测试在同一 Ability/网页状态内继续运行。规则：任何会启动异步信息层的真机用例，在下一段手势验收前必须等待稳定终态、用真实手势收起并以原生稳定 ID 精确断言；不要等待短暂“扫描中”状态或放宽后续功能断言。证据：`artifacts/test-runs/20260722-205947-feature-F-041`、`20260722-210925-feature-F-030` 复现，`artifacts/test-runs/20260722-211805-feature-F-041` 以 7/7 UI 通过。
- 症状：F-042 首轮真机回归已打开科学资料层，但静态坐标没有命中动态布局内的出处链接。原因：ArkWeb 卡片/展开层的实际触点随设备安全区和内容高度变化，固定屏幕比例不能证明点击了目标。规则：动态 ArkWeb 控件若在无障碍树可见，优先用 `waitForComponent(ON.text(...))` 获取后执行真实 `Component.click()`；只有无稳定语义节点时才用坐标，并以原生状态锚点和运行日志证明命中。证据：`artifacts/test-runs/20260722-215553-feature-F-042` 7/8 失败，改用链接/返回按钮的无障碍节点后 `20260722-220051-feature-F-042` 8/8 通过。
- 症状：Mate 60 Pro 已连接且应用可安装，F-031 的 ArkXTest 仍在启动阶段报 `EntryAbility 在 15000 ms 内未成为当前顶层 Ability`，全局 UI 树为空。原因：系统“USB 连接方式”确认弹窗覆盖前台；并非应用冷启动或 ArkWeb 渲染失败。规则：实体设备重新连接后，先用全局 `uitest dumpLayout`／截图排除系统级弹窗或锁屏；若弹窗已明确显示且默认选项不变，可确认关闭后再重跑同一测试，不得把该尝试记为产品回归。证据：`artifacts/test-runs/20260723-141654-feature-F-031/` 的截图和空 UI 树，以及关闭“仅充电”确认框后通过的 `artifacts/test-runs/20260723-142446-feature-F-031/`。
<!-- harness:active-lessons-end -->

## 已退休经验

仅当某条经验对应的风险已经被经过验证的防护措施消除时，才将它移到这里。保留原条目，并说明是什么机制替代了它。
