# Conclusion

DeepSea should use a **small, repository-local recovery harness**, not a giant instruction prompt or a complex autonomous-agent framework. Context compaction alone does not preserve enough state for long-running coding: the next session needs a feature registry, current handoff, verified startup path, and accumulated lessons.

## Recommendation

Adopt the following initial layout:

| Artifact | Role | Update discipline |
| --- | --- | --- |
| `AGENTS.md` | Short map, workflow, non-negotiable product rules, and commands | Keep under roughly 100 lines; point to deeper documents rather than copying them |
| `features.json` | Machine-readable scope, dependencies, acceptance criteria, status, and verification evidence | Change status only with concrete verification evidence |
| `progress.md` | Current focus, verified baseline, blockers, and exact next action | Overwrite the short current block after substantive work; keep only a compact session log |
| `memory.md` | Durable lessons from real mistakes or test failures | Add only reusable lessons; never use as a chat transcript |
| `run.sh` | One entry point for validation, recovery context, and future development startup | Fail clearly when the real runtime does not yet exist |
| `.codex/hooks.json` | Deterministic snapshot before compaction and recovery context at session start | Never infer task completion or auto-write progress／memory |

`AGENTS.md` is deliberately used instead of `agent.md`: it is a Codex-compatible, ecosystem-recognized name. Its job is navigation, not encyclopedia content.

## Why this fits DeepSea

- The project already has a PRD, a canonical glossary, ADRs, research notes, and a prototype. They are the long-lived source of truth; a short agent guide should point to them.
- The repository has no HarmonyOS project or verified dev command yet. A run script must expose that fact rather than pretend a service started.
- The first technical risk is the target-device Coral Garden Spike. It is a bounded P0 feature with measurable evidence, which fits a feature-first long-running workflow.
- A separate memory file prevents a transient blocker from being mistakenly treated as a permanent convention.

## Pitfalls avoided

- Do not use a giant `AGENTS.md`; it crowds out the task and becomes stale.
- Do not let a feature move directly from planned to verified without evidence.
- Do not hard-code a speculative HarmonyOS build command before the bootstrap feature proves it.
- Do not turn `progress.md` into a full history or `memory.md` into a duplicate backlog.
- Do not add a multi-agent scheduler until one-agent incremental work and validation are proven useful.

## Verification

Run `./run.sh check` to validate required harness files, feature-registry structure, and that the `progress.md` current feature is registered. A trusted project Hook automatically injects the same recovery status at startup, resume, and compaction; run `./run.sh status` only when that output is missing or abnormal. `./run.sh resume` will additionally start the real dev runner once `F-001` adds an executable `scripts/dev.sh`.
