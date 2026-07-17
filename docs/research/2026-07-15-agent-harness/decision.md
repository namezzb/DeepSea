# Decision

Adopt the initial DeepSea long-running-agent harness now.

The harness keeps product knowledge in existing repository documents and adds only five recovery artifacts: `AGENTS.md`, `features.json`, `progress.md`, `memory.md`, and `run.sh`. Supporting scripts validate and render the harness state; project-local lifecycle Hooks save a deterministic pre-compaction snapshot and inject recovery context on startup and compaction. The manual `./run.sh resume` command remains a compatibility entrypoint rather than a SessionStart hook source. This is intentionally simpler than a planner/generator/evaluator multi-agent system because DeepSea has not yet proven a need for that complexity.

The Hook snapshot is evidence, not a second progress system: it never infers feature completion or writes `progress.md`／`memory.md`. `features.json` remains the machine source for the current feature status, while `progress.md` carries the concise, human-readable handoff.

The root `run.sh` does not fabricate a service command. Until the HarmonyOS bootstrap establishes a real development workflow, `./run.sh dev` and `./run.sh resume` explain that `scripts/dev.sh` is missing. This makes the absence of a runtime an explicit `F-001` task instead of hidden technical debt.

The first active item is `F-001`, followed by the Coral Garden Spike `F-002`. The Spike's device data determines the later ecology behavior budget; no numerical performance commitment is encoded before that verification.
