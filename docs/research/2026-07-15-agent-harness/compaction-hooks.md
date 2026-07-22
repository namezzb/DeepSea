# Codex 压缩生命周期 Hook 调研

检查日期：2026-07-15
本机版本：`codex-cli 0.144.3`

## 结论

已为 DeepSea 添加**仓库内** `.codex/hooks.json`，且未修改 `~/.codex/hooks.json`。后者已经承载全局代码采集 Hook；Codex 会合并所有匹配的 Hook，因此项目级 Hook 不会覆盖它。

但不要把“每次压缩前自动写 `progress.md` 与 `memory.md`”作为目标：Hook 只能运行确定性的脚本，并不知道 Agent 对当前改动的判断。自动生成 `memory.md` 会制造不真实的经验；用 `PreCompact` 阻止压缩也只会中止当前压缩，不会让 Agent 自动补写交接。

## 初始两层方案（2026-07-22 前）

| 时点 | 自动化职责 | 不自动化的内容 |
| --- | --- | --- |
| `PreCompact` | 运行 harness 校验，保存 git 状态、当前焦点和校验结果到被忽略的 `.codex/runtime/last-compaction.md` 快照 | 不改写 `progress.md` 或 `memory.md` |
| `SessionStart`，`matcher: startup\|compact` | 运行 `pwd`、git 实时检查和 `./run.sh status`，显示当前功能的 `features.json` 注册表状态；其 stdout 会作为新的 developer context 注入 | 不启动开发服务，不假装恢复了未配置的 HarmonyOS 运行器；人工 `./run.sh resume` 不属于该 Hook 来源 |
| 正常工作节点 | Agent 在有实质状态变化时更新 `progress.md`；仅在真实且可复用的失败后更新 `memory.md` | 不因一次无改动压缩而编造日志或经验 |

`SessionStart(compact)` 比 `PostCompact` 更适合恢复：二者都可在压缩后触发，但官方明确说明 SessionStart 的普通 stdout 会成为额外 developer context；PostCompact 的普通 stdout 会被忽略。

## 当前实现（2026-07-22）

旧实现让两个 Hook 调用公共运行器；公共运行器会执行完整 harness，而完整 harness 又会运行 Hook 回归测试，形成 `SessionStart -> status -> hook test -> PreCompact -> check` 的递归调用图，并可能越过 SessionStart 的 15 秒平台时限。

现在两个 Hook 都只做快速一致性检查：`harness-status.mjs --check-only` 校验功能注册表和当前焦点，`check-codex-hooks.mjs` 校验 Hook 配置。`SessionStart` 再输出完整的当前状态供 developer context 使用；完整 harness 只保留给人工 `./run.sh check` / `./run.sh status`。`scripts/test-codex-hooks.sh` 同时禁止 Hook 调用公共运行器，并要求两个 Hook 各自落在 8 秒内。

## 已生效配置

```json
{
  "hooks": {
    "PreCompact": [{
      "matcher": "manual|auto",
      "hooks": [{
        "type": "command",
        "command": "bash \"$(git rev-parse --show-toplevel)/.codex/hooks/deepsea-precompact.sh\"",
        "timeout": 10,
        "statusMessage": "保存 DeepSea 压缩前快照"
      }]
    }],
    "SessionStart": [{
      "matcher": "startup|compact",
      "hooks": [{
        "type": "command",
        "command": "bash \"$(git rev-parse --show-toplevel)/.codex/hooks/deepsea-recover.sh\"",
        "timeout": 15,
        "statusMessage": "恢复 DeepSea 工作状态"
      }]
    }]
  }
}
```

两个脚本都应从 stdin 读取 Hook JSON，使用其中的 `cwd` 定位 git 根目录，而不是假设 Codex 必定从仓库根目录启动。`deepsea-precompact.sh` 只创建被 `.gitignore` 忽略的机器快照；`deepsea-recover.sh` 执行 `./run.sh status` 而不是 `resume`，因为 `resume` 在 F-001 之前会故意尝试不存在的 `scripts/dev.sh` 并返回状态码 2。

## 不采用的方案

- 不修改全局 `~/.codex/hooks.json`：会影响其他项目，并与现有采集 Hook 混在一起。
- 不依赖 `PreCompact` 的 `continue: false` 来提醒 Agent 写文档：官方语义是停止压缩；它不是一个能派发“先补写再重试”的 Agent 回调。
- 不让 Hook 读取 transcript 后自行生成 `memory.md`：官方明确 transcript 格式不是稳定接口，且 shell Hook 缺少对产品判断、验证结果和失败可复用性的可靠理解。
- 第一版不加 `PreToolUse` 或 `Stop` 强制门禁：这些对所有编辑会产生额外摩擦，且官方说明工具拦截并不覆盖所有工具路径。待 F-001 有真实构建、测试与状态变化后，再决定是否增加“未更新 progress 则阻止结束”的窄门禁。

## 落地与验证

1. 已创建 `.codex/hooks.json`、两个脚本、行为测试与 `.codex/runtime/` 的 gitignore 条目。
2. 已用固定 JSON 输入运行 `scripts/test-codex-hooks.sh`，确认两个脚本只处理 DeepSea 根目录，快照内容包含 harness 校验、中文路径不被 Git 八进制转义，恢复输出包含实时状态。
3. 已在 Codex 中使用 `/hooks` 审核并信任项目级 Hook；未信任时 Codex 会跳过它们。
4. 已手动触发 `/compact`：压缩前创建快照，压缩后 developer context 出现 harness 状态。
5. 已观察到 `resume` 与 `compact` 路径注入恢复状态；全局采集 Hook 未被修改。
6. 当前焦点守卫已接入 `./run.sh check`：`progress.md` 声明的 `F-xxx` 必须存在于 `features.json`，恢复输出会显示该功能的注册表状态。
7. 2026-07-22：用三个 14 秒硬截止的真实 SessionStart 命令复测，耗时为 1169、1123、988 ms；递归调用被静态门禁与 Hook 行为测试共同防回归。

## 资料

- [Codex Hooks（官方）](https://developers.openai.com/codex/hooks/)
