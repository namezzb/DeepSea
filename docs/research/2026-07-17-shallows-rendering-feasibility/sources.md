# 来源

## 本地项目

- `docs/design/bioluminescent-editorial-ui-review/README.md`
- `docs/design/bioluminescent-editorial-ui-review/深境-PRD-v1.0.md`
- `docs/adr/0005-replaceable-rendering-and-device-gate.md`
- `features.json`
- `progress.md`
- `prototypes/deepsea-shallows/NOTES.md`
- `prototypes/deepsea-shallows/src/scene/`
- `prototypes/deepsea-shallows/src/creatures/`
- `prototypes/deepsea-shallows/src/coral/CoralGarden.jsx`
- `prototypes/deepsea-shallows/public/assets/models/`

## Three.js 官方

- [WebGLRenderer](https://threejs.org/docs/pages/WebGLRenderer.html)
- [GLTFLoader](https://threejs.org/docs/pages/GLTFLoader.html)
- [MeshPhysicalMaterial](https://threejs.org/docs/pages/MeshPhysicalMaterial.html)
- [InstancedMesh](https://threejs.org/docs/pages/InstancedMesh.html)
- [KTX2Loader](https://threejs.org/docs/pages/KTX2Loader.html)
- [Skinning and morphing example](https://threejs.org/examples/webgl_animation_skinning_morph.html)
- [Unreal Bloom example](https://threejs.org/examples/webgl_postprocessing_unreal_bloom.html)
- [GPGPU flocking example](https://threejs.org/examples/webgl_gpgpu_birds.html)
- [Water](https://threejs.org/docs/pages/Water.html)

## HarmonyOS / OpenHarmony

- [Huawei ArkGraphics 3D](https://developer.huawei.com/consumer/cn/sdk/arkgraphics-3d/)
- 已安装 ETS SDK `6.1.1.125`：`@ohos.web.webview.d.ts`、`graphics3d/Scene*.d.ts`、`component/component3d.d.ts`
- [OpenHarmony ArkGraphics 3D animation](https://gitee.com/openharmony/docs/blob/2faa5b48479b16be679f55b49ad56ba9dcb0a2db/en/application-dev/graphics3d/arkgraphics3D-animation.md)（仅作共享基础补充，不能替代 HarmonyOS 真机证据）
- [OpenHarmony ArkGraphics 3D resources](https://gitee.com/openharmony/docs/blob/4f4570e7b3581c71e5f1a40367b1c2bde9a3616b/zh-cn/application-dev/graphics3d/arkgraphics3D-resource.md?skip_mobile=true)（同上）

全部来源检查日期：2026-07-17。

## 2026-07-20 补充来源

- [OceanViz 3 资产与程序动画流程](https://github.com/Official-EwE/OceanViz/blob/main/docs/assets.md)
- [OceanViz 3 鱼群与性能技术](https://github.com/Official-EwE/OceanViz/blob/main/docs/techniques.md)
- [OceanViz Grouper 模型、PBR 纹理与 Blender 源文件](https://github.com/Official-EwE/OceanViz/tree/80bcff2be7d9b617139631cc228fa5901bdc0883/SourceAssets/Models/DYNAMIC/Grouper)
- [EUPL 1.2 权利与再分发义务 FAQ](https://interoperable-europe.ec.europa.eu/collection/eupl/faqs)
- [NPS Seafan 原始摄影与公共领域使用说明](https://www.nps.gov/media/photo/gallery-item.htm?id=13e37af7-e65d-a8d2-ef38-5c8f70f2094d&gid=3649DB20-C6E6-2248-99AA3EDACE146E87)
- [NOAA Ocean Exploration 橙色柳珊瑚原始摄影](https://oceanexplorer.noaa.gov/multimedia/explorations-24pr-usvi-biotech-gallery-media-orange-gorgonian/)
- [Florida Keys NMS Deep Water Sea Fan 竖幅摄影](https://sanctuaries.noaa.gov/pgallery/pgflorida/living/living_11.html)
- [NOAA National Ocean Service 图像使用与署名政策](https://oceanservice.noaa.gov/about/faq.html)
- [CSIRO ScienceImage 3490 Gorgonians 原图与 CC BY 3.0](https://commons.wikimedia.org/wiki/File:CSIRO_ScienceImage_3490_Gorgonians.jpg)
- [NOAA Deep-Sea Coral Portal Northeast 橙色海扇](https://deepseacoraldata.noaa.gov/regions/Northeast)
- [Smithsonian 3D Coral Collection](https://3d.si.edu/corals)
- [Smithsonian 3D API](https://3d-api.si.edu/api-docs/)
- 本机 ETS SDK `6.1.1.125`：`@ohos.window.d.ts` 的 `setImmersiveModeEnabledState`、`setWindowSystemBarEnable` 与 `getMainWindowSync`
- OpenAI 内置 imagegen：以仓内设计 01 右上浅海分镜为参考生成项目自产 `864×1821` 写实底板；Generation ID、最终提示词和 SHA-256 记录在 `app/web/arkweb-g1/ASSETS.md`
