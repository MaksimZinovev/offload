# Session Progress Log — UI/UX pass (A + C)

## Current State

**Last Updated:** 2026-12-18 09:30
**Session ID:** pi-main (orchestrator) + `alpha` (implementer) on the coms-net hub
**Active Feature:** UI/UX pass A + C — snapshot baseline, one title per screen and wording, real states, native window and keys

## Status

### What's Done

- [x] Scope agreed with the user: tracks A (UX pass) + C (verification); ideas 1, 2, 5, 6. No tokens/restyle/Journal pilot (track B) in this pass.
- [x] Branch `ui/ux-pass` created from `main` (`b0443a7`)
- [x] BAMA design and verification skills copied locally (gitignored) to `.pi/skills/bama/`: `mac-design`, `ux-design`, `design-system`, `layout-grid`, `build-and-verify`
- [x] Progress file created from `agents/progress.example.md`
- [x] Alpha acknowledged the session (available, skills loaded); screenshot method confirmed (`screencapture -x -l <windowid>`)
- [x] Epic brief sent to Alpha (M1 first; stop and report after each milestone)
- [x] User confirmed: keep the build stamp always visible on every screen (move to left panel bottom, 10 pt or larger; About panel optional)
- [x] **M1 accepted (pi-main reviewed, 2026-12-18)** — snapshot harness + baseline, nothing visible changed:
  - `Sources/Offload/Snapshot.swift` (new, AppKit + Foundation; env-gated on all three `OFFLOAD_SNAPSHOT_STEP` / `_APPEARANCE` / `_DIR`; sets appearance; waits for visible key window; writes `<dir>/ready` with the window number)
  - `OffloadApp.swift` (+2: `Snapshot.start()`), `WizardModel.swift` (+28/-2: snapshot mode forces demo state, lands on the requested step; step 5 gets the demo completed copy), `WizardShell.swift` (+1: `.onAppear` fold default for direct snapshot steps)
  - `scripts/snap.sh` (new, executable, POSIX sh): builds bundle, captures 10 window-only PNGs (light/dark × steps 1–5) via `screencapture -x -l<windowid>`, cleans up
  - Baseline PNGs: `/tmp/offload-shots/baseline/{light,dark}-step{1..5}.png` (all 1744×1408). Pi-main viewed light-step1/5 and dark-step2: active windows, light vs dark correct, each step distinct; baseline shows the target issues (duplicated titles, idle progress bar on step 5, build stamp clipped under footer buttons)
  - Alpha evidence: `swift build` exit 0; `sh scripts/snap.sh /tmp/offload-shots/baseline` exit 0 (10 PNGs); `sh scripts/test.sh` 16/16; bundle `--selftest` 12/12; imports clean (ImageCaptureCore only in DeviceSource.swift; no Photos). Pi-main re-ran `swift build`, `sh scripts/test.sh` 16/16 and `sh scripts/snap.sh /tmp/offload-shots/verify-m1` (10 PNGs, no leftover process/temp dirs)
- [x] **AGENTS.md updated (dotplan, pi-main, commit `2e1fbf3`)** — `AGENTS.md` now: Working here, Map, Rules (reason + check), Checks table; added `CLAUDE.md` (`@AGENTS.md`) and `scripts/check.sh`; existing rules preserved (skills first, no-commit for implementers, build truth, batch edits, platform facts, source boundaries)
- [x] **M2 accepted (pi-main reviewed, 2026-12-18)** — one title per screen + wording glossary:
  - `agents/GLOSSARY.md` (new): Term | Means | Not — photo, video, export/copy, destination folder, delete, iPhone
  - Step titles: Connect iPhone / Select photos / Select destination / Export photos / Delete photos; checklist 4–5 aligned to "photos"
  - Duplicate body headings removed/replaced with one instruction per screen; Step 4 ready state gets "Copy the selected photos to the destination folder."; result line "N photos not copied" ("1 photo not copied" singular)
  - `DeviceSource` not-deleted reason "the photo is no longer on the phone" (fixture inputs in SelfTest/Tests aligned; behavior unchanged)
  - Verified: `sh scripts/check.sh` (16/16 + imports); bundle `--selftest` 12/12; `sh scripts/snap.sh /tmp/offload-shots/m2` 10 PNGs; pi-main viewed light step 2–5 and dark step 4: one header title, consistent wording, no clipping
- [x] **M3 accepted (pi-main reviewed, 2026-12-18)** — idea 5 real states:
  - `DeviceSnapshot.catalogReady` (set true in `deviceDidBecomeReady(withCompleteContentCatalog:)`, reset on camera add/remove/stop) + `catalogFailed` (non-lock session open error) — stops the scanning claim when the catalog cannot arrive; `itemCount` / `deviceItemCount` removed (counts key off `catalogReady` now, so a complete empty phone reads 0 not "…")
  - `WizardModel.isScanning` = real + connected + unlocked + catalog loading; demo never scanning; `applySnapshotScenario` supports `scanning` and `empty`
  - `WizardShell`: Overview shows a small spinner + "Scanning iPhone…" while scanning; footer shows disabled-Continue reasons (step 2 waiting/select, step 4 "Copy the photos to continue."); `ConnectView` adds the scanning state line; `ConfirmView` idle drops `ProgressView(value: 0)` (keeps "Deleted 0 of N")
  - `scripts/snap.sh`: 10 standard PNGs unchanged + `<out>/states/` 6 forced-state captures (scanning step1/2, empty selection step2; light + dark)
  - Verified: `sh scripts/check.sh` 16/16 + imports; `sh scripts/snap.sh /tmp/offload-shots/m3` exit 0 (10 + 6 PNGs); pi-main viewed light scanning step1/2, empty step2, step4, step5: all states render correctly, no clipping, no idle bar on step 5. Not tested: real-phone scanning/failed-session states (code-reviewed only; no phone attached).
- [x] **M4 accepted (pi-main reviewed, 2026-12-18)** — idea 6 native window and keys:
  - `OffloadApp`: owns `WizardModel` (created after `--selftest` exit; selftest still headless), window `.frame(minWidth: 760, minHeight: 560)` + `.defaultSize(760, 560)` + `.windowResizability(.contentMinSize)`; new `WizardCommands` (`CommandMenu("Wizard")`): Back ⌘[, Continue ⌘], Export More ⇧⌘], Refresh ⌘R, Export ⌘E; items always visible, disabled by model gates (`primaryEnabled` shared with footer)
  - `WizardShell`: build stamp moved from footer overlay (9 pt `.offset`) to left-panel bottom after `Spacer` at `.caption.monospaced()` (10 pt, secondary); footer overlay removed; footer button uses `model.primaryEnabled`
  - `Snapshot`: optional `OFFLOAD_SNAPSHOT_SIZE=WxH` (min 760×560) + forces content size on launch; `scripts/snap.sh` captures 10 standard + 8 states (incl. large 1000×700 step 2, light + dark), clears saved window-frame defaults at the end
  - Verified: `sh scripts/check.sh` 16/16 + imports; bundle `--selftest` 12/12; `sh scripts/snap.sh /tmp/offload-shots/m4` (18 PNGs); pi-main viewed light step1/step5, dark step1, large step2: stamp visible in panel on every step, footer clean, green zoom enabled, large layout sane; Alpha AX-verified resizing (set size 1000×700) and menu enable vectors across all steps + ⌘]/⌘[/⇧⌘] navigation. Not tested: real phone paths; modal-dialog shortcut behavior; VoiceOver menu labels.
- [x] **M5 accepted — final verification (pi-main, 2026-12-18)**
  - `sh scripts/check.sh` → build OK, 16/16 tests, imports OK
  - `sh scripts/make-app.sh` + bundle `--selftest` → `selftest: 12 passed, 0 failed`
  - `sh scripts/snap.sh /tmp/offload-shots/final` → 10 standard + 8 state PNGs; viewed final light step1 + step5: stamp `Offload 0.2.0 · 3bd8bc0` at panel bottom, footer clean, step 5 has no idle bar
  - `git diff --check` clean; `MockEngine.swift` and `OffloadKit` unchanged vs `b0443a7`; no Photos import; `ImageCaptureCore` only in `DeviceSource.swift`; normal launch alive after 2 s
  - README updated: dev commands for `check.sh` + `snap.sh`, troubleshooting scanning line; AGENTS map updated
- [x] **M4.1 accepted (pi-main reviewed, 2026-12-18)** — Refresh feedback fix (user-reported after testing):
  - `WizardModel`: `isRefreshing` + cancellable 700 ms task; `refreshDevices()` guards re-entry, sets the flag, still calls real `DeviceSource.refresh()` only in real mode; `resetForNewRun()` cancels/clears; snapshot scenario `refreshing`
  - `ConnectView`: button becomes "Refreshing…" + disabled; state line uses `isScanning || isRefreshing`; `WizardShell` Overview shows spinner + "Scanning iPhone…" while refreshing; `WizardCommands` Refresh disabled while refreshing
  - `OffloadApp`: added `idealWidth: 760, idealHeight: 560` so a fresh launch with no saved frame opens at 760×560 content (was 1000×700 with `.contentMinSize` alone)
  - `scripts/snap.sh`: adds `states/<appearance>-refreshing-step1.png` (10 states total)
  - Verified: `sh scripts/check.sh` 16/16 + imports; bundle `--selftest` 12/12; `sh scripts/snap.sh /tmp/offload-shots/m4.1` exit 0 (20 PNGs); pi-main viewed light/dark refreshing step1: spinner + Scanning line, disabled "Refreshing…" button, no clipping; Alpha AX-verified refresh transitions in demo and real mode + fresh launch 760×560 content. Not tested: phone re-scan with locked phone/failed session, mouse click on Refresh, VoiceOver names.
- [x] **M4.2 accepted (pi-main reviewed, 2026-12-18)** — preserve sidebar layout during Refresh/scanning (user-reported jump):
  - `WizardShell`: `overviewRows` no longer swaps to a single spinner line; normal rows stay visible during scanning/refreshing (demo constants / real “…” placeholders). `foldBlock` gains `busy` (Overview only): header row shows small spinner + “Scanning iPhone…” between title and chevron; fold button a11y label adds “, scanning iPhone” while busy. Header height and rows unchanged → Selected/Status do not move.
  - Verified: `sh scripts/check.sh` 16/16 + imports; bundle `--selftest` 12/12; `sh scripts/snap.sh /tmp/offload-shots/m4.2` exit 0 (20 PNGs); pi-main viewed light refreshing/scanning step1 + normal step1: rows stay, header indicator fits, Selected/Status at same y; Alpha confirmed Selected+Status crop pixel-identical between normal and refreshing in light and dark. Not tested: real-device `catalogReady == false` path, mouse click, VoiceOver read-aloud.
- [x] **PR #1 review fixes accepted (pi-main + Alpha, 2026-12-18)** — 7 comments addressed:
  - #1 delete lockout: `WizardModel.canGoBack` false while `deleteInProgress` (footer + Wizard menu Back share the gate)
  - #2 snapshot crash/hang: step 5 with empty/scanning guards `total > 0` before `simulatedCopiedFiles` (uses `[]`), bounded no-progress walk, `next()` step-2 gate `scopeTotal > 0`; stops at step 2, no crash
  - #3 refresh completion: `DeviceSnapshot.refreshing` + `DeviceSource` `refreshInFlight` (open result / removal / stop / catalog ready end it; 2 s fallback timer for no-camera browser scan); `WizardModel.isRefreshing` held by 700 ms minimum AND `!deviceRefreshing && !isScanning`; `resetForNewRun()` clears flags
  - #4 ready write: `Snapshot` catches write failure → `snapshot: could not write …` on stderr + exit 1
  - #5 env validation: any snapshot var triggers full validation (step, appearance, dir, scenario, size format/≥760×560); invalid → stderr + exit 1; no vars unchanged
  - #6 `scripts/snap.sh`: waits 24 s (app budget ~20.4 s), stops early if app exits, captures app stderr and prints it on failure
  - #7 `scripts/check.sh`: OffloadKit boundary scan now covers every file under `Sources/OffloadKit`
  - Verified: `sh scripts/check.sh` 16/16 + imports OK; bundle `--selftest` 12/12; `sh scripts/snap.sh /tmp/offload-shots/pr1-fixes` 10 + 10 PNGs; invalid `700x500`, `1000*700`, `1000xx700`, `bogus` scenario → exit 1 with `snapshot:` stderr; step 5 + empty/scanning → ready + alive; temp SwiftUI file in OffloadKit made check fail (then removed); demo Refresh AX shows ~700 ms. Not tested: real-phone reopen/fallback and menu Back during live deletion.

### What's In Progress

- Nothing. Epic complete (M1–M5 + M4.1/M4.2); branch `ui/ux-pass` pushed; PR #1 open at https://github.com/MaksimZinovev/offload/pull/1.
  - Blockers: none

### What's Next

1. Await user testing feedback on the M4.1/M4.2 build; track B (tokens/restyle/Journal pilot) remains out of scope.

## Blockers / Risks

- [ ] Risk: `screencapture -l` needs Screen Recording permission for the terminal; if missing, ask the user to grant it (System Settings > Privacy & Security > Screen & System Audio Recording) — never fall back to full-screen capture.
- [ ] Risk: snapshot mode must not change normal demo/real launch behaviour, mock data, or user-visible strings before M2.
- [ ] Risk: ImageCaptureCore must stay only in `DeviceSource.swift`; no Photos import; OffloadKit delete/q28 rules unchanged.
- [ ] Risk: screen must be awake for captures; use `caffeinate -u -t 2` in the script if needed.

## Decisions Made

- **Scope cut**: A + C only, ideas 1, 2, 5, 6. Track C covers the snapshot harness and verification (build, tests, selftest, mock unchanged); grid lint/probes and tokens are part of idea 7 (track B) and stay out for now.
- **Title/wording direction**: use "photos" as the one user-facing term (matches the README, the user's own UX notes, and the delete dialog); step titles and checklist align to it. Status checklist remains (its removal belongs to idea 4, not chosen).
- **Copy pass details (M2)**: header is the one title per screen; each screen keeps at most one instruction; singular "1 photo not copied"; `DeviceSource` `.fileMissing` reason now says "photo". Q26's "files" labels are superseded by `agents/GLOSSARY.md`.
- **Real-mode scanning (M3)**: counts key off `catalogReady`; `isScanning` excludes locked and failed sessions; removed `DeviceSnapshot.itemCount` / `WizardModel.deviceItemCount` (unused after the switch). Locked phone shows the unlock text, not scanning. Snapshot-only `scanning` forces the state and clears selection (real scanning has scope 0).
- **Continue reasons (M3)**: only Steps 2 and 4 need footer reasons; Step 1's body already states the reason, Step 4 hides Continue while running, other steps always enabled (except Step 5 footer inert while deleting).
- **Snapshot scale**: M1 baseline captured at 1744×1408 (2x); one M2 pass came out 872×704 (1x, display scale differed that run); later captures at 1744×1408. Not a code change; compare content, not pixel size across runs.
- **Build stamp**: moved from the footer overlay (9 pt, `.offset`) to the left-panel bottom at `.caption.monospaced()` (10 pt, secondary) — still visible on every screen; footer overlay removed (M4).
- **Window (M4)**: resizable with minimum 760×560 (`.contentMinSize`); default launch stays 760×560; saved frame persists for normal launches, snapshot mode forces size and snap.sh clears the saved-frame defaults.
- **Menu (M4)**: `CommandMenu("Wizard")` — Back ⌘[, Continue ⌘] (steps 1–4), Export More ⇧⌘] (step 5), Refresh ⌘R (step 1), Export ⌘E (step 4 ready); `WizardModel.primaryEnabled` shared by footer and menu; model owned by `OffloadApp` after `--selftest`.
- **Refresh feedback (M4.1/M4.2/PR #1)**: 700 ms minimum beat; real mode also waits for `DeviceSnapshot.refreshing` to clear and catalog enumeration to finish (`isScanning` false); no-camera browser restart has a 2 s fallback in `DeviceSource`; Overview rows stay visible and spinner + “Scanning iPhone…” live in the Overview fold header so Selected/Status never move.
- **Snapshot env (PR #1)**: any snapshot var set → validate all and exit 1 on bad input (never silently fall back); ready write failure also exits 1 on stderr; `snap.sh` shows app stderr on failure and waits longer than the app's poll budget.

## Files Modified This Session

- `agents/progress-ui-ux.md` — this progress file (new)
- `README.md` — dev commands rows for `check.sh`/`snap.sh`; scanning troubleshooting line (M5)
- `Sources/Offload/Snapshot.swift` — snapshot mode (new)
- `Sources/Offload/OffloadApp.swift` — `Snapshot.start()` after activation (M1); model owned by App, resizable window, `WizardCommands` menu (M4); ideal size 760×560 + Refresh menu gate (M4.1)
- `Sources/Offload/WizardModel.swift` — snapshot-mode state (M1/M3), scanning mirror (M3), `primaryEnabled` (M4), `isRefreshing` (M4.1)
- `Sources/Offload/WizardShell.swift` — `.onAppear` fold default (M1); titles/checklist (M2); scanning line + footer reasons (M3); `@ObservedObject`, build stamp in panel, footer gate (M4)
- `scripts/snap.sh` — light/dark snapshot script (new, M1); state captures + large window + saved-frame cleanup (M3/M4); refreshing state (M4.1)
- `scripts/check.sh` — build + tests + import boundary check (new, AGENTS.md)
- `AGENTS.md` — dotplan shape (Map, Rules, Checks)
- `CLAUDE.md` — `@AGENTS.md` (new)
- `agents/GLOSSARY.md` — UI terms (new, M2)
- `Sources/Offload/DeviceSource.swift` — `.fileMissing` reason says "photo" (M2); `catalogReady`/`catalogFailed`, dropped `itemCount` (M3)
- `Sources/Offload/Screens/*.swift` — copy pass (M2); scanning line in ConnectView, idle bar removed in ConfirmView (M3)
- `Sources/Offload/WizardModel.swift`, `WizardShell.swift`, `Snapshot.swift` — scanning mirror/scenarios, Overview scanning line, footer reasons (M3); `isRefreshing` (M4.1); Overview header indicator + stable rows (M4.2)
- `scripts/snap.sh` — state captures under `<out>/states/` (M3)
- `Sources/Offload/SelfTest.swift`, `Tests/OffloadKitTests/OffloadKitTests.swift` — fixture texts aligned to "photo" (M2)
- `.pi/skills/bama/*` — local-only BAMA skills (gitignored, not committed)

## Evidence of Completion

- [x] Tests pass: `sh scripts/check.sh` (16/16 + imports) — pi-main, 2026-12-18
- [x] Build clean: `swift build` — M5 final
- [x] Self-test: bundle `--selftest` (12/12) — M5 final
- [x] Snapshots: baseline (`/tmp/offload-shots/baseline`, 10) + final (`/tmp/offload-shots/final`, 10 standard + 8 states) — M5 final; reviewed light/dark incl. scanning, empty selection, large window; M4.1 (`m4.1`, 20) + M4.2 (`m4.2`, 20) refresh/scanning states reviewed
- [x] Mock/OffloadKit unchanged vs `b0443a7`; normal launch alive; no commit pending after M5 docs commit

## Notes for Next Session

- Previous epic: "Prove the delete path with tests" (`b0443a7`) — `OffloadKit`, 16 Swift Testing tests, `--selftest`, `scripts/test.sh`.
- Standing rules: no commits by Alpha (pi-main commits); `swift build` is ground truth; batch edits; skills first (`write-swift`, `swiftui-expert-skill`, ponytail, `.pi/skills/bama/`); no Photos import; ImageCaptureCore only in `DeviceSource.swift`; mock/demo unchanged.
- User is watching the sideshow cards on session `uyKH-3v8YhQ`; feedback arrives as user messages.
