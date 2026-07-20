# 光之浅海原型验证结论（2026-07-17）

## 验证方式

- `npm run build` 通过（Vite 8 + React 19 + @react-three/fiber v9 + drei v10 + zustand v5 + three 0.185）。
- Playwright 逐状态人工核验：序章、下潜中段（深度仪 45m）、观察域（86m）、主角卡、科学资料展开、问一问占位、鱼群卡、浮游微光卡、卡片关闭、声景开关、有界环视与滚轮推移。
- 性能：桌面 Chrome、devicePixelRatio=2 下 rAF 实测 61 fps。
- 控制台无错误（favicon 已内联置空）。

## 结论

1. R3F 技术栈可快速复现并超越此前手写 three.js 原型的视觉与交互完整度；zustand 状态机（loading→prelude→descent→garden）驱动序章—下潜—观察域流畅可行。
2. 真实 3D 资产管线成立：直连下载（Khronos glTF-Sample-Assets、poly.pizza、Poly Haven）+ gltf-transform 离线压缩（BarramundiFish 12.5MB→408KB）+ ASSETS.md 许可登记，满足资产红线。
3. 写实海扇与镰鱼模型未找到许可干净且可直连下载的来源：Sketchfab CC-BY 下载需登录，Smithsonian 3D 对自动化访问返回 403。两者保留程序化自研并在登记册标注；若后续提供 Sketchfab 账号可替换升级。
4. 有界探索（限角度环视 + 阻尼有限推移）手感成立，未引入游戏化自由飞行，符合 PRD 分阶段航线约束。
5. 对 F-002 的意义：Three.js 侧视觉与交互风险已大幅降低；剩余关键风险是 ArkWeb 真机门禁（WebGL2、离线 GLB、桥接、前后台恢复、持续运行与性能），仍需在 Mate 60 Pro 执行。

## 已知边界

- 仅桌面浏览器验收；未做触屏与移动端布局。
- 鱼群避让为整体扩散脉冲，非逐个体避障；主角航线固定循环，未做对用户位置的实时响应。
- 观察卡内容为策展占位文案（镰鱼事实取自设计稿，来源 WoRMS·NOAA 待正式审校）。
