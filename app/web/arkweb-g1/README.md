# ArkWeb G1 黄金切片

这是 `F-003` 的 10–15 秒竖屏浅海视觉门禁：NPS 公共领域真实珊瑚摄影作为默认 2.5D 导演式底板，Three.js 实时渲染可信形变主角鱼、实例鱼群、PBR 前景珊瑚、水下粒子/光学和点选反馈。仓内设计方向图保留为构图 A/B 基准，不承担真实表面细节。

构建：

```bash
cd app/web/arkweb-g1
npm install
npm run build
```

产物固定写入 `app/entry/src/main/resources/rawfile/g1/`。ArkTS 通过私有同源 URL 拦截所有资源，不提供网络兜底。桌面浏览器可使用 `?bridgeStub=1` 模拟 ArkTS 桥接，追加 `&plate=design` 可切回设计稿裁切底板做 A/B；F-003 的视觉结论只接受目标真机评审。

边界与许可见 [ASSETS.md](./ASSETS.md)。
