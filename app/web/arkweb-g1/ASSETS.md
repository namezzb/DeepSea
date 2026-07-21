# F-003 G1 载荷资产登记

| 随包路径 | 用途 | 来源与固定版本 | 许可 | 获取时间 | 审核状态 |
| --- | --- | --- | --- | --- | --- |
| `assets/visuals/shallows-photoreal-v1.webp` | 默认高分辨率写实浅海导演底板；原始生成图 `864×1821`，离线转换为 WebP（q=90），SHA-256 `9f59704d4829fa42a7a50e38ac8be1d5cc1e97e927868402234a95225aa3f163` | 以内嵌设计稿右上“光之浅海”分镜为构图与色彩参考，由项目通过 OpenAI 内置 imagegen 生成；Generation ID `exec-ef72e891-8ae6-423f-b084-6653682878c3`，原图 SHA-256 `1622e6dab07d117a2620e473e2885d680ce335a6132cb672580e4ad6db310552` | 项目自产生成；当前仅用于 G1 内部演示和视觉评审 | 2026-07-20 | 已审核-G1 演示可用；用户视觉签字待完成，发布前由 F-006 复核 |
| `assets/visuals/nps-seafan-1800.webp` | 可通过 `?plate=seafan` 切换的真实浅海摄影 A/B 基准；原图 `4912×7360`，离线生成 `1800×2700` WebP（q=88），SHA-256 `6c10ff770f52715aabd76aec052067f11dc7ae263ce1036fb5f391fca07c6da5` | NPS `Seafan`，Asset ID `13e37af7-e65d-a8d2-ef38-5c8f70f2094d`，Susanna Pershern；原图 SHA-256 `20e08df91d8054749dc946268277cc1b0e0b7b28099a1661f28d2589499f9052` | Public domain；NPS 记录 `GrantingRights: Full` | 2026-07-20 | 已审核-可随包；保留来源和作者信息，不再作为默认导演镜头 |
| `assets/visuals/shallows-direction-plate.png` | 可通过 `?plate=design` 切换的原设计裁切 A/B 回退；由原图裁切 `x=1100,y=10,w=218,h=493`，排除探索稿内嵌标题；离线 Lanczos 重采样为 `1260×2849` | 仓内 `docs/design/bioluminescent-editorial-ui-review/01-journey-and-four-zones.png`，DeepSea 项目自产视觉探索稿 | 项目自产；当前仅用于 G1 内部视觉评审 | 2026-07-20 | 已审核-G1 内部可用；有限源像素不再作为默认底板，发布前由 F-006 复核 |
| `assets/models/barramundi-fish.glb` | 近景实时主角尖吻鲈；3864 triangles，保留 GLB 内嵌 baseColor、normal、metallicRoughness 与 occlusion WebP；项目 subcarangiform 尾鳍/胸鳍形变 | Khronos glTF Sample Assets `BarramundiFish`；Microsoft (2017)；SHA-256 `ad64dd4b9a62c8b3141678ca285dfee62141b14512dec99a3102b38646dbd6fb` | CC0 1.0 | 2026-07-17 | 已审核-G1 可用；真机运动已机器验证，用户连续画面签字待完成 |
| `assets/models/oceanviz-grouper.glb`、`oceanviz-grouper-{base-color,normal,roughness}.png` | 历史 F-003 主角石斑鱼；当前场景不再加载 | OceanViz `Grouper`，固定 commit `80bcff2be7d9b617139631cc228fa5901bdc0883`；源仓库同时提供 `Grouper.blend` | EUPL 1.2；完整许可随包位于 `assets/licenses/OceanViz-EUPL-1.2.txt` | 2026-07-20 | 已审核-历史回归资产；若重新启用必须保留许可和免费源文件入口 |
| `assets/models/shallow-species/*` | 新增 9 种浅海生物；模型保持上游 GLB 字节不变，所需纹理离线转 WebP | OceanViz `SourceAssets/Models/DYNAMIC`，固定 commit `80bcff2be7d9b617139631cc228fa5901bdc0883`；精确源目录见下表 | EUPL 1.2；完整许可随包 | 2026-07-21 | 已审核-G1 可用；真机运动已机器验证，用户连续画面签字待完成 |
| `assets/models/shallow-habitat/gorgonian-*` | 13 个实时海扇实例的 3 种基础网格与 1K PBR 纹理；项目 shader 驱动水流摆动 | OceanViz `SourceAssets/Models/STATIC/Gorgonian coral`，固定 commit `80bcff2be7d9b617139631cc228fa5901bdc0883`；GLB 保持不变，2K 纹理转 1K WebP | EUPL 1.2；完整许可随包 | 2026-07-21 | 已审核-G1 可用；用户连续画面签字待完成 |
| `assets/models/smithsonian-corallium.glb` | 摄影测量 PBR hero coral；100k/2K 标准 GLB | Smithsonian 3D `Corallium sp.`，USNM 56807，模型 `7fd1cb15-599b-44e5-8a14-579dfb749434`；SHA-256 `aa97bd6d3821299203a7ee0ea2a944cdf5b1dba30a473729d06fa01d5da62407` | CC0 1.0 / Smithsonian Open Access | 2026-07-20 | 已审核-可用；真机 G1/G2 分别验证视觉与性能 |
| `assets/ktx2/gate-texture.ktx2` | 保留 F-002 的 KTX2/Basis 真机回归门禁 | three.js `r185`, `examples/textures/ktx2/2d_etc1s.ktx2` | MIT | 2026-07-20 | 已审核-可用 |
| `assets/ktx2/basis_transcoder.*` | KTX2 运行时转码 | three.js npm `0.185.0` | MIT | 2026-07-20 | 已审核-可用 |
| Three.js 运行时代码 | WebGL2、GLB、KTX2、PBR 与实时动画 | three.js npm `0.185.0`, tag `r185` | MIT | 2026-07-20 | 已审核-可用 |
| `three-subdivide` 运行时代码 | 对 7 种低于 1000 triangles 的非主角鱼执行一次 Loop 曲面细分；每个物种只生成一份共享几何，保留上游 GLB 与 UV | npm `three-subdivide@1.1.5`；源码 `stevinz/three-subdivide`，包完整性由 `package-lock.json` 固定 | MIT；许可随包位于 `assets/licenses/three-subdivide-MIT.txt` | 2026-07-21 | 已审核-Mate 60 Pro G1 通过；不等同于新增解剖细节 |

## 10 种浅海生物

| 物种 | 上游源目录 | 运行时模型 | 几何/骨骼 | 运动实现 |
| --- | --- | --- | --- | --- |
| 尖吻鲈 `Lates calcarifer` | Khronos `BarramundiFish` | `barramundi-fish.glb` | 3864 triangles、内嵌 PBR WebP | body-caudal 后向传播体波、尾部主推进、胸鳍辅助、burst–coast 与转向侧倾 |
| 欧洲金头鲷 `Dentex dentex` | `DYNAMIC/Common Dentex` | `shallow-species/common-dentex.glb` | 602 triangles | body-caudal 后向传播体波、尾部主推进与 burst–coast |
| 雀鲷 `Pomacentridae` | `DYNAMIC/Damselfish` | `shallow-species/damselfish.glb` | 346 triangles | labriform 胸鳍主推进、尾部辅助与 burst–coast |
| 欧洲鳀鱼 `Engraulis encrasicolus` | `DYNAMIC/European Anchovy` | `shallow-species/european-anchovy.glb` | 582 triangles | body-caudal 后向传播体波、burst–coast 与群游路径 |
| 欧洲沙丁鱼 `Sardina pilchardus` | `DYNAMIC/European Pilchard` | `shallow-species/european-pilchard.glb` | 539 triangles | body-caudal 后向传播体波、burst–coast 与群游路径 |
| 地中海鹦嘴鱼 `Sparisoma cretense` | `DYNAMIC/Mediterranean Parrotfish/v2` | `shallow-species/mediterranean-parrotfish.glb` | 346 triangles | labriform 胸鳍主推进、尾部辅助与 burst–coast |
| 红鲻鱼 `Mullus barbatus` | `DYNAMIC/Red Mullet` | `shallow-species/red-mullet.glb` | 787 triangles | body-caudal 后向传播体波、尾部主推进与 burst–coast |
| 欧洲海鲈 `Dicentrarchus labrax` | `DYNAMIC/Sea Bass` | `shallow-species/sea-bass.glb` | 450 triangles | body-caudal 后向传播体波、尾部主推进与 burst–coast |
| 欧洲乌贼 `Sepia officinalis` | `DYNAMIC/Common Cuttlefish` | `shallow-species/common-cuttlefish.glb` | 1260 triangles、9 joints、2 clips | 上游 SkinnedMesh 鳍波动画 |
| 赤蠵龟 `Caretta caretta` | `DYNAMIC/Loggerhead Sea Turtle` | `shallow-species/loggerhead-sea-turtle.glb` | 3154 triangles、10 joints、4 clips | 上游 SkinnedMesh 鳍肢飞行动画 |

尖吻鲈和 9 个 OceanViz GLB 的 SHA-256、每张运行时纹理的 SHA-256、转换方式和精确源入口记录在 `public/assets/manifest.json`。OceanViz GLB 均与固定上游 commit 字节一致；7 种非主角鱼只在运行时对归一化后的共享几何做一次 Loop 细分，原始 GLB 与 UV 不改写。大尺寸骨骼物种只随包 1024px base-color，未加载的 normal/roughness 派生物已移除，避免无效增加 HAP 体积。

当前目标 Mate 60 Pro（ALN-AL00）真机报告 `artifacts/test-runs/20260721-164020-feature-F-003` 记录 7 种鱼的源网格合计 3652 triangles、细分后每物种共享网格合计 22560 triangles、全实例绘制 78592 triangles、最小单物种 1752 triangles，准备耗时 1211.4 ms；运行时对象比较确认每物种实例确实共享几何，细分前后 UV 属性均存在。8 种鱼均使用后向传播体波，其中 6 种以 body-caudal 推进、2 种以胸鳍推进；真机采样发生 42 次 burst–coast 状态切换，最大实测侧倾 16.04°，尾部推进力度范围 0.227–1.008、胸鳍推进力度范围 0.261–1.079，motion-settled 为 42 fps。细分改善轮廓连续性，但不会产生源模型没有的鳞片、鳍条或物种解剖结构。

## 三维边界

摄影、生成式导演图和设计参考图只作为场景最远处的背景层，绝不代表完整三维珊瑚花园。当前 F-003 的实时三维基座包含：位移海床、独立焦散面、半透明水面、13 个海扇、42 株程序化海草、摄影测量 hero coral、10 种/27 个生物、项目自产水下 PMREM 辐照环境、动态光照和四层视差；背景图本身也映射到带 UV 流动与焦散的三维 shader 平面。默认画面仍须经过 Mate 60 Pro 连续画面与用户视觉签字；G1 通过不代表任意自由镜头下也有同等密度或细节。

## 自产写实底板生成记录

- 生成方式：OpenAI 内置 imagegen；原始生成图保存在本机 Codex 生成目录，项目只随包 WebP 衍生物。
- 最终提示词：`Use case: photorealistic-natural. Asset type: production-ready vertical mobile underwater background plate for the DeepSea HarmonyOS app. Input images: Image 1 is a composition and color reference; use only the top-right mobile screen labeled 光之浅海 as the reference, not the surrounding contact sheet. Primary request: generate a standalone, high-resolution, photorealistic shallow coral-reef scene that closely preserves the top-right reference screen's composition and cinematic aesthetic. Scene/backdrop: deep cobalt and navy tropical seawater with a visible rippled surface at the top, subtle natural sun shafts, suspended micro-particles, and convincing underwater depth. Subject: a dense layered coral garden concentrated on the right 60 percent, dominated by anatomically believable orange and rust-red gorgonian sea fans, with supporting turquoise, muted cyan, cream, and deep-blue corals; preserve open dark-blue water on the left 35–40 percent for app title and a real-time hero fish. Style/medium: premium documentary underwater photography with cinematic color grading, not illustration and not a game render. Composition/framing: very tall portrait mobile background, eye-level underwater view, strong foreground/midground/background separation, coral silhouettes rising from lower-right toward upper-right, open water at upper-left, closely matching the referenced top-right panel. Lighting/mood: natural filtered sunlight from above, deep blue ambient absorption, warm coral highlights from the right, quiet immersive wonder. Materials/textures: real porous coral surfaces, fine gorgonian branch detail, natural marine growth, subtle backscatter, physically plausible haze and falloff. Constraints: no text, no Chinese characters, no UI, no depth rail, no markers, no border, no large foreground fish, no marine mammals, no diver, no submersible, no architecture, no watermark; the app will add all fish and interface in real time. Avoid: repeated synthetic branch patterns, waxy coral, plastic CGI surfaces, fantasy neon, oversharpening, collage seams, double exposure, blurry low-resolution texture, impossible coral intersections, empty documentary seabed.`
