# 决策

## 采用

- 以 OceanViz 固定版本的 GLB/PBR/源文件作为 F-003 的配角与栖息地资产基座；近景主角允许替换为可审计的蒙皮 PBR GLB。
- 以 Three.js 运行时分别驱动骨骼动画和参数化鱼体形变；运动参数属于项目域配置，不散落在渲染入口。
- 将 `img2threejs` 的分阶段构建、并排对比与质量门禁思想用于后续资产审核。
- 远景高分辨率导演图只保留为最远背景层；正式场景由实时三维地形、水面、焦散、珊瑚、海草和生物组成。
- `build`、`dev` 和设备测试必须先刷新 ArkWeb 离线 bundle，所有验收只在指定 Mate 60 Pro 上成立。

## 不采用

- 不把 `img2threejs` 接入为高清鱼图自动生成 3D 鱼的生产管线。
- 不把 Hunyuan3D-2 接成面向全球发布的默认生产管线：其图生网格与纹理能力可用于离线研发，但当前许可证对 Territory 有明确地域边界。
- 不把 Stable Fast 3D 接成无条件的发布依赖：其 GLB 输出可用于离线实验，但 Community License 的商业条件、归属与营收门槛仍需发布主体逐项确认。
- 不采用通用、风格化、低模动画鱼或静态摄影测量扫描担任近景主角；只有具名物种、可信解剖、PBR、蒙皮与动画同时可验证的候选才进入真机。
- 不用程序基本体生成物替换有机生物的写实发布资产。
- 不因 10 种资产完成加载就宣称“运动真实”或“100% 还原”；最终视觉签字仍由真机连续画面决定。

## 管线复核

| 候选 | 已确认能力 | 当前结论 |
| --- | --- | --- |
| [`img2threejs`](https://github.com/hoainho/img2threejs) | 参考图到 Three.js 代码的分阶段重建；SkinnedMesh、Morph Target 与 glTF 导出仍列在后续规划 | 只复用并排对比与质量门禁，不用于高清鱼图自动转可游动 GLB |
| [`Hunyuan3D-2`](https://github.com/Tencent-Hunyuan/Hunyuan3D-2) | 单图生成 shape、可选纹理和 GLB；官方说明约需 6 GB（shape）或 16 GB（shape+texture）显存 | 仅保留研发候选；[许可证](https://github.com/Tencent-Hunyuan/Hunyuan3D-2/blob/main/LICENSE)地域边界不满足当前全球发布前提 |
| [`Stable Fast 3D`](https://github.com/Stability-AI/stable-fast-3d) | 单图生成带材质 GLB；官方说明约需 6 GB VRAM | 仅保留研发候选；[Community License](https://github.com/Stability-AI/stable-fast-3d/blob/main/LICENSE.md)不是无条件发布授权 |
| 社区动画鱼 GLB | 可直接下载的循环动画，常见为 CC-BY | 本轮样本偏低模、通用或风格化，未发现可替换当前具名物种的发布候选 |

2026-07-21 的首轮研究没有把生成结果或社区候选放入 HAP。2026-07-22 只有加勒比礁鲨因同时满足“具名物种解剖可信、PBR 纹理、蒙皮动画、来源完备、Mate 60 Pro 连续画面通过”而获准进入内部竞赛构建；其 CC BY-NC 边界另行登记。

## 2026-07-22 主角鱼路线修正

- 淘汰 152333 面的静态突额鹦嘴鱼摄影测量扫描。高面数没有解决轮廓、运动和真机可读性，反而暴露量化坐标变换与多部件材质问题；其失败画面不得作为 G1 结果。
- 内部竞赛 G1 改用 DigitalLife3D 的具名加勒比礁鲨：21200 triangles、2 个 SkinnedMesh、33 joints、33 条动画轨、2.5 秒循环、2 个内嵌 PBR 贴图部件。Three.js 保留原始分部材质与骨骼动画，项目只负责归一化、完整轮廓构图和平滑三维路线。
- 当前资产为 CC BY-NC 4.0，只批准用于用户明确授权的内部非商业竞赛原型；不得进入发布构建。若该路线视觉签字通过，发布版本应采购商业授权或按同一技术合同替换为可发布的艺术家资产。
- FishSim 证明的可复用生产思想是“Rigify 鱼体骨架 + 目标/阻力/尾鳍与胸鳍参数 + 烘焙关键帧”。当前不把 Blender 插件接入运行时；它只作为后续自产或采购资产的离线动画生产参考。

## 游姿依据

- 尖吻鲈、金头鲷、鳀鱼、沙丁鱼、红鲻鱼和海鲈采用 body-caudal 推进：形变从后躯铰点开始，振幅向尾部递增，形成后向传播体波。
- 雀鲷与鹦嘴鱼采用 pectoral/labriform 主推进：胸鳍承担主要推进，尾部只辅助姿态和加速。该区分参考 [Westneat 与 Walker 的 labriform 运动研究](https://pubmed.ncbi.nlm.nih.gov/9319793/) 与[鱼类游动模式综述](https://researchportal.hw.ac.uk/en/publications/review-of-fish-swimming-modes-for-aquatic-locomotion/)。
- 2026-07-21 基线中的 8 种程序化鱼都叠加确定性的 burst–coast 包络，使推进阶段与滑行阶段可测切换；当前其中 1 种已由骨骼鲨鱼替代，剩余 7 种保留该机制。burst–coast 的节律方向参考[相关动力学研究](https://arxiv.org/abs/2002.09176)，具体参数仍以物种审校和真机连续画面为最终门槛。

## 可替换边界

`shallow-ecosystem.js` 保存物种、动画合同、构图合同与路线；`shallow-species-system.js` 只负责资产实例、材质保真、AnimationMixer 与轨迹。未来可将任一 GLB 替换为艺术家精修、摄影测量后重拓扑/绑定或合规图生 3D 资产，只要保留同一物种合同并重新通过真机门禁。

## 回滚

任何新增资产导致目标机 shader 失败、明显毛刺、运动不可信或帧率不可接受时，只回滚对应物种/栖息地实例；不得回退为“静态贴图即完整三维”的表述。
