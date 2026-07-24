# Decision

Adopt a local llama.cpp N-API adapter for the F-050 feasibility gate.

## Chosen route

- Keep `domain` and `application` pure ArkTS; the adapter lives under `contextualqa/infrastructure/inference/napi`, while `knowledge` only supplies reviewed object facts and provenance.
- Package the model as a rawfile for the internal spike, but do not commit the 491 MB binary.
- Obtain `RawFileDescriptor` in ArkTS and use native asynchronous `pread`/`write` to copy exactly its `[offset, offset + length)` span into `context.filesDir`.
- Load that app-private path with `llama_model_load_from_file`; format the supplied conversation with the model's own chat template and return actual generated text through a Promise.
- Keep one bounded llama.cpp KV context only while the same app-private model and an exact token-prefix conversation continue. Every request is still fully re-templated and re-tokenized; a prefix mismatch frees the context and starts cleanly. This makes an actual follow-up conversation viable rather than repeatedly decoding its entire history.
- Bound the feasibility invocation to eight context messages and 192 generated tokens. These are test safety bounds, not a performance target or a release budget.

## Why not the other available routes

- The target device's `DataAugmentation.LocalChatModel` and `AI.CANN.LLMEngine` capability probes are false.
- Current public `NaturalLanguageKit` is useful for segmentation but has no text-generation answer API.
- `AI.GenerateAI.LLM` reports true on the device but has no ordinary app-callable declaration in the installed API 24 SDK; it cannot be treated as the product engine.

## Rollback boundary

If the physical-device generation test fails because the model cannot load, cannot finish bounded generation, or does not keep the observed object context, record the exact observed failure under AC-02. Do not replace it with canned answers or broaden the product into online chat.
