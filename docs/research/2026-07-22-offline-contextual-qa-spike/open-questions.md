# Open questions

- Resolved — Qwen2.5-0.5B Q4_K_M loads and completes three bounded Chinese turns in the target phone's app sandbox. Complete run `20260723-005227-feature-F-050` passed 11/11 UI tests without a native crash or OS kill.
- Resolved — first-copy evidence is `491400032` bytes in `2813 ms` (`reused=false`) on the target device; later runs safely reuse the app-private file.
- Resolved — exact-prefix KV reuse makes three-turn contextual QA fit the F-050 device deadline while retaining the actual prior replies in the full prompt.
- Resolved — EntryAbility stayed ready through the existing ArkWeb suite in `20260723-005227-feature-F-050`; no manual diagnostic restart occurred.
- Remaining AC-01 proof — after WLAN and mobile data are disabled, obtain one complete physical-device pass with clean runner-captured `wlan0`/`rmnet0` pretest and posttest snapshots. The adapter itself exposes no network fallback, but that is not a substitute for the required device-state evidence.
- What artifact-size and asset-audit policy will be accepted for a v1 release after this internal feasibility spike? This decision is outside F-050.
