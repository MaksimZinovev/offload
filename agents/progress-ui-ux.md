# Session Progress Log — UI/UX pass (A + C)

## Current State

**Last Updated:** 2026-12-18 05:00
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

### What's In Progress

- [ ] M4 — native window and keys: resizable window (min 760×560), menu commands + shortcuts (Back, Continue, Refresh, Export), move 9 pt build stamp out of footer to left-panel bottom at 10 pt or larger; keep it always visible
  - Blockers: none

### What's Next

1. M2 — one title per screen + wording/glossary (idea 2)
2. M3 — real states: scanning label, disabled Continue reasons, no idle progress bar on step 5 (idea 5)
3. M4 — resizable window, menu commands/shortcuts, build stamp moved to panel at 10 pt (idea 6)
4. M5 — final verification: snapshots before/after, tests, selftest, mock unchanged, docs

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
- **Build stamp**: move from the footer overlay (9 pt, `.offset`) to the bottom of the left panel at 10 pt or larger, still visible on every screen (keeps the APP1.1 always-visible build identity).
- **Window**: resizable with a minimum size of 760×560 (content layout must survive resizing).

## Files Modified This Session

- `agents/progress-ui-ux.md` — this progress file (new)
- `Sources/Offload/Snapshot.swift` — snapshot mode (new)
- `Sources/Offload/OffloadApp.swift` — `Snapshot.start()` after activation
- `Sources/Offload/WizardModel.swift` — snapshot-mode demo state + requested step
- `Sources/Offload/WizardShell.swift` — `.onAppear` fold default for snapshot steps (M1); titles and checklist texts (M2)
- `scripts/snap.sh` — light/dark snapshot script (new)
- `scripts/check.sh` — build + tests + import boundary check (new, AGENTS.md)
- `AGENTS.md` — dotplan shape (Map, Rules, Checks)
- `CLAUDE.md` — `@AGENTS.md` (new)
- `agents/GLOSSARY.md` — UI terms (new, M2)
- `Sources/Offload/DeviceSource.swift` — `.fileMissing` reason says "photo" (M2); `catalogReady`/`catalogFailed`, dropped `itemCount` (M3)
- `Sources/Offload/Screens/*.swift` — copy pass (M2); scanning line in ConnectView, idle bar removed in ConfirmView (M3)
- `Sources/Offload/WizardModel.swift`, `WizardShell.swift`, `Snapshot.swift` — scanning mirror/scenarios, Overview scanning line, footer reasons (M3)
- `scripts/snap.sh` — state captures under `<out>/states/` (M3)
- `Sources/Offload/SelfTest.swift`, `Tests/OffloadKitTests/OffloadKitTests.swift` — fixture texts aligned to "photo" (M2)
- `.pi/skills/bama/*` — local-only BAMA skills (gitignored, not committed)

## Evidence of Completion

- [x] Tests pass: `sh scripts/test.sh` (16/16) — pi-main, 2026-12-18
- [x] Build clean: `swift build` (M1, 2026-12-18)
- [x] Self-test: bundle `--selftest` (12/12) — Alpha M1, 2026-12-18
- [x] Snapshots: baseline 5 steps × light/dark captured (`/tmp/offload-shots/baseline`) — M1 accepted; after-snapshots pending M5

## Notes for Next Session

- Previous epic: "Prove the delete path with tests" (`b0443a7`) — `OffloadKit`, 16 Swift Testing tests, `--selftest`, `scripts/test.sh`.
- Standing rules: no commits by Alpha (pi-main commits); `swift build` is ground truth; batch edits; skills first (`write-swift`, `swiftui-expert-skill`, ponytail, `.pi/skills/bama/`); no Photos import; ImageCaptureCore only in `DeviceSource.swift`; mock/demo unchanged.
- User is watching the sideshow cards on session `uyKH-3v8YhQ`; feedback arrives as user messages.
