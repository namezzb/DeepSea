# ArkWeb G1 黄金切片

这是 `F-003` 的 10–15 秒竖屏浅海视觉门禁，也是后续大场景可替换、可扩展的实时三维基座。Three.js 当前渲染 10 种/22 个浅海生物、5 类运动、位移海床、动态焦散与水面、摆动海扇/海草、摄影测量珊瑚、动态光照和四层视差。高分辨率导演图只映射在最远的动态 shader 平面上，用于锁定设计稿构图与远景细节，不再把贴图层描述成完整三维场景。

构建：

```bash
cd app/web/arkweb-g1
npm ci
cd ../../..
./run.sh build
```

`run.sh build/dev/test` 都会先刷新产物到 `app/entry/src/main/resources/rawfile/g1/`，再构建 HAP。ArkTS 通过私有同源 URL 拦截所有资源，不提供网络兜底。桌面浏览器可使用 `?bridgeStub=1` 模拟 ArkTS 桥接，追加 `&plate=design` 或 `&plate=seafan` 可切换最远背景层做 A/B；F-003 的视觉、运动与性能结论只接受指定 Mate 60 Pro 真机评审。

边界与许可见 [ASSETS.md](./ASSETS.md)。
