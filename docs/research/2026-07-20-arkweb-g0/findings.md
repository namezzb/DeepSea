# ArkWeb 离线 Three.js 真机门禁

## 结论

F-002/G0 已在 HUAWEI Mate 60 Pro 上通过。ArkWeb/Three.js 具备继续实现第一版竖屏海洋体验所需的基础承载能力：WebGL2、随包 GLB、KTX2/Basis WASM、ArkTS 双向调用、可点选对象、前后台恢复均成立。

这不是设计稿还原率结论。当前门禁载荷只使用 24 条实例鱼、简单海床与诊断 UI；它证明“管线可用”，不证明真实珊瑚、水体光学、主角鱼动画、镜头构图和持续热稳定已经达标。下一门禁仍是 F-003 的 10–15 秒竖屏黄金切片。

## 真机失败与修复

首轮使用 `$rawfile('g0/index.html')`。HTML 骨架能显示，但 Vite 的 `type=module` 脚本与 CSS 都从 `resource://rawfile` 发起，Chromium 以 `origin null` 在请求分发前按 scheme CORS 拒绝，所以单纯给 `onInterceptRequest` 增加这些 URL 的响应无效。

最终实现把入口写成应用私有同源 URL `https://deepsea.local/g0/index.html`，并在 ArkTS 的 `onInterceptRequest` 中对入口、JS、CSS、GLB、KTX2、Basis JS/WASM 逐项返回 `$rawfile`。运行时没有真实 HTTPS 回源，页面及所有子资源处于同一可信 origin，ES module、fetch 与 WASM 加载均成功。

## 异步桥接语义

ArkWeb 的 `asyncMethodList` 适合非阻塞地触发 ArkTS，但页面端不能依赖它直接返回业务对象。G0 使用显式请求—回执协议：页面发送带 `requestId` 的异步调用，ArkTS 处理后用 `runJavaScript` 调用 `nativeAck(response)`，页面以 `requestId` 匹配 Promise。三次启动握手返回连续 native sequence，点选事件也能得到结构化回执。

## 真机证据

- 设备：HUAWEI Mate 60 Pro（ALN-AL80），HarmonyOS 6.1.0.115，GPU 报告 Maleoon 910。
- 图形：WebGL 2.0 / OpenGL ES 3.0 Chromium。
- 资源：Barramundi GLB 解码为 24 条实例鱼；40×40 KTX2 通过 Basis WASM 转码。
- 桥接：三次有序往返通过，页面加载后 ArkTS 反向调用通过；两次点选分别收到原生回执 #4、#5。
- 生命周期：退到桌面再恢复时应用 PID 保持 9089；恢复后鱼群仍在运动、点选与原生调用仍成功。
- 自动化：`20260720-125928-feature-F-002` 中 Hypium/ArkXTest 2/2 通过，运行证据运动探针 `185 -> 372`，截图与禁止日志门禁均通过。

## 开源实现检索边界

两轮 Android/HarmonyOS 社区候选检索没有发现可直接复用、同时满足“移动端、开源代码、真实海洋生物、接近当前设计审美”的成品应用。找到的 Android/Unity `mARine` 和 Unity `OceanViz` 分别更适合参考应用结构或群游/ECS/GPU 形变；前者视觉低于目标，后者没有 Android/HarmonyOS 真机证据。当前不应等待一个不存在的完整开源成品，而应复用官方管线与通用图形实践，采购或自制许可清晰的 hero assets。

## 决策边界

- 继续：ArkWeb + Three.js 进入 F-003。
- 仍未验证：电影级美学、代表性 PBR/动画资产、10–15 分钟 p95/p99 帧时间、内存、温升与降频。
- 不触发 ArkGraphics 3D 回退：G0 没有出现无法修复的 WebGL2、离线资源、桥接或生命周期失败。
