# Open questions

1. Which exact HarmonyOS device model and OS/API version are the contest and demo targets?
2. Which official ArkGraphics 3D APIs are available on that target, and what is the verified build/run command?
3. Does the initial HarmonyOS toolchain expose a simulator, target-device deployment command, logs, and screenshot capture that can be wired into `scripts/dev.sh` and future verification scripts?
4. After the first two P0 features, is a separate evaluator/QA agent worth adding, or are the feature registry and external acceptance checks sufficient?
5. Which feature-registry fields should become CI-enforced once a build pipeline exists (for example, verification evidence, dependency validity, or stale progress dates)?
