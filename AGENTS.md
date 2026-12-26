# Offload

Offload is a macOS SwiftUI wizard that copies photos from an iPhone over USB into a folder on the Mac, then optionally deletes the verified copies. The README covers install, usage, and environment modes.

## Working here

- Do what was asked, the simplest way that meets it. Experiments, new tooling, and paid runs nobody asked for are proposals: say what they cost and what decision their result would change, and wait. If the work grows well past what you first expected, stop and tell the user: what you expected, where it is now, and a smaller way to finish.
- When you are repeating something the project has done before, reversing an earlier decision, or changing code whose purpose is not clear, look at its history (`git log -- <path>`, `git log -S<symbol>`, `git blame`) and open the commits that explain it. Wizard and delete-path decisions are in `agents/wizard-skeleton-grilling.md` (Q1–Q34) and `agents/progress-*.md`; read the relevant ones before changing behavior.
- The checks below are the minimum for what you touched. Run them again after any merge, rebase, or conflict resolution.
- Commit small: one change per commit, each passing its checks. The subject says what changed, and the trap if there was one, in words a search would find. Unless the diff says it, the body gives the why, what you ruled out, what you ran (with numbers), and what you did not test.
- Leave each fixed bug's reproduction behind as a test or a script (`Tests/OffloadKitTests`, `--selftest`, `scripts/snap.sh`).
- A step that is hard to reverse (delete path, permissions, file layout) or several sessions long: design it in `docs/<topic>/` first. Judge each step on its own, not by the riskiest part of the project. Measure with the checks below or existing tools before writing new ones. Have a fresh session review the work (the design first, when that could save rework), and ask what to cut or do more simply, not only what is missing.
- Code and the running system outrank this file and every doc. When they disagree, fix the file in the same commit. When the project's code breaks unnoticed, add a rule here, with a check if one can be written; tooling built for one task does not get rules. Delete rules whose code is gone.
- Implementers on a coms-peer team: do NOT commit; report per the briefing protocol and wait for review.
- `swift build` is the ground truth. If LSP reports stale "Cannot find type" ghosts on a fresh file, mark the false positive once and move on. Batch edits before running `swift build` (one build per edit-batch).
- Platform facts and debugging recipes live in `agents/progress.md` — read them before re-deriving (ImageCaptureCore / PhotoKit / TCC behavior).

## Map

- `README.md`: install steps, quickstart, environment gates, troubleshooting, architecture summary.
- `Package.swift`: targets `OffloadKit` (pure rules), `Offload` (executable app), `OffloadKitTests`; macOS 13, Swift 6 tools, language mode v5; depends on `PhotosExportCore` from `MaksimZinovev/PhotosExport`.
- `Sources/Offload/OffloadApp.swift`: app entry; `--selftest` short-circuit; app-owned model; resizable window (min 760×560); `Wizard` menu commands (Back ⌘[, Continue ⌘], Export More ⇧⌘], Refresh ⌘R, Export ⌘E); snapshot start.
- `Sources/Offload/WizardShell.swift`: 5-step chrome — left panel (Connected devices, Overview, Selected, Status), step header with pips, footer (Back, Clear selection, Continue, Quit, Export more), build stamp.
- `Sources/Offload/WizardModel.swift`: observable state machine — steps, gates, selection, export/delete state, demo fiction, env gates, snapshot step setup.
- `Sources/Offload/DeviceSource.swift`: the only ImageCaptureCore import — discovery, catalog snapshot, download, deletion call site.
- `Sources/Offload/MockEngine.swift`: demo copy and deletion simulation; demo folder and pacing.
- `Sources/Offload/Screens/`: one view per step — `ConnectView`, `ScopeView`, `DestinationView`, `ExportProgressView`, `ConfirmView`.
- `Sources/OffloadKit/OffloadKit.swift`: Foundation-only rules — `MediaKind`, `CatalogItem`, `SelectionRules`, `CopiedFile`, `NotDeletedFile`, `DeleteRules`, `FileSize`.
- `Sources/Offload/SelfTest.swift`: headless `--selftest` checks on a temp folder (real file sizes).
- `Sources/Offload/Snapshot.swift`: env-gated snapshot mode (`OFFLOAD_SNAPSHOT_STEP` / `_APPEARANCE` / `_DIR`, optional `_SCENARIO` / `_SIZE`), ready file with window number.
- `Sources/Offload/Info.plist`: source bundle plist (key-free release metadata — stamped by `scripts/make-app.sh`).
- `Tests/OffloadKitTests/OffloadKitTests.swift`: Swift Testing suite for the OffloadKit rules.
- `scripts/make-app.sh`: build + assemble `.build/Offload.app`, icon from `assets/`, stamps version and commit. `--app-store` assembles a separate iPhone-only release candidate under `.build/app-store/`.
- `scripts/make-dmg.sh`: app → ad-hoc signed `dist/Offload-<version>.dmg` + `docs/dmg-readme.rtf`.
- `scripts/test.sh`: test runner; adds the framework/rpath flags a CommandLineTools-only toolchain needs for Swift Testing.
- `scripts/snap.sh`: builds the bundle and captures light/dark window snapshots of all 5 steps (default `/tmp/offload-shots`).
- `scripts/check.sh`: minimum automated checks (build, tests, import boundaries).
- `assets/`: icon PNG family and screenshots; `make-app.sh` maps icons by real pixel size.
- `docs/dmg-readme.rtf`: Read Me shown inside the DMG.
- `agents/`: session logs, grilling decisions (Q1–Q34), ADR-001, UX notes; history and reference, not rules.
- `.pi/skills/`: local project skills (gitignored) — `write-swift`, `swiftui-expert-skill`, `research-docs-grounding`, local BAMA design skills under `bama/`.
- `skills-lock.json`: locked skill source (`swiftui-pro`).

## Rules

### Skills and process

- **Skills first — non-negotiable.** Before writing or reviewing Swift/SwiftUI, read the matching skill: `write-swift` (`.pi/skills/write-swift/`), `swiftui-expert-skill` (`.pi/skills/swiftui-expert-skill/`), `research-docs-grounding` (`.pi/skills/research-docs-grounding/`, required after 2 failed attempts or repeated odd failures), and ponytail (`~/repos/ponytail/skills/ponytail.md` + `write-swift.md`). For UI/UX work, BAMA skills are copied locally at `.pi/skills/bama/` (`mac-design`, `ux-design`, `design-system`, `layout-grid`, `build-and-verify`). Check: manual — name the skill read before editing.
- **`swift build` is the ground truth.** LSP "Cannot find type" ghosts on fresh files are stale; mark the false positive once and rely on the build. Check: `swift build`.
- **Batch edits before one build** (one build per edit-batch). Check: manual.

### Source boundaries

- **No `import Photos` in this repo.** Photo-library access belongs to `PhotosExportCore`; direct Photos use breaks the single-engine boundary. Check: `sh scripts/check.sh`.
- **`ImageCaptureCore` imports only in `Sources/Offload/DeviceSource.swift`.** Everything else consumes `DeviceSnapshot` / `DeviceSource`; this keeps device code out of views and testable off-device. Check: `sh scripts/check.sh`.
- **`OffloadKit` imports Foundation only.** Tests cannot import the app target (it holds ImageCaptureCore types), so pure rules live in `OffloadKit` and stay framework-free. Check: `sh scripts/check.sh` + `sh scripts/test.sh`.

### Delete and selection safety

- **Delete verification is Q28: exact name in the current phone list, exactly one match, equal fresh folder byte size.** Copy-time sizes are not reused — `FileSize.at(_:)` reads the folder file fresh, and `CopiedFile.folderSize` is informational. Do not loosen or move this rule into views. Check: `sh scripts/test.sh` (verify tests) + bundle `--selftest`.
- **Delete result precedence is Q32.** Checked-out files first, then requested order; a `failReason` wins over the completion error description; canceled wins over a fail reason; failed falls back to the refused text. Check: `sh scripts/test.sh` (classify tests).
- **Selection rules live in `OffloadKit` and serve device, model, and mock.** `latest` picks newest-first by creation date with original indices; `years` keeps walk order; folder path is `<target>/YYYY/MM` zero-padded; skip-existing checks a same-name file in the destination folder. Check: `sh scripts/test.sh`.
- **`--selftest` runs headless on a temp folder and exits 0/1 before activation or any window.** It proves the same rules against real files on disk (fresh byte sizes). Check: `sh scripts/make-app.sh` then `.build/Offload.app/Contents/MacOS/Offload --selftest` (`selftest: 13 passed, 0 failed`).

### Device, demo, and snapshots

- **The GitHub edition reads environment gates at launch.** Unset or `OFFLOAD_DEVICE=real` → real iPhone; `OFFLOAD_DEVICE=off` → demo; `OFFLOAD_ENGINE=real` only together with `OFFLOAD_DEVICE=off` → Mac Photos-library engine; precedence device → engine → mock. The App Store edition always uses the iPhone path and excludes the Mac library engine, demo, snapshot mode, and app self-test. Check: `sh scripts/make-app.sh --app-store` + inspect the release binary and verify that the root `Package.resolved` is unchanged.
- **Mock/demo mode stays byte-for-byte.** Do not change mock data, fiction constants, pacing, copy/deletion event shapes, or visible demo behaviour unless the task asks; the demo is the snapshot and test path. Check: `sh scripts/snap.sh` vs baseline + manual `OFFLOAD_DEVICE=off`.
- **Snapshot mode is env-gated on all three of `OFFLOAD_SNAPSHOT_STEP`, `OFFLOAD_SNAPSHOT_APPEARANCE`, `OFFLOAD_SNAPSHOT_DIR`.** Normal launch is unchanged when any is unset. It forces the demo state, sets the appearance, lands on the requested step, and writes the window number to `<dir>/ready`; step 5 gets the demo completed copy so Delete is live. Every `OFFLOAD_SNAPSHOT_SCENARIO` × step combination must render without crashing (the `empty` and `scanning` scenarios clear the selection, so step 5 must not seed copied files from a 0 total). Snapshot mode fails loud: a set-but-invalid `_SIZE` / `_SCENARIO` or a failed `ready` write prints to stderr and exits non-zero, and `snap.sh` waits at least as long as the app's poll budget. Check: `sh scripts/snap.sh <out>` (10 PNGs) + normal launch starts at step 1.
- **Never fabricate real-device facts.** Counts, total size, and date range come from the loaded catalog (show "…" until the catalog completes; never invent missing values). In real-device mode the selected rows (photos, videos, total size, date range) come from the selected catalog items; demo values stay unchanged. A locked phone permits deletion (Q34), but Step 1's Continue requires connected and unlocked. Check: manual with a phone + `agents/progress.md` + `sh scripts/test.sh` (DeviceFacts tests).

### Build, packaging, release

- **`Sources/Offload/Info.plist` stays free of version/commit metadata.** `scripts/make-app.sh` stamps `CFBundleShortVersionString`, `CFBundleVersion`, and `OffloadCommitHash` into the built bundle plist; `make-dmg.sh` reads the bundle. Never add those keys to the source plist. Check: `grep -n "OffloadCommitHash\|CFBundleShortVersionString\|CFBundleVersion" Sources/Offload/Info.plist` (no output) + `sh scripts/make-app.sh`.
- **`scripts/test.sh` is the test command on a CommandLineTools-only toolchain; plain `swift test` fails there with `no such module 'Testing'`.** The script adds `-F`/rpath flags when `Testing.framework` is present; with full Xcode plain `swift test` also works. Check: `sh scripts/test.sh`.
- **Icon filenames lie about pixel sizes (and some files duplicate).** `make-app.sh` maps icons by actual pixel width from `sips`; add or replace icons by real pixel size, not filename. Check: `sh scripts/make-app.sh` + manual bundle icon.
- **Build identity stays visible in the app on every step** (`Offload <version> · <commit>` from the bundle; unbundled `swift run` shows `Offload · dev`). Check: any bundle snapshot or manual launch.

### UI

- **After any view, layout, or string change, capture light and dark snapshots of all 5 steps and look at them.** SwiftUI code that compiles can still render blank, clipped, or dimmed states; captures need the window to be key and Screen Recording permission for the shell. Check: `sh scripts/snap.sh /tmp/offload-shots/<name>` + open the PNGs.
- **One user-facing term for what is copied: "photos."** Step titles, body copy, buttons, checklist, and dialogs use it consistently (see `agents/GLOSSARY.md`). Check: manual — read the visible strings in snapshots.
- **Every action gate lives in `WizardModel` and is read by all entry points.** Footer buttons, the Wizard menu, and shortcuts all read `primaryEnabled`, `canGoBack`, and `deleteInProgress`; no entry point may rely on a view-local `.disabled(...)` as its only lock. Check: manual — during a deletion, try Back, Continue, Export More, and Refresh from the footer and the Wizard menu.

## Checks

| When you touch | Run |
|---|---|
| anything | `sh scripts/check.sh` (`swift build`, `sh scripts/test.sh`, `import` boundaries) |
| `Sources/OffloadKit/`, `Sources/Offload/SelfTest.swift`, delete or selection rules | `sh scripts/check.sh`, then `sh scripts/make-app.sh` and `.build/Offload.app/Contents/MacOS/Offload --selftest` |
| `Sources/Offload/Screens/`, `WizardShell.swift`, `OffloadApp.swift`, user-visible strings | `sh scripts/check.sh`, `sh scripts/snap.sh /tmp/offload-shots/<name>`, and look at all 10 PNGs |
| `Sources/Offload/DeviceSource.swift`, `WizardModel.swift` | `sh scripts/check.sh`, `sh scripts/snap.sh /tmp/offload-shots/<name>`; real-phone paths: manual test with a phone (say what was not tested) |
| `scripts/make-app.sh`, `scripts/make-dmg.sh`, `Sources/Offload/Info.plist`, `assets/` | `sh scripts/make-app.sh` + bundle `--selftest`; for the installer `sh scripts/make-dmg.sh` and verify the DMG mounts |
| `agents/`, `README.md`, `AGENTS.md` | verify every command and number against the code, then `sh scripts/check.sh` |
| before calling any change done | `git diff --check`; no `import Photos`; `ImageCaptureCore` only in `DeviceSource.swift`; state what you did not test |
