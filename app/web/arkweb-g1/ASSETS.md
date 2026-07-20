# F-003 G1 载荷资产登记

| 随包路径 | 用途 | 来源与固定版本 | 许可 | 获取时间 | 审核状态 |
| --- | --- | --- | --- | --- | --- |
| `assets/visuals/nps-seafan-1800.webp` | 可通过 `?plate=seafan` 切换的真实浅海摄影 A/B 基准；原图 `4912×7360`，离线生成 `1800×2700` WebP（q=88），SHA-256 `6c10ff770f52715aabd76aec052067f11dc7ae263ce1036fb5f391fca07c6da5` | NPS `Seafan`，Asset ID `13e37af7-e65d-a8d2-ef38-5c8f70f2094d`，Susanna Pershern；原图 SHA-256 `20e08df91d8054749dc946268277cc1b0e0b7b28099a1661f28d2589499f9052` | Public domain；NPS 记录 `GrantingRights: Full` | 2026-07-20 | 已审核-可随包；保留来源和作者信息，不再作为默认导演镜头 |
| `assets/visuals/shallows-direction-plate.png` | 默认 2.5D 导演式浅海构图底板；由原图裁切 `x=1100,y=10,w=218,h=493`，排除探索稿内嵌标题；离线 Lanczos 重采样为 `1260×2849`，经私有 HTTPS 同源拦截加载 | 仓内 `docs/design/bioluminescent-editorial-ui-review/01-journey-and-four-zones.png`，DeepSea 项目自产视觉探索稿 | 项目自产；当前仅用于 G1 内部视觉评审 | 2026-07-20 | 已审核-G1 内部可用；默认导演镜头，发布前由 F-006 复核源像素与最终资产 |
| `assets/models/barramundi-fish.glb` | 远景实例鱼群 | Khronos glTF Sample Assets `BarramundiFish`；Microsoft (2017) | CC0 1.0 | 2026-07-17 | 已审核-可用 |
| `assets/models/oceanviz-grouper.glb`、`oceanviz-grouper-{base-color,normal,roughness}.png` | 近景实时主角鱼；660 triangles、摄影式 PBR 纹理 | OceanViz `Grouper`，固定 commit `80bcff2be7d9b617139631cc228fa5901bdc0883`；源仓库同时提供 `Grouper.blend` | EUPL 1.2；完整许可随包位于 `assets/licenses/OceanViz-EUPL-1.2.txt` | 2026-07-20 | 已审核-G1 可用；未改动上游模型与纹理，发布时必须保留许可和免费源文件入口 |
| `assets/models/smithsonian-corallium.glb` | 摄影测量 PBR hero coral；100k/2K 标准 GLB | Smithsonian 3D `Corallium sp.`，USNM 56807，模型 `7fd1cb15-599b-44e5-8a14-579dfb749434`；SHA-256 `aa97bd6d3821299203a7ee0ea2a944cdf5b1dba30a473729d06fa01d5da62407` | CC0 1.0 / Smithsonian Open Access | 2026-07-20 | 已审核-可用；真机 G1/G2 分别验证视觉与性能 |
| `assets/ktx2/gate-texture.ktx2` | 保留 F-002 的 KTX2/Basis 真机回归门禁 | three.js `r185`, `examples/textures/ktx2/2d_etc1s.ktx2` | MIT | 2026-07-20 | 已审核-可用 |
| `assets/ktx2/basis_transcoder.*` | KTX2 运行时转码 | three.js npm `0.185.0` | MIT | 2026-07-20 | 已审核-可用 |
| Three.js 运行时代码 | WebGL2、GLB、KTX2、PBR 与实时动画 | three.js npm `0.185.0`, tag `r185` | MIT | 2026-07-20 | 已审核-可用 |

## 边界

摄影底板和设计参考底板都不是“实时三维珊瑚花园”。当前默认设计底板锁定色彩、密度、前中后景与竖屏导演式镜头，NPS 摄影底板保留为真实纹理 A/B 基准；实时层只验证形变鱼、群游、前景 PBR 珊瑚、水下粒子、光学叠层和点选。默认切换由 Mate 60 Pro 视觉 A/B 得出：NPS 真实但偏纪录片式，不能满足设计 01 的橙色海扇主视觉；设计底板更接近目标，但有限源像素仍须在发布资产门禁处理。G1 通过不代表任意自由镜头下也有相同密度或细节。
