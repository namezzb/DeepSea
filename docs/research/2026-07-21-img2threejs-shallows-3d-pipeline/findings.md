# 结论

`img2threejs` 不能承担“高清鱼类照片直接转成可发布、可骨骼游动的真实 3D 鱼”这一职责。它在固定提交 `a2907eb5` 中明确是 reference-to-code 的重建工作流，不是摄影测量或网格提取器；SkinnedMesh、Morph Target 与 glTF 导出仍是 v1.4 规划项。

F-003 应继续采用“有明确许可的真实 GLB/PBR 源资产 + 物种运动模型 + 真机视觉门禁”路线。本轮使用 OceanViz 固定提交 `80bcff2b` 扩展到 10 种生物，其中乌贼和赤蠵龟保留真实骨骼动画，其余鱼类在低面数纹理网格上做身体波与尾鳍形变，并统一沿平滑三维路径切线朝向、转弯侧倾。

## 为什么

- 写实生物的主要难点不是“有一张高清图”，而是可信的多视角体积、干净拓扑、皮肤权重、动作片段、PBR 材质、真机 shader 兼容和移动端预算。
- 单张图片无法提供背面、遮挡结构、关节与运动学信息；用程序基本体重建更适合硬表面或风格化对象。
- OceanViz 提供可直接审计的 GLB、纹理和 Blender 源文件；比现场臆造鱼体更适合作为 F-003 的可替换资产基座。
- 真实感仍要在目标 Mate 60 Pro 上看运动、光流、层次和帧率，桌面 WebGL 预览不能代替。

## 当前管线

1. 资产准入：固定上游 commit，核对模型、纹理、源文件、许可与禁止使用的目录。
2. 移动端派生：GLB 保持上游字节不变；高分辨率纹理离线转 WebP 并限制到运行时需要的通道和尺寸。
3. 生物域配置：物种名、学名、数量、运动类型、路径、尺寸、频率和摆幅集中在 `shallow-ecosystem.js`。
4. 运动：骨骼物种使用 AnimationMixer；静态鱼使用尾鳍权重渐增的顶点形变；所有个体沿连续三维路径切线朝向并随转向侧倾。
5. 栖息地：远景导演底板只作为最远层；实时层包含位移地形、焦散、水面、海扇、海草、摄影测量珊瑚和动态光源。
6. 门禁：构建必须刷新 ArkWeb bundle；真机同时核对 10 种资产、10/10 位移、shader 日志、双 UI 快照、截图和动态序列。

## 版本范围

- HarmonyOS 6.1.1 / API 24，兼容 API 23。
- ArkWeb WebGL2，Mate 60 Pro / Maleoon 910。
- Three.js `0.185.0`。
- img2threejs `a2907eb5b0d00d6792150948f904eb901dc202c4`。
- OceanViz `80bcff2be7d9b617139631cc228fa5901bdc0883`。

## 风险与非建议

- 不将 `img2threejs` 宣称为图生 3D 或真实生物自动生成器。
- 不把远景摄影/生成图称为完整三维海底；它只是可被实时几何遮挡的最远导演层。
- 不使用 OceanViz 中标注为 internal use only 或许可不清的资产。
- 不从一次静态截图推断游动真实；至少需要真机运动日志与连续帧人工评审。
- EUPL 衍生作品与源代码提供义务在正式发布前仍需合规复核。

## 验证步骤

```bash
DEEPSEA_HDC_TARGET=2MM0223A26000093 ./run.sh test feature F-003
```

验收时同时检查本次 `artifacts/test-runs/` 的 `runtime-verification.log`、`hilog-filtered.log`、`screenshot.jpeg` 和连续真机截图。日志必须包含 `motion-settled` 且 `movingSpeciesCount=10`，不得出现 shader 编译失败、`INVALID_OPERATION` 或运动契约失败。
