# Open questions

1. Which exact HarmonyOS flagship model and OS/API version are the contest graphics-performance targets? The local `Pura 90` simulator is only the engineering target.
2. Which official ArkGraphics 3D APIs are available on that target?
3. Which reproducible profiling, log and screenshot-capture path should be wired into the F-002 Spike and future verification scripts?
4. After the first two P0 features, is a separate evaluator/QA agent worth adding, or are the feature registry and external acceptance checks sufficient?
5. Which feature-registry fields should become CI-enforced once a build pipeline exists (for example, verification evidence, dependency validity, or stale progress dates)?
