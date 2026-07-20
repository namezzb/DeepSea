# Conclusion

DeepSea should keep one machine-readable execution registry, but every entry must declare whether it is a user feature, technical enabler, Spike, or release gate. The old 14-item list was too coarse because it mixed these meanings and bundled multiple independently decidable outcomes into single statuses.

## Recommendation

Use `features.json` schema v2 with:

- an independent `features.schema.json`;
- typed work items: `product_feature`, `technical_enabler`, `spike`, and `release_gate`;
- one dominant, independently verifiable outcome per item;
- explicit `description`, `scope`, `outOfScope`, `sourceRefs`, `dependsOn`, `priority`, and `order`;
- `acceptanceScenarios` expressed as structured `given` / `when` / `then` examples;
- `verification` kept separate from the requirement and backed by real evidence;
- a top-level Definition of Done for shared product red lines and evidence discipline;
- a `legacyIdMap` so the old backlog can be traced after splitting.

## Why

The old `F-002` was not one feature: it contained ArkWeb compatibility, a representative visual slice, sustained performance, ecology behavior, and asset compliance. Each part can fail or change direction independently, so each needs its own item and status. Likewise, the four ecology zones have separate content, visual claims, performance costs, and review outcomes and therefore cannot share one status.

A coherent small behavior should remain one feature with several acceptance scenarios. For example, observation-card dismissal rules do not need separate feature IDs, while direct selection, the observation card, scientific expansion, and contextual Q&A do because each delivers a separately observable outcome and has different dependencies.

## Product-specific boundaries confirmed by the user

- The registry includes product and technical work but exposes their kind.
- Product work is split by independently verifiable vertical outcome, not UI／backend／renderer layers.
- Each item has a full description, explicit scope boundary, source traceability, and structured acceptance scenarios.
- v1 offline contextual Q&A supports free text and one or two same-object follow-ups; fixed suggestions or prewritten answers are not a substitute.
- Each ecology zone includes one visual claim, all four ecological behavior layers, at least one selectable hero organism, at least one selectable group or environmental phenomenon, and the complete observation-information path.
- Ecology visuals require both target-device evidence and user visual approval before `verified`.

## Pitfalls and non-recommendations

- Do not turn implementation layers such as UI, storage, and renderer code into separate product features when none has standalone user value.
- Do not hide several differently prioritized outcomes inside a long acceptance list.
- Do not repeat all product red lines inside every feature; keep shared rules in the Definition of Done and retain item-specific observable scenarios.
- Do not mutate a requirement to match existing code or mark a visual feature verified from desktop FPS, build success, or placeholder screenshots.
- Do not make every tiny rule a feature ID; keep same-priority rules that belong to one coherent outcome as acceptance scenarios.

## Verification steps

1. Parse both JSON files.
2. Run the repository harness validator for required fields, source paths, IDs, order, dependencies, acceptance scenarios, and verification invariants.
3. Run the controlled harness regression tests.
4. Confirm `progress.md` points to an active registry item.
5. Review the dependency-ready first item and legacy ID mapping.
