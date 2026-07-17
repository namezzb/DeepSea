# 深境 DeepSea

面向大众的沉浸式海洋探索应用。用户沿连续深度仪进入不同生态带，在局部观察域自由欣赏、点选对象并按需获取科普；体验优先，科学信息可追溯。

## 当前状态

- 产品定义已确认，第一版是无需登录与实时网络的个人端探索闭环。
- 工程已完成 ArkTS HarmonyOS 本机启动基线：目标 API 24、兼容 API 23，并已在 `Pura 90` 本地模拟器完成构建、安装和启动验证。
- 珊瑚花园生态行为、三维图形方案、端侧 AI、权威知识库和跨端能力均仍需分别 Spike 或实现；它们不是已交付的技术栈。

## 快速开始

```bash
./run.sh dev
```

更多命令与模拟器手动操作见 [开发运行手册](docs/开发运行手册.md)。

## 文档

- [产品需求文档](docs/design/bioluminescent-editorial-ui-review/深境-PRD-v1.0.md)
- [生物发光科学编辑界面评审稿](docs/design/bioluminescent-editorial-ui-review/README.md)
- [产品术语](CONTEXT.md)
- [关键决策记录](docs/adr/)
- [开发运行手册](docs/开发运行手册.md)
- [竞赛策略草案（待事实校准）](docs/深境-竞赛策略.md)
