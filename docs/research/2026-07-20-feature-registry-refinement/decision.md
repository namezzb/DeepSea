# Decision

Adopt `features.json` schema v2 as DeepSea's single execution registry.

The registry contains 44 independently identifiable items across product features, technical enablers, Spikes, and release gates. `F-001` retains its verified engineering-baseline evidence. `F-002` retains the active historical ID but is narrowed to the next executable G0 ArkWeb target-device compatibility gate; the old broad meanings are split into new items and recorded in `legacyIdMap`.

Every item must state one dominant outcome, what it includes, what it explicitly excludes, which product sources authorize it, which verified items it depends on, and one or more concrete Given／When／Then acceptance scenarios. Shared product red lines and verification discipline are top-level Definition of Done rules.

The harness validates the machine contract without relying on a package-manager install. It checks schema version alignment, required semantic fields, stable ID and order uniqueness, supported enums, source-file existence, acceptance-scenario structure, dependency order, legacy mappings, and the rule that `verified` requires passed evidence and a check date.

This registry refines implementation planning; it does not replace the PRD, `CONTEXT.md`, accepted ADRs, detailed tests, or recorded runtime evidence.
