---
name: harmonyos-research
description: Researches HarmonyOS/鸿蒙 and ArkTS syntax, SDK APIs, DevEco/HDC tooling, official samples, advanced platform features, and strong open-source app implementations with version-bound evidence. Use when designing, implementing, comparing, or debugging HarmonyOS features, or when the user asks for 鸿蒙, HarmonyOS, Harmoney, ArkTS, ArkUI, ArkGraphics3D, HDC, ArkXTest, DevEco, API documentation, samples, or ecosystem research.
---

# HarmonyOS Research

## Goal

Answer from the strongest source available, keep HarmonyOS and OpenHarmony distinct, and turn uncertain documentation claims into compile or device-verification steps.

## Quick start

Set the project-local skill path first:

```bash
SKILL_ROOT="$(git rev-parse --show-toplevel)/.agents/skills/harmonyos-research"
```

1. Read the project's target/compatible SDK and `runtimeOS`; do not assume them from conversation.
2. Classify the question: ArkTS syntax, API, platform guide, tooling, official sample, open-source implementation, version change, or debugging.
3. Search in the order below and stop when evidence is sufficient:
   - current project and installed DevEco SDK declarations;
   - Huawei HarmonyOS official guides, API reference, release notes, Samples, and Codelabs;
   - OpenHarmony official docs/source for shared foundations;
   - high-quality community apps for implementation patterns only.
4. Cross-check material claims against a second lane when they affect architecture, compatibility, permissions, or performance.
5. State what was verified by source, compilation, simulator, or physical device. Never collapse those levels.

## Required actions

- Run `"$SKILL_ROOT/scripts/project-context.sh"` before version-sensitive research.
- For a symbol or Kit, run `"$SKILL_ROOT/scripts/search-sdk.sh" --lane <lane> '<symbol>'` before web search. Use a narrow lane and concrete symbol; avoid generic all-SDK queries such as `Scene` or `Animation`.
- Prefer the read-only Gitee MCP tools `search_open_source_repositories`, `search_files_by_content`, `get_file_content`, `list_releases`, and `compare_branches_tags` when available.
- If Gitee MCP is unavailable, use this order: Gitee HTTPS shallow clone into `mktemp` → official GitHub mirror → official-domain web search → report the source as inaccessible. Never stall indefinitely.
- Use Huawei official domains for HarmonyOS-only behavior. Use OpenHarmony repositories only with an explicit compatibility caveat.
- Reject Android HMS results containing Android Studio, Gradle, APK, Java/Kotlin SDK, or legacy FA unless the question explicitly asks for them.
- Clone large samples into a temporary directory; do not add them to the project unless asked.
- Read original files and documentation pages. Search snippets are discovery leads, not evidence.

## Source and quality rules

- Treat installed `.d.ts`/`.d.ets` declarations as the compile-time truth for the installed SDK, including `@since`, `@syscap`, deprecation, and Kit membership.
- Do not infer HarmonyOS availability solely from an OpenHarmony document or repository.
- Do not infer runtime support solely from successful compilation.
- Rank open-source apps by relevant modern ArkTS code, Stage model, version fit, license, maintenance, tests, and reproducibility; stars alone are not quality evidence.
- Spend at most two search rounds on community apps. It is correct to report “no qualifying implementation found”; never lower the bar to fill a quota.
- Record the branch/tag and checked date for repository evidence.
- Never expose signing material, access tokens, local credentials, or private configuration while inspecting projects or samples.

## Output contract

Lead with the answer, then include only the necessary sections:

- **Version scope:** project target/compatible API and researched source version.
- **Evidence:** local SDK, Huawei official, OpenHarmony official, or community; link or local path each material claim.
- **Evidence matrix:** declaration / Huawei guide / official sample / compile / simulator / physical device, each marked verified, unverified, or not applicable.
- **Recommendation:** what fits this project and what does not.
- **Verification:** smallest compile, simulator, HDC, ArkXTest, or physical-device check needed next.
- **Uncertainty:** unresolved HarmonyOS/OpenHarmony or version boundary.

For source routes, repository allowlists, evaluation criteria, and examples, read [REFERENCE.md](REFERENCE.md).

After changing this skill or its scripts, run `"$SKILL_ROOT/scripts/test-skill.sh"`.
