---
status: accepted
---

# Feature-first DDD-lite 鸿蒙移动端架构

## 决策

深境采用 **feature-first 模块化单体 + DDD-lite + Ports and Adapters**。

HarmonyOS 的 Stage、UIAbility、ArkUI、ArkWeb、ArkData 和其他系统 Kit 负责运行与交付；产品代码先按业务边界组织，再在每个边界内部按 `presentation`、`application`、`domain`、`infrastructure` 分层。依赖只能指向业务核心，具体平台实现通过端口接入，并在应用组合根完成装配。

当前工程保持一个 Entry HAP。目录边界先于构建模块边界；只有真实的复用、独立 Ability、按需加载或独立部署需求出现后，才把稳定边界提升为 HAR、HSP 或 Feature HAP。

## 为什么不是照搬服务端 DDD

深境有真实且会增长的领域语言：生态带、生态转折点、观察卡、可追溯内容资产、航迹和情境问答。DDD 的战略设计适合保护这些语义，避免它们被页面、数据库表或 Three.js 对象定义。

但移动端同时受 UI 生命周期、主线程、包体、设备能力和单应用部署约束。第一版不引入微服务、事件溯源、全局 CQRS、分布式事务或“一表一仓储”等服务端惯性做法。DDD 在这里主要用于：

- 统一语言与边界上下文；
- 业务规则不依赖 UI、存储和渲染框架；
- 外部能力可替换且可做契约测试；
- 控制跨功能依赖和改动爆炸半径。

实体、值对象、聚合、领域服务和领域事件只在确有身份、约束、一致性或业务行为时引入。简单展示数据保持简单，不为形式完整制造空壳类。

## 与 HarmonyOS 官方分层的映射

| HarmonyOS 官方层次 | DeepSea 落位 | 责任与依赖 |
| --- | --- | --- |
| 产品定制层 | `app/` 与 Entry HAP | UIAbility、Navigation、设备／产品配置、组合根；只做启动、导航和装配 |
| 基础特性层 | `features/<bounded-context>/` | 高内聚业务纵切；对外只暴露 application contract 和导航入口 |
| 公共能力层 | `shared/` 及确实跨功能的 platform adapter | 通用 UI、日志、时钟、序列化等；必须稳定、无反向依赖、至少有真实复用者 |

华为官方模型描述的是产品、功能和公共能力的逻辑及部署层次；它不替代领域建模。DeepSea 在每个功能模块内部再加 DDD-lite 分层，从而同时保留 HarmonyOS 的交付模型和领域依赖倒置。

## 依赖规则

```text
app/composition ──constructs──> presentation + infrastructure
presentation ───────calls─────> application ─────uses────> domain
infrastructure ─implements────> application ports
infrastructure ─────maps──────> domain types
```

- `presentation`：ArkUI Page、Component、页面级 ViewState／Presenter。它把用户意图转换为 use case 调用，把返回结果投影为 UI 状态。
- `application`：一个用户动作对应一个清楚命名的 use case，负责编排流程、权限和端口；端口、跨层 DTO 与错误契约放在这里。
- `domain`：实体、值对象、策略、聚合边界和领域事件。必须是纯 ArkTS，不得 import ArkUI、UIAbility、ArkWeb、Three.js、存储 SDK 或设备 Kit。
- `infrastructure`：ArkWeb／ArkGraphics 3D 渲染、文件与数据库、内容解析、AI、系统 Kit 等适配器。它实现 application/domain 声明的端口，不向内泄漏平台类型。
- `app/composition`：唯一允许知道具体实现并完成依赖注入的位置；优先显式构造函数和工厂，不引入全局 Service Locator。

同一 feature 内不得让 domain 反向依赖 application，也不得让 application 依赖 presentation 或具体 infrastructure。跨 feature 调用只能经过目标 feature 的公开 application contract、稳定 ID 或明确事件，禁止直接 import 对方内部目录。

## 初始业务边界

这些是按当前 PRD 与 `CONTEXT.md` 得出的初始边界，不要求一次性创建空目录；只有实现对应 feature 时才落代码。

| 边界 | 拥有的语言与规则 | 不拥有 |
| --- | --- | --- |
| `exploration` 探索 | 下潜、当前深度、生态带、生态奇观、场景进入与退出、镜头旅程 | Three.js 对象、ArkWeb 生命周期 |
| `observation` 观察 | 可观察目标、稳定对象 ID、聚焦、观察卡进入与退出 | 物种事实审核、通用聊天 |
| `knowledge` 内容 | 物种身份、事实、来源、许可、版本、审核状态 | UI 展开状态、运行时网页抓取 |
| `voyage` 航迹 | 本地发现记录、重访和个人航迹 | 登录、云同步、游戏化进度 |
| `contextualqa` 情境问答 | 从观察卡发起的问题、上下文、回答和安全回退 | 自动旁白、无上下文聊天入口 |

渲染不是业务边界，而是 `exploration` 的外部能力。若未来渲染工具链发展成多个 feature 的稳定公共平台，再通过 ADR 提升为独立技术模块。

## 推荐目录

第一条垂直切片从最少目录开始，不预建空层：

```text
app/entry/src/main/ets/
├── app/
│   ├── ability/                 # Stage/UIAbility 接入
│   ├── navigation/              # 产品级导航
│   └── composition/             # 具体 adapter 装配
├── features/
│   └── exploration/
│       ├── presentation/        # ArkUI + ViewState
│       ├── application/
│       │   ├── usecases/
│       │   ├── ports/           # OceanRenderer 等
│       │   └── contracts/       # SceneDocument、消息 DTO
│       ├── domain/              # SceneId、Depth、探索规则
│       └── infrastructure/
│           └── rendering/
│               ├── arkweb/
│               └── arkgraphics/
└── shared/
    ├── kernel/                  # 极少量、语义稳定的跨域原语
    └── ui/                      # 无业务语义的通用 ArkUI 组件

app/entry/src/main/resources/rawfile/
└── renderer/                    # 随包 Web bundle、GLB、纹理与清单
```

首个 F-002 Spike 只需要建 `OceanRenderer` 端口、版本化桥接 DTO、ArkWeb adapter、测试页和组合根。若尚无领域规则，`domain/` 可以暂不出现；不得为了目录对称写空的 Entity、Repository 或 Service。

## ArkUI 与状态

- MVVM 可以作为 presentation 内部的 UI 组织模式，但不是全应用架构；ViewModel／Presenter 只管理 ViewState 并调用 use case，不拥有领域规则或具体 infrastructure。
- ArkUI 状态只存在于 presentation。领域对象不得添加 UI 状态装饰器，也不得直接承担 ViewModel。
- 页面只持有渲染所需的 ViewState；业务动作进入 application use case，避免把流程堆进 `build()` 或点击回调。
- 新代码优先评估 ArkUI 状态管理 V2，但具体装饰器必须以项目 API 24 编译结果为准；不得让状态管理版本进入 domain contract。
- 生命周期事件先进入 adapter，再转换为应用语义；application 不直接接收 WebView、UIAbility 或 Window 对象。

## 可替换渲染层

`OceanRenderer` 是 application port，ArkWeb/Three.js 和 ArkGraphics 3D 是两个 adapter。跨边界只传递版本化数据、稳定 ID 和明确事件：

- ArkTS -> renderer：加载场景、进入／退出、聚焦对象、相机意图、质量档位；
- renderer -> ArkTS：就绪、失败、对象命中、可观测性能与恢复结果；
- 禁止传递 Three.js `Object3D`、材质、WebView controller 或 ArkGraphics scene 对象；
- ArkWeb 消息使用带 `version`、`type`、`requestId`、`payload` 的 envelope，双向校验并保持异步；
- 生命周期、线程、序列化和错误映射全部封装在 adapter 内。

这使 `F-002` 的失败证据只替换 adapter，不重写探索、观察卡、物种身份和航迹。

## 模块拆分阈值

默认保持单 Entry HAP 内的目录边界。满足下列条件之一并有构建／运行证据时才拆物理模块：

- 两个以上稳定消费者需要同一能力，且公开 API 已收敛：考虑 HAR；
- 功能必须由独立 Ability 承载或按设备／场景独立部署：考虑 Feature HAP；
- 同一应用内确有动态共享、按需加载或独立版本收益：评估 HSP；
- 拆分能够带来可测量的构建、包体、加载或团队并行收益，而非只增加配置文件。

一个 bounded context 不必等于一个 HAP/HAR/HSP，一个 layer 更不得机械等于一个构建模块。

## 代码红线

- 不建横跨全仓的 `models/`、`services/`、`repositories/` 或万能 `utils/`。
- Repository 只表达聚合的集合／持久化语义；HTTP、文件、渲染和 AI 分别使用准确的 Port/Gateway 名称。
- 不用全局事件总线掩盖依赖；领域事件必须有明确发布者、订阅者、负载和一致性边界。
- 不让 feature 之间共享可变单例状态；跨域数据通过 ID、快照 DTO 或显式查询获得。
- 不把 React／R3F／Drei／Zustand／Vite 原型依赖直接定义为鸿蒙产品外壳契约；它们当前只属于 Web 渲染原型与构建工具。
- 不以“DDD”为理由增加无业务行为的贫血类、重复 mapper 或一层转发接口。

## 验证策略

| 边界 | 最小证据 |
| --- | --- |
| domain | 纯 ArkTS 单元测试；无 HarmonyOS 运行时也能验证规则 |
| application | fake ports 的 use case 测试；覆盖成功、失败、取消和恢复 |
| adapter | 对同一 port 跑契约测试；ArkWeb 桥接消息做 schema 与兼容性测试 |
| presentation | ArkUI 组件／页面测试；不重复证明领域规则 |
| vertical slice | `./run.sh test feature <ID>` 的构建、部署、截图、日志与真机证据 |

架构完成的判断不是“目录已经创建”，而是一个产品行为能从 UI 入口贯穿 use case、domain 与 adapter，并可在不改业务核心的情况下替换测试 fake 或第二个 adapter。

## 后果

收益是业务语言、渲染路线和 HarmonyOS 平台演进互不绑死，F-002 的 ArkWeb Spike 也能成为正式架构的第一条 tracer bullet。成本是需要维护公开 contract、映射平台错误并持续约束 import 方向；如果功能很简单，DDD-lite 必须允许它保持简单。
