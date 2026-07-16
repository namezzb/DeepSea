# HarmonyOS Research Reference

## Source routes

### 1. Project and installed SDK

Use these first for exact symbols and version gates:

- Project `build-profile.json5`, `module.json5`, `oh-package.json5` and lockfiles.
- `$DEVECO_APP/Contents/sdk/default/openharmony/ets/api/`
- `$DEVECO_APP/Contents/sdk/default/openharmony/ets/kits/`
- `$DEVECO_APP/Contents/sdk/default/hms/ets/api/`
- `$DEVECO_APP/Contents/sdk/default/hms/ets/kits/`
- `$DEVECO_APP/Contents/sdk/default/openharmony/native/`
- `$DEVECO_APP/Contents/sdk/default/openharmony/toolchains/hdc help verbose`

Declarations prove the installed SDK's compile-time surface, not device behavior.

Keep version statements separate:

- `@since N` is an API level on that declaration.
- A Sample's HarmonyOS/API level is that Sample's project baseline.
- A project compatible API above `N` makes the declaration compile-eligible, not runtime-verified.
- `@syscap` still requires the target device/system capability and a runtime check when material.

### 2. Huawei HarmonyOS official

Prefer direct pages under:

- `https://developer.huawei.com/consumer/cn/doc/`
- `https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/`
- `https://developer.huawei.com/consumer/cn/doc/harmonyos-references/`
- `https://developer.huawei.com/consumer/cn/hmos/overview/`
- `https://gitee.com/harmonyos_samples`
- `https://gitee.com/harmonyos_codelabs`

Use these for HarmonyOS-exclusive Kits, permissions, lifecycle guidance, advanced system features, compatibility notes, and supported-device constraints.

Huawei's domain also contains Android HMS Core, Java, old FA-model, and historical Beta content. Treat pages mentioning Android Studio, Gradle, APK, Java/Kotlin SDK, or EMUI as a different stack unless explicitly requested. Domain ownership alone does not establish HarmonyOS ArkTS relevance.

### 3. OpenHarmony official

Useful official repositories include:

- `https://gitee.com/openharmony/docs`
- `https://gitee.com/openharmony/applications_app_samples`
- `https://gitee.com/openharmony/developtools_hdc`
- `https://github.com/openharmony/docs`
- `https://github.com/openharmony/developtools_hdc_standard`

Use them to understand shared foundations such as HDC, ArkUI, ArkXTest, package tooling, system architecture, and implementation details. Label all transfer to HarmonyOS as an inference until checked against the installed HarmonyOS SDK or device.

### 4. Community implementations

Use community repositories only after official lanes. Require most of:

- modern ArkTS and Stage model rather than legacy Java/FA examples;
- declared HarmonyOS/SDK and DevEco version;
- relevant feature code rather than a screenshot-only demo;
- compatible open-source license;
- recent maintenance or a stable tagged release;
- build instructions, assets provenance, and meaningful issue history;
- tests or reproducible simulator/device instructions.

Reject repositories that mix Android HMS code with HarmonyOS without a clear boundary, omit their license, hide core code, or cannot identify their API baseline.

Search community implementations for at most two rounds. If no repository passes the rubric, say so and use the best official Sample as the implementation reference.

## Retrieval degradation

Use this exact fallback order for repository evidence:

1. Read-only Gitee MCP content search and file retrieval.
2. Shallow HTTPS clone of the exact Gitee repository into a `mktemp` directory.
3. Official GitHub mirror at a recorded branch/tag/commit.
4. Restricted web search on the official organization/domain.
5. Report that the original source could not be read; do not promote a snippet to evidence.

For JavaScript-rendered Huawei pages, use an available browser tool to open the original page. If it still cannot be read, combine the installed declaration and official Sample, label the guide unverified, and do not bypass authentication or anti-automation controls.

## Query recipes

### ArkTS syntax

1. Search project compiler errors and installed SDK/build tools.
2. Search Huawei's ArkTS language guide and migration/cookbook pages.
3. Use OpenHarmony compiler/docs only for shared language mechanics.
4. Validate with the project's real Hvigor build.

### HarmonyOS API or Kit

1. Run the skill's `search-sdk.sh` with a narrow lane such as `graphics3d`, `openharmony-kits`, or `hms`.
2. Capture `@since`, `@syscap`, deprecated annotations, parameter and return types.
3. Open the matching Huawei API Reference and development guide.
4. Search HarmonyOS Samples/Codelabs for a complete use site.
5. Compile a minimal isolated Spike; use a physical device when hardware or system-service behavior matters.

### HDC, ArkXTest, and tooling

1. Read the installed tool's `help` output.
2. Check the current OpenHarmony tool guide/source and its branch or release.
3. Execute the command against the configured simulator/device.
4. Preserve command output in the project's test evidence when it supports a completion claim.

### Strong open-source app patterns

1. Search Gitee and GitHub by capability and concrete API symbol, not only “HarmonyOS app”. Stop after two search rounds.
2. Shortlist no more than five repositories.
3. Compare SDK version, architecture, license, activity, testability, and relevant files.
4. Inspect or temporarily clone the top one or two.
5. Extract the pattern and constraints; do not copy a whole architecture blindly.

## Evidence labels

Use these labels consistently:

- `local-sdk`: installed declaration or tool output.
- `harmonyos-official`: Huawei guide, API reference, release note, Sample, or Codelab.
- `openharmony-official`: OpenHarmony documentation or source.
- `community`: third-party repository, article, issue, or discussion.
- `observed`: local compile, simulator, or physical-device result.
- `inference`: conclusion derived across sources but not directly guaranteed.

## Minimum comparison table

When evaluating implementations, use:

| Candidate | Source class | SDK/version | Relevant implementation | License | Maintenance | Build/device evidence | Fit |
| --- | --- | --- | --- | --- | --- | --- | --- |

Run `"$SKILL_ROOT/scripts/repo-facts.sh" <temporary-clone>` for each shortlisted repository before comparison.

## Required evidence matrix

| Declaration | Huawei guide | Official sample | Compile | Simulator | Physical device |
| --- | --- | --- | --- | --- | --- |
| verified/unverified/N/A | verified/unverified/N/A | verified/unverified/N/A | verified/unverified/N/A | verified/unverified/N/A | verified/unverified/N/A |

## Common failure modes

- A search result points to a HarmonyOS NEXT Beta page while the project targets a later API.
- An OpenHarmony `@since` value is treated as a HarmonyOS product-version guarantee.
- A `.d.ts` symbol compiles but the target device lacks the required system capability.
- An “official-looking” Gitee repository is a personal fork rather than `harmonyos_samples`, `harmonyos_codelabs`, or `openharmony`.
- A high-star repository is legacy FA/Java, Android HMS, unlicensed, or unrelated to the requested feature.
- A dynamic Huawei documentation page is summarized from its search snippet without opening the original page.
