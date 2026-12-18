# Session Progress Log — UI/UX pass (A + C)

## Current State

**Last Updated:** 2026-12-18 03:10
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

### What's In Progress

- [ ] M2 — one title per screen + wording/glossary (idea 2) — paused: Alpha context ~50–55%, user notified to compact before M2
  - Blockers: context compaction of Alpha's session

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
- **Build stamp**: move from the footer overlay (9 pt, `.offset`) to the bottom of the left panel at 10 pt or larger, still visible on every screen (keeps the APP1.1 always-visible build identity).
- **Window**: resizable with a minimum size of 760×560 (content layout must survive resizing).

## Files Modified This Session

- `agents/progress-ui-ux.md` — this progress file (new)
- `Sources/Offload/Snapshot.swift` — snapshot mode (new)
- `Sources/Offload/OffloadApp.swift` — `Snapshot.start()` after activation
- `Sources/Offload/WizardModel.swift` — snapshot-mode demo state + requested step
- `Sources/Offload/WizardShell.swift` — `.onAppear` fold default for snapshot steps
- `scripts/snap.sh` — light/dark snapshot script (new)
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
