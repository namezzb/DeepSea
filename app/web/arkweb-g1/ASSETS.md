# F-003 G1 载荷资产登记

| 随包路径 | 用途 | 来源与固定版本 | 许可 | 获取时间 | 审核状态 |
| --- | --- | --- | --- | --- | --- |
| `assets/visuals/shallows-direction-plate.png` | 2.5D 导演式浅海构图底板；由原图裁切 `x=1100,y=10,w=218,h=493`，排除探索稿内嵌标题；经私有 HTTPS 同源拦截加载 | 仓内 `docs/design/bioluminescent-editorial-ui-review/01-journey-and-four-zones.png`，DeepSea 项目自产视觉探索稿 | 项目自产；仅用于 G1 内部视觉评审 | 2026-07-20 | 已审核-G1 内部可用，发布前由 F-006 复核 |
| `assets/models/barramundi-fish.glb` | 实时主角鱼与实例鱼群 | Khronos glTF Sample Assets `BarramundiFish`；Microsoft (2017) | CC0 1.0 | 2026-07-17 | 已审核-可用 |
| `assets/models/orange-coral.glb` | 实时 PBR 暖色前景珊瑚 | Device Lab via poly.pizza `3HEc6LvqCJd` | CC-BY | 2026-07-17 | 已审核-可用；署名必须保留 |
| `assets/models/coral-google.glb` | 实时 PBR 冷色前景珊瑚 | Poly by Google via poly.pizza `4KUXdtDdgHR` | CC-BY | 2026-07-17 | 已审核-可用；署名必须保留 |
| `assets/ktx2/gate-texture.ktx2` | 保留 F-002 的 KTX2/Basis 真机回归门禁 | three.js `r185`, `examples/textures/ktx2/2d_etc1s.ktx2` | MIT | 2026-07-20 | 已审核-可用 |
| `assets/ktx2/basis_transcoder.*` | KTX2 运行时转码 | three.js npm `0.185.0` | MIT | 2026-07-20 | 已审核-可用 |
| Three.js 运行时代码 | WebGL2、GLB、KTX2、PBR 与实时动画 | three.js npm `0.185.0`, tag `r185` | MIT | 2026-07-20 | 已审核-可用 |

## 边界

构图底板不是“实时三维珊瑚花园”。它用于把设计稿色彩、密度、前中后景与竖屏导演式镜头锁定为可评审基准；实时层只验证形变鱼、群游、前景 PBR 珊瑚、水下粒子、光学叠层和点选。G1 通过不代表任意自由镜头下也有相同密度或细节。
