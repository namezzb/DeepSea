# ArkWeb G0 载荷

这是 `F-002` 的独立 WebGL2 真机门禁源码，不是最终浅海画面。它验证：

- Three.js WebGL2 上下文；
- 随包 `rawfile` 的 GLB 与 KTX2/Basis 加载；
- Web 到 ArkTS 的有序异步桥接；
- ArkTS 到 Web 的 `runJavaScript` 反向调用；
- 点选事件、渲染进程异常日志与前后台恢复后的再次调用。

构建：

```bash
cd app/web/arkweb-g0
npm install
npm run build
```

产物固定写入 `app/entry/src/main/resources/rawfile/g0/`。该目录中的 GLB 与 KTX2 是受版本控制的输入资产；Vite 生成 `index.html`、`app.js`、`app.css`，并从 three.js 依赖复制 Basis 转码器。

桌面浏览器可使用 `?bridgeStub=1` 模拟 ArkTS 注入对象；这个结果不能替代 HarmonyOS 真机证据。
