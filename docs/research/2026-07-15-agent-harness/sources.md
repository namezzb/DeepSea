# Sources

- [OpenAI — Harness engineering: leveraging Codex in an agent-first world](https://openai.com/index/harness-engineering/) — checked 2026-07-15. Supports short `AGENTS.md`, repository-local knowledge, progressive disclosure, versioned plans, and mechanically enforced invariants.
- [Anthropic — Effective harnesses for long-running agents](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents) — checked 2026-07-15. Supports initializer/coding separation, JSON feature checks, incremental work, structured progress, startup scripts, and baseline end-to-end validation.
- [AGENTS.md](https://agents.md/) — checked 2026-07-15. Supports the portable `AGENTS.md` convention and its common instruction sections.
- [Codex Hooks](https://developers.openai.com/codex/hooks/) — checked 2026-07-15 with local `codex-cli 0.144.3`. Supports project-local lifecycle hooks, trust review, `PreCompact`/`PostCompact`, and `SessionStart` recovery context.

These sources describe general harness patterns. DeepSea's exact filenames, product-document links, and no-fake-runtime rule are project-specific decisions documented in `decision.md`.
