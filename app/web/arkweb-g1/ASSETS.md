# F-003 G1 载荷资产登记

## F-034 深渊静域复用的骨骼 PBR 剪影与程序化地形

F-034 复用已登记的 `assets/models/shallow-species/caribbean-reef-shark.glb`，在运行时通过 `SkeletonUtils.clone` 保留 GLB 的骨骼、内嵌 PBR 材质与动画；产品中明确称它为“深渊鲨形剪影”，不把加勒比礁鲨资产伪称为深渊物种或现场观察。`src/rendering/abyssal-stillness-system.js` 的两只远处生命、`src/rendering/abyssal-stillness-habitat.js` 的宽阔海底、六段压力脊和极慢海雪都是 Three.js 实时三维几何／shader，不新增二进制贴图或在线资源。深渊地形的科学参考、策展边界和内部审核状态见 `content/registry/shallows-content-registry.json` 的 `source.noaa.abyssal-plain`；运行时不会访问该来源。

## F-033 午夜流域复用的骨骼 PBR 主角

F-033 复用下表已登记的 `assets/models/shallow-species/common-cuttlefish.glb` 与其离线 WebP 纹理，运行时通过 `SkeletonUtils.clone` 保留每个实例的骨骼、PBR 材质和 GLB 动画。它在产品中只被标为“深水头足类剪影”，不是对某一真实物种的外形或深度认定；对应的事实参考、策展边界和内部审核状态见 `content/registry/shallows-content-registry.json` 的 `species.vampyroteuthis-infernalis` 与 MBARI 来源。F-033 的近黑水体、发光漂流层与远景光环均由 Three.js 几何和 shader 实时构成，没有新增二进制贴图或在线资源。

## F-032 暮光漂流程序化三维素材

F-032 不新增第三方模型、纹理或在线依赖。`src/rendering/twilight-drift-system.js` 以 Three.js 几何和 `MeshPhysicalMaterial` 在运行时构成玻璃乌贼、海樽生命链与透明端足类漂流；`src/rendering/twilight-drift-habitat.js` 构成反向水体穹顶、6 片余光雾幕、260 个海雪粒子和 6 组远景轮廓。它们均为项目自产运行时代码，不作为 `public/assets` 的随包二进制资产重复登记；物种、事实、出处与内部审核状态登记在 `content/registry/shallows-content-registry.json`，仅供本轮内部竞赛原型使用。

| 随包路径 | 用途 | 来源与固定版本 | 许可 | 获取时间 | 审核状态 |
| --- | --- | --- | --- | --- | --- |
| `assets/visuals/shallows-photoreal-v1.webp` | 默认高分辨率写实浅海导演底板；原始生成图 `864×1821`，离线转换为 WebP（q=90），SHA-256 `9f59704d4829fa42a7a50e38ac8be1d5cc1e97e927868402234a95225aa3f163` | 以内嵌设计稿右上“光之浅海”分镜为构图与色彩参考，由项目通过 OpenAI 内置 imagegen 生成；Generation ID `exec-ef72e891-8ae6-423f-b084-6653682878c3`，原图 SHA-256 `1622e6dab07d117a2620e473e2885d680ce335a6132cb672580e4ad6db310552` | 项目自产生成；当前仅用于 G1 内部演示和视觉评审 | 2026-07-20 | 已审核-G1 演示可用；用户视觉签字待完成，发布前由 F-006 复核 |
| `assets/visuals/nps-seafan-1800.webp` | 可通过 `?plate=seafan` 切换的真实浅海摄影 A/B 基准；原图 `4912×7360`，离线生成 `1800×2700` WebP（q=88），SHA-256 `6c10ff770f52715aabd76aec052067f11dc7ae263ce1036fb5f391fca07c6da5` | NPS `Seafan`，Asset ID `13e37af7-e65d-a8d2-ef38-5c8f70f2094d`，Susanna Pershern；原图 SHA-256 `20e08df91d8054749dc946268277cc1b0e0b7b28099a1661f28d2589499f9052` | Public domain；NPS 记录 `GrantingRights: Full` | 2026-07-20 | 已审核-可随包；保留来源和作者信息，不再作为默认导演镜头 |
| `assets/visuals/shallows-direction-plate.png` | 可通过 `?plate=design` 切换的原设计裁切 A/B 回退；由原图裁切 `x=1100,y=10,w=218,h=493`，排除探索稿内嵌标题；离线 Lanczos 重采样为 `1260×2849` | 仓内 `docs/design/bioluminescent-editorial-ui-review/01-journey-and-four-zones.png`，DeepSea 项目自产视觉探索稿 | 项目自产；当前仅用于 G1 内部视觉评审 | 2026-07-20 | 已审核-G1 内部可用；有限源像素不再作为默认底板，发布前由 F-006 复核 |
| `assets/models/barramundi-fish.glb` | 实时配角尖吻鲈；3864 triangles，保留 GLB 内嵌 baseColor、normal、metallicRoughness 与 occlusion WebP；项目 subcarangiform 尾鳍/胸鳍形变 | Khronos glTF Sample Assets `BarramundiFish`；Microsoft (2017)；SHA-256 `ad64dd4b9a62c8b3141678ca285dfee62141b14512dec99a3102b38646dbd6fb` | CC0 1.0 | 2026-07-17 | 已审核-G1 可用；真机运动已机器验证，用户连续画面签字待完成 |
| `assets/models/shallow-species/caribbean-reef-shark.glb` | 内部竞赛 G1 的骨骼主角加勒比礁鲨；21200 triangles、2 个 SkinnedMesh、33 joints、33 条动画轨、2.5 秒循环、2 个内嵌 PBR 贴图部件；SHA-256 `b4036425cd641389c5276727506a2195856bfda643fbd872f6e0cc7aecbd27fa` | DigitalLife3D `Model 54A - Caribbean Reef Shark`，UID `210302e0e0e74c36834fb00aaa14c7c2`；Robert Gutierrez 依据 OceanX 与 Cape Eleuthera Institute 的水下影像及鲨鱼数据重建 | CC BY-NC 4.0；仅允许本轮内部非商业竞赛原型，禁止进入发布构建 | 2026-07-22 | 已审核-内部 G1 真机链路可用；用户视觉签字待完成，发布前必须替换或取得商业授权 |
| `assets/models/oceanviz-grouper.glb`、`oceanviz-grouper-{base-color,normal,roughness}.png` | 历史 F-003 主角石斑鱼；当前场景不再加载 | OceanViz `Grouper`，固定 commit `80bcff2be7d9b617139631cc228fa5901bdc0883`；源仓库同时提供 `Grouper.blend` | EUPL 1.2；完整许可随包位于 `assets/licenses/OceanViz-EUPL-1.2.txt` | 2026-07-20 | 已审核-历史回归资产；若重新启用必须保留许可和免费源文件入口 |
| `assets/models/shallow-species/*` | 当前加载 8 种 OceanViz 生物与 1 种 DigitalLife3D 骨骼鲨鱼；OceanViz 模型保持上游 GLB 字节不变，所需纹理离线转 WebP | OceanViz 固定 commit `80bcff2be7d9b617139631cc228fa5901bdc0883`；鲨鱼来源单独见上一行 | 混合许可，逐资产见登记与 manifest | 2026-07-22 | 当前 G1 真机链路已验证；DigitalLife3D 鲨鱼仅限内部非商业竞赛，发布前必须替换或授权 |
| `assets/models/shallow-habitat/gorgonian-*` | 13 个实时海扇实例的 3 种基础网格与 1K PBR 纹理；项目 shader 驱动水流摆动 | OceanViz `SourceAssets/Models/STATIC/Gorgonian coral`，固定 commit `80bcff2be7d9b617139631cc228fa5901bdc0883`；GLB 保持不变，2K 纹理转 1K WebP | EUPL 1.2；完整许可随包 | 2026-07-21 | 已审核-G1 可用；用户连续画面签字待完成 |
| `assets/models/smithsonian-corallium.glb` | 摄影测量 PBR hero coral；100k/2K 标准 GLB | Smithsonian 3D `Corallium sp.`，USNM 56807，模型 `7fd1cb15-599b-44e5-8a14-579dfb749434`；SHA-256 `aa97bd6d3821299203a7ee0ea2a944cdf5b1dba30a473729d06fa01d5da62407` | CC0 1.0 / Smithsonian Open Access | 2026-07-20 | 已审核-可用；真机 G1/G2 分别验证视觉与性能 |
| `assets/ktx2/gate-texture.ktx2` | 保留 F-002 的 KTX2/Basis 真机回归门禁 | three.js `r185`, `examples/textures/ktx2/2d_etc1s.ktx2` | MIT | 2026-07-20 | 已审核-可用 |
| `assets/ktx2/basis_transcoder.*` | KTX2 运行时转码 | three.js npm `0.185.0` | MIT | 2026-07-20 | 已审核-可用 |
| Three.js 运行时代码 | WebGL2、GLB、KTX2、PBR 与实时动画 | three.js npm `0.185.0`, tag `r185` | MIT | 2026-07-20 | 已审核-可用 |
| `three-subdivide` 运行时代码 | 对当前 6 种低于 1000 triangles 的非主角鱼执行一次 Loop 曲面细分；每个物种只生成一份共享几何，保留上游 GLB 与 UV | npm `three-subdivide@1.1.5`；源码 `stevinz/three-subdivide`，包完整性由 `package-lock.json` 固定 | MIT；许可随包位于 `assets/licenses/three-subdivide-MIT.txt` | 2026-07-21 | 已审核-Mate 60 Pro G1 通过；不等同于新增解剖细节 |

## 10 种浅海生物

| 物种 | 上游源目录 | 运行时模型 | 几何/骨骼 | 运动实现 |
| --- | --- | --- | --- | --- |
| 尖吻鲈 `Lates calcarifer` | Khronos `BarramundiFish` | `barramundi-fish.glb` | 3864 triangles、内嵌 PBR WebP | body-caudal 后向传播体波、尾部主推进、胸鳍辅助、burst–coast 与转向侧倾 |
| 欧洲金头鲷 `Dentex dentex` | `DYNAMIC/Common Dentex` | `shallow-species/common-dentex.glb` | 602 triangles | body-caudal 后向传播体波、尾部主推进与 burst–coast |
| 雀鲷 `Pomacentridae` | `DYNAMIC/Damselfish` | `shallow-species/damselfish.glb` | 346 triangles | labriform 胸鳍主推进、尾部辅助与 burst–coast |
| 欧洲鳀鱼 `Engraulis encrasicolus` | `DYNAMIC/European Anchovy` | `shallow-species/european-anchovy.glb` | 582 triangles | body-caudal 后向传播体波、burst–coast 与群游路径 |
| 欧洲沙丁鱼 `Sardina pilchardus` | `DYNAMIC/European Pilchard` | `shallow-species/european-pilchard.glb` | 539 triangles | body-caudal 后向传播体波、burst–coast 与群游路径 |
| 加勒比礁鲨 `Carcharhinus perezi` | DigitalLife3D `Model 54A` | `shallow-species/caribbean-reef-shark.glb` | 21200 triangles、2 SkinnedMesh、33 joints、33 tracks | 上游 2.5 秒骨骼 body-caudal 动画、项目平滑三维路线与完整轮廓构图 |
| 红鲻鱼 `Mullus barbatus` | `DYNAMIC/Red Mullet` | `shallow-species/red-mullet.glb` | 787 triangles | body-caudal 后向传播体波、尾部主推进与 burst–coast |
| 欧洲海鲈 `Dicentrarchus labrax` | `DYNAMIC/Sea Bass` | `shallow-species/sea-bass.glb` | 450 triangles | body-caudal 后向传播体波、尾部主推进与 burst–coast |
| 欧洲乌贼 `Sepia officinalis` | `DYNAMIC/Common Cuttlefish` | `shallow-species/common-cuttlefish.glb` | 1260 triangles、9 joints、2 clips | 上游 SkinnedMesh 鳍波动画 |
| 赤蠵龟 `Caretta caretta` | `DYNAMIC/Loggerhead Sea Turtle` | `shallow-species/loggerhead-sea-turtle.glb` | 3154 triangles、10 joints、4 clips | 上游 SkinnedMesh 鳍肢飞行动画 |

当前 10 个运行时 GLB 的 SHA-256、纹理、转换方式和精确源入口记录在 `public/assets/manifest.json`。OceanViz GLB 均与固定上游 commit 字节一致；6 种低面数非主角鱼只在运行时对归一化后的共享几何做一次 Loop 细分，原始 GLB 与 UV 不改写。加勒比礁鲨保持下载 GLB 字节不变并直接使用内嵌 PBR 材质、蒙皮和动画；其 CC BY-NC 边界意味着该文件不得进入发布构建。

当前目标 Mate 60 Pro（ALN-AL00）真机报告 `artifacts/test-runs/20260722-122527-feature-F-003` 记录骨骼主角为 21200 triangles、2 个蒙皮部件、33 joints、33 tracks、2.5 秒动画，3 种生物使用骨骼动画，另有 7 种鱼使用程序化游姿，其中 6 种低面数鱼经过共享 Loop 细分。完整 F-003 通过：10/10 种位移且入镜、运动探针 `197 -> 324`、尾部力度 `0.216–1.034`、胸鳍力度 `0.261–1.080`、纯水域动态 4/5 组通过；13.354 秒真机视频在 `artifacts/device-reviews/20260722-122834-f003/review.mp4`。帧抽查确认鲨鱼完整入镜并可辨鳃裂、背鳍、胸鳍和尾柄，但用户电影级视觉签字仍未完成。

## 三维边界

摄影、生成式导演图和设计参考图只作为场景最远处的背景层，绝不代表完整三维珊瑚花园。当前 F-003 的实时三维基座包含：位移海床、独立焦散面、半透明水面、13 个海扇、42 株程序化海草、摄影测量 hero coral、10 种/26 个生物、项目自产水下 PMREM 辐照环境、动态光照和四层视差；背景图本身也映射到带 UV 流动与焦散的三维 shader 平面。默认画面仍须经过 Mate 60 Pro 连续画面与用户视觉签字；G1 通过不代表任意自由镜头下也有同等密度或细节。

## 自产写实底板生成记录

- 生成方式：OpenAI 内置 imagegen；原始生成图保存在本机 Codex 生成目录，项目只随包 WebP 衍生物。
- 最终提示词：`Use case: photorealistic-natural. Asset type: production-ready vertical mobile underwater background plate for the DeepSea HarmonyOS app. Input images: Image 1 is a composition and color reference; use only the top-right mobile screen labeled 光之浅海 as the reference, not the surrounding contact sheet. Primary request: generate a standalone, high-resolution, photorealistic shallow coral-reef scene that closely preserves the top-right reference screen's composition and cinematic aesthetic. Scene/backdrop: deep cobalt and navy tropical seawater with a visible rippled surface at the top, subtle natural sun shafts, suspended micro-particles, and convincing underwater depth. Subject: a dense layered coral garden concentrated on the right 60 percent, dominated by anatomically believable orange and rust-red gorgonian sea fans, with supporting turquoise, muted cyan, cream, and deep-blue corals; preserve open dark-blue water on the left 35–40 percent for app title and a real-time hero fish. Style/medium: premium documentary underwater photography with cinematic color grading, not illustration and not a game render. Composition/framing: very tall portrait mobile background, eye-level underwater view, strong foreground/midground/background separation, coral silhouettes rising from lower-right toward upper-right, open water at upper-left, closely matching the referenced top-right panel. Lighting/mood: natural filtered sunlight from above, deep blue ambient absorption, warm coral highlights from the right, quiet immersive wonder. Materials/textures: real porous coral surfaces, fine gorgonian branch detail, natural marine growth, subtle backscatter, physically plausible haze and falloff. Constraints: no text, no Chinese characters, no UI, no depth rail, no markers, no border, no large foreground fish, no marine mammals, no diver, no submersible, no architecture, no watermark; the app will add all fish and interface in real time. Avoid: repeated synthetic branch patterns, waxy coral, plastic CGI surfaces, fantasy neon, oversharpening, collage seams, double exposure, blurry low-resolution texture, impossible coral intersections, empty documentary seabed.`
