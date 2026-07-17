# 光之浅海 R3F demo 设计

> 日期：2026-07-17
> 范围：`prototypes/deepsea-shallows/` 一次性原型，验证「生物发光科学编辑」视觉方向与真实 3D 资产管线；不替代 PRD、不改变 `features.json` 状态。
> 视觉基准：`docs/design/bioluminescent-editorial-ui-review/`（主仓）01/02/03/05 中序章、光之浅海观察域、观察卡、深度仪部分。

## 已确认决策（来自用户）

| 决策点 | 结论 |
| --- | --- |
| 模型来源 | 混合精选：写实模型优先 CC-BY（署名入册），鱼群可用 CC0；全部离线下载并记录来源/许可/作者/日期/审核状态 |
| 页面范围 | 入海序章 + 向下探索过渡 + 光之浅海观察域（设计稿 01→03 的完整演示路径） |
| 有界探索 | 有界环视（限角度）+ 观察域内有限游移（阻尼边界），不做自由飞行 |
| 问一问 | 占位入口：点击提示「后续版本」 |
| 验收平台 | 仅桌面浏览器；不跑 ArkWeb 真机门禁（属 F-002） |
| 实现方案 | B：react-three-fiber 全新工程，JavaScript（JSX） |

## 体验状态机

zustand 驱动：`loading → prelude → descent → garden`，覆盖层 `selection / card / science / qa-toast`。

1. **loading**：资产加载，克制进度提示。
2. **prelude 入海序章**（对齐 01 左图）：仰视水面光柱、鱼群剪影、右缘深度仪 0m、标题与「向下探索」提示。
3. **descent 向下探索**（对齐 01 中图）：首次向下手势/滚轮触发；相机沿分阶段航线下潜，粒子流相对上移，深度数 0→86 滚动；约 4 秒，不可自由飞行。
4. **garden 光之浅海观察域**（对齐 03 六态）：86m；有界环视 + 有限游移；主角镰鱼、银色鱼群、浮游微光三类可点选对象；聚焦反馈（同心圆涟漪）后出观察卡。
5. **观察卡**（对齐 02/03）：底部纤薄卡片，顶部橙色短划，名称 + 一句特征 + 双按钮（主按钮按对象变化：科学资料/了解群游/了解现象；次按钮固定「问一问」）。
6. **科学资料展开**（对齐 02 右上图）：学名、分布深度、栖息地、资料来源、更新时间；内容为随包策展文案。
7. **问一问占位**：轻提示「问答能力将在后续版本到来」。
8. **声景**：边缘开关，程序化水下环境声，默认关闭。

## 场景与视觉系统

- **水体**：渐变穹顶 shader（深靛→墨黑）、FogExp2、上方动态水面（波浪顶点 + 焦散亮纹）、悬浮浮游粒子（可点选现象）。
- **光照**：ACES tone mapping；平行光「阳光」穿水（含阴影）、半球环境光、珊瑚补光；Bloom + 暗角后处理；体积感光柱（锥体加性混合）。
- **海底**：沙地焦散 shader、岩石（真实 GLB）。
- **珊瑚花园**（对齐 03 构图）：右侧高大橙色海扇为主视觉，左侧青蓝分枝珊瑚，中景点缀盘状珊瑚与海葵；全部优先真实 GLB。
- **生物**：银色鱼群（真实鱼模型实例化 ~90，环路巡游 + 点按扩散避让再汇合）；主角镰鱼（真实 GLB，分阶段登场航线，会靠近观察点）；序章背景鱼群剪影。
- **有界探索**：拖拽环视 yaw ±0.62 / pitch ±0.22；滚轮/双指沿视线有限推移（锚点球域 r≈2.5m，阻尼回弹）；深度仪右缘常显。

## 资产管线与许可登记

- 存放：`public/assets/models/*.glb`，登记册 `public/assets/ASSETS.md` + `manifest.json`（名称、科学身份、来源 URL、作者、许可、下载日期、审核状态）。
- 候选来源（按可直连下载排序）：Khronos glTF-Sample-Assets（CC0，BarramundiFish 写实银鱼）、Poly Haven（CC0，岩石/可能珊瑚）、Quaternius/Kenney（CC0，风格化备选）、poly.pizza（CC0/CC-BY 聚合）、Smithsonian 3D（CC0，需运行时验证可下性）。
- Sketchfab CC-BY 下载需登录，若被阻断则回退上述来源并在 ASSETS.md 记录；任何类别最终无法获得真实模型时，保留自研程序化几何并在登记册标注「程序化自研」。
- 优化：gltf-transform 离线压缩纹理（≤1K webp）；几何不压缩，避免运行时解码器依赖，保证完全离线。
- 红线：授权不明或仅限非商业的资产不得进入；登记册即审核证据。

## 工程结构

```
prototypes/deepsea-shallows/
├── index.html / package.json / vite.config.js
├── public/assets/{models,ASSETS.md,manifest.json}
└── src/
    ├── main.jsx / App.jsx
    ├── state/store.js            # zustand 状态机
    ├── scene/                    # Experience/WaterDome/WaterSurface/Seafloor/GodRays/Particles/Lighting/Effects
    ├── creatures/                # School/HeroFish/Silhouettes
    ├── coral/                    # CoralGarden + placements.js
    ├── interaction/BoundedRig.jsx
    ├── ui/                       # DepthGauge/GestureHint/ObservationCard/SciencePanel/QaToast/SoundToggle/Loading
    ├── audio/ambience.js
    └── content/observations.js   # 策展卡片文案
```

技术栈：Vite + React 19 + @react-three/fiber v9 + @react-three/drei + @react-three/postprocessing + zustand + three。旧原型 `prototypes/threejs-coral-garden/` 在新原型验证通过后删除（原型区约定）。

## 错误处理

- 单个 GLB 加载失败：该类别回退程序化几何并在控制台与 ASSETS.md 标注，不阻断进入。
- WebGL 不可用：显示克制的中文提示页。
- 资产加载超时（>20s）：允许以已加载内容进入，缺失类别走回退。

## 验证

- `npm run build` 通过；dev server 控制台无错误。
- Playwright 截图逐状态对照设计稿：prelude、descent 中段、garden 全景、聚焦涟漪、观察卡、科学资料展开、问一问占位、声景开关态；迭代至视觉语言/构图/色彩/信息层级对齐（生成图的具体物种数值文案不视为已确认实现，以 PRD 为准）。
- 桌面 60fps 目标；实例化鱼群与合并静态几何控制 draw call。
- 结论回写 `prototypes/deepsea-shallows/NOTES.md` 与根 `progress.md`；`features.json` 状态不变。
