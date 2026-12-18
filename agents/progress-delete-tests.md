# Session Progress Log — Delete-path tests

## Current State

**Last Updated:** 2026-12-18 02:30
**Session ID:** pi-main (orchestrator) + `alpha` (implementer) on the coms-net hub
**Active Feature:** Prove the delete path with tests — pure rules in `OffloadKit`, Swift Testing suite, `--selftest` on a temp folder

## Status

### What's Done

- [x] BAMA skill survey: `test-mac-app` (three levels: unit tests, `--selftest`, debug bridge) is the fit for this task
- [x] Progress file created from `agents/progress.example.md`
- [x] Alpha acknowledged the session (available, skills loaded)
- [x] **M1 accepted (pi-main reviewed, 2026-12-18)** — `OffloadKit` target (`Sources/OffloadKit/OffloadKit.swift`, Foundation only) + `Package.swift` wiring; `DeviceSource`, `WizardModel`, `MockEngine` call the pure rules. `swift build` green; `ImageCaptureCore` still only in `DeviceSource.swift`; no Photos import; behavior preserved (selection, folder URL, skip-existing, Q28 verify, Q32 classify).
- [x] **M2 accepted (pi-main, 2026-12-18)** — `Tests/OffloadKitTests/OffloadKitTests.swift`: 16 Swift Testing tests (8 verify, 4 classify, 1 skip-existing, 2 selection, 1 folder URL), real temp files per test, fixed UTC calendar. 16/16 pass.
- [x] **M2.1 accepted** — `scripts/test.sh`: wraps `swift test`; on a CLT-only toolchain adds `-Xswiftc -F` and linker rpaths for `Testing.framework` and `lib_TestingInterop.dylib`; plain `swift test` on a full Xcode install.
- [x] **M3 accepted** — `Sources/Offload/SelfTest.swift` + `--selftest` entry in `OffloadApp.init()`: headless temp-folder self-test, 12 checks (real byte sizes), exit 0/1; no window, no temp leftover. Failing path proven by a temporary sabotage (exit 1, 3 checks failed), then restored.
- [x] **M4 accepted** — README dev commands (`sh scripts/test.sh`, `swift run Offload --selftest`) and `OffloadKit` architecture bullet.

### What's In Progress

- Nothing. Epic complete and verified by pi-main.
  - Blockers: none

### What's Next

1. User runs the suite and the self-test locally; install the 5 BAMA skills if wanted.
2. Optional follow-ups from the BAMA ideas: `build-and-verify` snapshots, style pass, architecture split, performance measurement.

## Blockers / Risks

- [x] `ImageCaptureCore` confined to `DeviceSource.swift` — verified by grep; `OffloadKit` and `SelfTest` import Foundation (+ OffloadKit) only.
- [x] No Photos import — verified (`import PhotosExportCore` is the SPM product only).
- [x] Behavior drift — demo/mock data and user-visible strings unchanged; `MockEngine`/`WizardModel` edits are `import OffloadKit` only; `DeviceSource` logic moved verbatim into `OffloadKit` and re-verified.
- [x] Plain `swift test` on this CLT-only machine fails with `no such module 'Testing'` — documented; `sh scripts/test.sh` is the path here.
- [ ] Pre-existing Q28 edge (not changed): a missing folder file reads size 0, so a hypothetical 0-byte phone file would match `0 == 0`. Real photos are non-empty; add a `> 0` guard only if a real file type can be 0 bytes.
- [ ] Linker warning from the CLT `Testing.framework` (built for macOS 14, package targets macOS 13) — cosmetic; tests run.

## Decisions Made

- **Epic scope — one epic, 4 milestones**: extract pure delete and selection rules into `OffloadKit`, test them with Swift Testing, add a temp-folder `--selftest`, then verify.
- **Why `OffloadKit`**: `DeviceSource` holds ImageCaptureCore types and cannot be imported by tests; pure rules have no framework dependency and are fast to test.
- **Why `--selftest`**: unit tests prove pure rules; the self-test proves the same rules against real files on disk (fresh byte sizes) with an exit-code signal.
- **Toolchain workaround — `scripts/test.sh`**: plain `swift test` cannot find `Testing` on this CLT-only install (Swift 6.3.3, no Xcode). Options: install Xcode (user action), wrapper script with `-Xswiftc -F` + linker rpaths (chosen), manifest `unsafeFlags` (rejected).
- **Q28 semantics preserved**: exact name in the current phone list, exactly one match, equal fresh folder byte size; copy-time references are never reused.

## Files Modified This Session

- `Package.swift` — `OffloadKit` library target; app depends on it; `OffloadKitTests` test target
- `Sources/OffloadKit/OffloadKit.swift` (new) — pure rules: `MediaKind`, `CatalogItem`, `DeviceSelection`, `SelectionRules`, `CopiedFile`, `NotDeletedFile`, `DeleteVerification`, `DeleteOutcome`, `DeleteRules`, `FileSize`
- `Sources/Offload/DeviceSource.swift` — uses `OffloadKit` rules; ImageCaptureCore import stays here
- `Sources/Offload/WizardModel.swift`, `Sources/Offload/MockEngine.swift` — `import OffloadKit` only
- `Sources/Offload/OffloadApp.swift` — `--selftest` entry before activation
- `Sources/Offload/SelfTest.swift` (new) — 12-check temp-folder self-test
- `Tests/OffloadKitTests/OffloadKitTests.swift` (new) — 16 Swift Testing tests
- `scripts/test.sh` (new) — test runner wrapper (CLT framework flags + arg passthrough)
- `README.md` — development commands rows + `OffloadKit` architecture bullet
- `agents/progress-delete-tests.md` (new) — this progress file

## Evidence of Completion

- [x] Tests pass: `sh scripts/test.sh` → `✔ Test run with 16 tests in 0 suites passed`, exit 0 (pi-main, 2026-12-18)
- [x] Build clean: `swift build` → `ok (build complete)`, exit 0
- [x] Self-test: `.build/Offload.app/Contents/MacOS/Offload --selftest` → `selftest: 12 passed, 0 failed`, exit 0; no process or temp dir left
- [x] Failing path: temporary Q28 sabotage → exit 1 (`9 passed, 3 failed`); source restored (`cmp` identical)
- [x] Manual verification: `sh scripts/make-app.sh` → bundle ready; `ImageCaptureCore` grep → only `Sources/Offload/DeviceSource.swift`; no `import Photos`

## Notes for Next Session

- Decisions for the delete path: `agents/wizard-skeleton-grilling.md` Q28–Q34; full log `agents/progress-deletion.md`.
- Alpha standing rules: skills first (`write-swift`, `swiftui-expert-skill`, ponytail); no commit; `swift build` is the ground truth; report per milestone and stop.
- Placeholder discipline: no Photos import; ImageCaptureCore only in `DeviceSource.swift`; mock modes stay byte-for-byte.
- Tests live in `OffloadKitTests` (Foundation + OffloadKit + Testing only); add new pure rules there. UI-level checks are not covered yet.
