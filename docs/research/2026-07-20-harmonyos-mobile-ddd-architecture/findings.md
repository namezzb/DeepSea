# HarmonyOS 移动端 DDD 架构调研

## 结论

DeepSea 最合适的不是传统 Android 式全局 MVVM，也不是把服务端 DDD 的每个概念都建成模块，而是：

> **单 Entry HAP 的 feature-first 模块化单体，在每个有真实业务复杂度的 feature 内使用 DDD-lite + Ports and Adapters。**

这与华为 2026-06-30 更新的官方架构方向一致：产品入口、相对独立的功能模块和公共能力分层；功能高内聚、低耦合；底层公共能力不能反向依赖上层。DeepSea 再在功能内部用依赖倒置保护领域模型，就能兼顾鸿蒙运行模型与服务端工程纪律。

## 推荐架构

### 先按业务切，再按层切

顶层以 `exploration`、`observation`、`knowledge`、`voyage`、`contextualqa` 等业务边界组织，而不是全仓统一的 `pages/models/services/repositories`。每个 feature 只在需要时拥有：

- `presentation`：ArkUI、ViewState、页面交互；
- `application`：use case、port、DTO、错误契约；
- `domain`：纯 ArkTS 的业务模型和规则；
- `infrastructure`：ArkWeb、ArkData、文件、AI、系统 Kit 等 adapter。

依赖方向是 `presentation -> application -> domain`，infrastructure 向内实现 port，具体实现只在 `app/composition` 装配。

MVVM 仍然可以用于 ArkUI 的 presentation 内部，但它只是页面状态组织方式：ViewModel／Presenter 调用 use case，不直接承载领域规则、数据库或 ArkWeb controller。

### DDD-lite 的含义

- 必须做战略 DDD：统一语言、bounded context、上下文间公开契约、领域与技术隔离。
- 按复杂度做战术 DDD：有身份和生命周期才建 Entity，有业务约束才建 Value Object／Aggregate，有集合语义才建 Repository。
- 不默认做 CQRS、事件溯源、微服务、总线、分布式事务和一表一仓储。

对 DeepSea 而言，`SceneId`、`SpeciesId`、深度范围、来源许可状态和观察行为可能值得建领域类型；纯展示字号、颜色和按钮状态不值得。

### HarmonyOS 包与领域边界不是一回事

官方允许 feature 根据 Ability、按需加载和部署要求落为 Feature HAP、HAR 或 HSP，但这不代表每个 bounded context 或 layer 都要成为构建模块。

DeepSea 当前只有一个 Entry HAP，第一阶段应先用目录和 import 规则建立边界。等到 API 已稳定且出现两个真实消费者、独立 Ability、按需加载或可测量的构建／包体收益，再拆物理模块。

官方 HMOSWorld 示例印证了 `products/features/commons` 结构，但它是 compatible API 12、175 个 ArkTS 文件且未发现测试文件。它适合证明架构形态，不适合作为 API 24 代码模板或质量标杆。

## DeepSea 特殊边界

渲染器属于技术 adapter，不是领域模型。`OceanRenderer` 端口应由 exploration 的 application 层声明；ArkWeb/Three.js 与 ArkGraphics 3D 分别实现它。跨边界只允许版本化场景 DTO、稳定 ID、命令、事件和错误，不允许 Three.js `Object3D`、WebView controller 或 ArkGraphics scene 对象进入 domain/application。

React、R3F、Drei、Zustand 和 Vite 已证明 Web 原型效率，但当前不是 HarmonyOS 产品外壳的架构合同。它们可以存在于随包 renderer bundle 或原型区，不能定义 ArkTS 业务对象。

## 版本范围

- DeepSea：target API 24、compatible API 23、runtimeOS HarmonyOS；本机 ETS SDK 6.1.1.125。
- 主要平台依据：华为官方《分层架构设计》，更新于 2026-06-30。
- Stage、ArkTS 模块化和官方应用规划页面于 2026-07-20 检查。
- HMOSWorld 示例只用于结构观察，其 compatible API 12 低于本项目，不用于判断 API 可用性。

## 不推荐

- 全局 `models/`、`services/`、`repositories/` 水平分层；它会让一次功能修改横跨全仓。
- 一个页面一个 feature、一个数据库表一个 Repository、一个 DDD layer 一个 HAR。
- 用全局事件总线和 Service Locator 回避明确依赖。
- domain 直接 import `@ohos.*`、ArkUI 状态装饰器或 Three.js 类型。
- 先批量创建所有领域目录与空类，再等待功能填充。

## 验证路径

F-002 是第一条架构 tracer bullet：最小实现只需 renderer port、桥接 DTO、ArkWeb adapter、测试页面和 composition root。验证它能够：

1. 用 fake renderer 对 application use case 做纯单测；
2. 用同一 contract 驱动 ArkWeb adapter；
3. 只替换 adapter 即可接入 ArkGraphics 3D 最小实现；
4. 通过 `./run.sh test feature F-002` 归档真机桥接、生命周期和失败证据。

如果为了替换 adapter 仍需修改 domain 或 observation contract，说明边界设计失败，应先修正边界而不是继续扩展功能。
