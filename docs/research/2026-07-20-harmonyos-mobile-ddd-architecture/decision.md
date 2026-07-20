# 决策

采用 **feature-first 模块化单体 + DDD-lite + Ports and Adapters**，当前保持单 Entry HAP。

- 先按业务边界拆 feature，再在需要时建立 presentation/application/domain/infrastructure。
- domain 保持纯 ArkTS；HarmonyOS Kit、存储、ArkWeb、Three.js、ArkGraphics 3D 和 AI 都通过 adapter 接入。
- 跨 feature 只使用公开 application contract、稳定 ID 或明确事件。
- ArkWeb/Three.js 与 ArkGraphics 3D 实现同一个 renderer port，不让引擎对象进入业务核心。
- HAR/HSP/Feature HAP 只在复用、Ability、按需加载或部署证据成立后拆分。
- 不引入微服务、全局 CQRS、事件溯源、万能事件总线、Service Locator 和机械 Repository。

正式约束见 `docs/adr/0006-feature-first-ddd-lite-mobile-architecture.md`。当前推进方向仍是 F-002 ArkWeb G0 真机门禁，这一架构不改变功能优先级，只定义实现边界。
