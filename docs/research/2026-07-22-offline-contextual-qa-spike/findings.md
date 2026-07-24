# Conclusion

F-050 has a viable execution route: a bundled, auditable GGUF model is copied from the HAP rawfile span to the application's `filesDir`, then a signed N-API adapter calls llama.cpp on a background worker. This route is independent of the device's unavailable `LocalChatModel` and CANN LLM services.

The real-device functional proof now passes: the target phone generated three bounded Chinese turns from the packaged model, retained the actual preceding replies in the growing prompt, and recorded timing/RSS. It is not yet an AC-01 pass because a complete run with WLAN and mobile data off has not yet passed. The runner now records and validates those data paths before and after the test instead of relying on an oral witness.

## Version scope

- DeepSea: target API 24, compatible API 23, ETS SDK 6.1.1.125.
- Target hardware: HUAWEI Mate 60 Pro (ALN-AL00), HarmonyOS 6.1 / API 23.
- Native engine: llama.cpp submodule `e8e6c7af2456fd50bb62f7a2bbd642e6fb14ae77`.
- Candidate artifact: Qwen Qwen2.5-0.5B-Instruct-GGUF `qwen2.5-0.5b-instruct-q4_k_m.gguf`, 491400032 bytes, SHA-256 recorded in `model-artifact.json`.

## Evidence matrix

| Declaration | Huawei guide | Official model/source | Compile | Simulator | Physical device |
| --- | --- | --- | --- | --- | --- |
| RawFileDescriptor: verified | build-profile externalNativeOptions: verified | llama.cpp/Qwen: verified | native HAP: verified | N/A | N-API load and three-turn generation: verified; physical offline condition: pending |

## Latest physical-device evidence, network state unproven

- `20260722-235411-feature-F-050`: the signed rawfile was first copied exactly once (`491400032` bytes, `2813 ms`, `reused=false`) into the application's private files directory.
- `20260723-005227-feature-F-050`: Mate 60 Pro complete feature run passed (`Hypium 9/9`, `ArkXTest 11/11`). The three generated turns used 2/4/6 messages and 260/331/370 prompt tokens; only the first turn loaded the model (`3737 ms`). Their end-to-end native timings were `112419/24739/78801 ms`; RSS stabilized around `947 MB` during the complete scene/UI run.
- The context adapter reuses a llama.cpp KV prefix only after exact full-prompt token-prefix validation. This removed repeated full-history prefill without accepting a different object or an altered conversation as the same session.
- `20260723-011232-feature-F-050`: the new pretest network gate correctly rejected the still-online target before deployment, preserving the `wlan0`/`rmnet0` IPv4 and IPv6-route snapshot as negative evidence. A passing run requires matching clean pretest and posttest snapshots.
- The signed HAP declares no `ohos.permission.INTERNET`; its native CMake contract forces both `LLAMA_BUILD_SERVER` and `LLAMA_CURL` off. This static boundary is regression-tested, but it does not replace the physical-device network-state proof.

## What is intentionally not claimed

- `NaturalLanguageKit` segmentation is not LLM answer generation.
- `GenerateAI.LLM=true` capability probing is not an app-callable public generation API.
- A successful native bridge import is not a successful model load, answer, follow-up, or offline proof.

## Verification path

1. Download the exact pinned GGUF and verify its SHA-256 before the build copies it into the rawfile package.
2. Invoke `resourceManager.getRawFd`, call `copyRawFile`, and close the resource only after the native Promise resolves.
3. With WLAN and mobile data disabled but USB HDC retained, let the runner capture a clean pretest network snapshot; submit a free-text Chinese question about `species.carcharhinus-perezi` (a stable acceptance input is allowed, but no prewritten answer is), append each actual model response to the next message list, and ask two follow-ups. The posttest snapshot must remain clean.
4. Record the generated strings, prompt/generated token counts, elapsed milliseconds, RSS before/after, model-copy result, and any real error.
5. Only then mark AC-01 verified; otherwise preserve the real failing boundary and use AC-02 rather than a fake response.
