# Session Progress Log — 5-step wizard redesign

## Current State

**Last Updated:** 2026-12-14 14:04
**Session ID:** pi-main (orchestrator) + `alpha` (implementer) on the coms-net hub
**Active Feature:** Wizard redesign, 7 steps → 5 steps (source: `offload.tldraw`, page "MVP 1", frames "Step 1" … "Step 5")

## Status

### What's Done

- [x] Design review of the board page "MVP 1" against the current app and `agents/user-experience.md`
- [x] Decisions Q20–Q27 recorded in `agents/wizard-skeleton-grilling.md` (commit `02fdbea`)
- [x] Repo committed up to `26e5416` (working tree clean). Commit `26e5416` adds the `swiftui-pro` skill and the icon source screenshots.
- [x] Build baseline at `c9ff77c`: `swift build` green, `sh scripts/make-app.sh` green (bundle `.build/Offload.app`)

### What's In Progress

- [x] Team work complete: pi-main orchestrated, `alpha` implemented M1–M6, M4.5 and M5.1. No milestone is open.
  - Blockers: none

### What's Next

1. **Implement the deletion functionality** (the next step): the Step 5 button "Delete" removes the copied files from the iPhone. Research first: the ImageCaptureCore delete API (the SDK declares `ICDeleteResult` and `ICDeleteError`, macOS 10.15 or later, see `ICCameraDevice.h`); the delete needs a design for the confirmation and the result. Record the decisions in `agents/wizard-skeleton-grilling.md` before the implementation.
2. Known limits to decide: in real mode, "total size" and "date range" show "…" (not computed from the phone); the "skip already copied" rule is in the phone path only (not in the Mac Photos library path).
3. A new package for the family (DMG) with the 5-step flow.

### Milestone log

- **M1 accepted (commit `5b87ad9`)**: 5-step `Step` enum (`connect`, `photos`, `destination`, `progress`, `confirm`); Back off on Step 1 and off on Step 4 during the copy; Continue gates (Step 1 = connected and not locked, Step 4 = copy complete); `startExport()` keeps the step and creates the destination folder when missing; default destination `~/Pictures/Offload`; `exportTargetURL` = the destination (no suffix); real phone always (`OFFLOAD_DEVICE` unset or "real"; any other value = demo, demo phone connected from launch); `DeviceSnapshot.locked` from ICC `-9943`; `checklistDone`; `resetForNewRun()`; header "Step N/5 - <title>" + 5 pips. Temporary wiring: the old screens are connected to the nearest new steps; `WelcomeView.swift` and `NextStepsView.swift` are dead files until M3 deletes them; the footer "Export" on Step 4 is temporary until M5.
- Review findings fixed in M1: the default folder was `~/Pictures` (missing "Offload"); the demo phone was "not connected" after "Start again".
- **M2 accepted (this commit)**: `WizardShell.swift` — left panel with the 4 blocks (Connected devices always visible; Overview, Selected, Status as folds), the fold rule (Overview and Selected open at each step change; Status open on Step 1, closed on Steps 2–5; a user toggle holds until the next step change), the 5 checklist texts, footer Back / Continue / Start again on Step 5 (temporary footer "Export" on Step 4 stays until M5). Verified: pi-main `swift build`, `make-app.sh`, demo launch with a window screenshot (dark mode, Step 1). Known gap for M3: the Selected block shows "…" for photos although the selection count is known. Known limit: in real mode, total size and date range are "…" (not computed); decide after the click-through.
- **M3 accepted**: `ConnectView.swift` (new) replaces `WelcomeView.swift`, `NextStepsView.swift`, `ConnectDeviceView.swift` (deleted); `DeviceDetailsRows` removed from the shell (dead after the deletion). Three states with their texts; "Refresh" → `WizardModel.refreshDevices()` (real: stop + start of the browser; demo: no-op). The device card dot is 3-state (green / yellow / grey). The Selected "photos" row shows the selection count. Review finding fixed: the panel was taller than the fixed window at Step 1 (the "Connected devices" heading was clipped) — panel spacings reduced; verified with a window screenshot.
- **M4 accepted**: `ScopeView.swift` (Step 2: body text "Select photos to copy from device to destination folder"; the checkbox list unchanged; the old title and the duplicate count/time line removed) and `DestinationView.swift` (Step 3: "Select destination folder", "Browse" → `NSOpenPanel` for folders, "Selected: <full path>"). Model: `setDestination(_:)` + `resetFinishedRun()` — a destination or selection change after a completed copy returns Step 4 to the ready state. Verified by `swift build` and code review only: the demo window cannot be stepped automatically (System Events does not see the SwiftUI buttons); the user clicks through at the end.
- **M4.5 accepted (lock detection + Refresh)** — from the user's phone test:
  - `DeviceSource.swift`: locked flag = the session-open error `-9943` OR `ICCameraDevice.isAccessRestrictedAppleDevice` OR the delegate message `cameraDeviceDidEnableAccessRestriction`; `cameraDeviceDidRemoveAccessRestriction` clears it and kills the retry timer. A 3-second timer retries the session open while the open failed with `-9943` (killed on unlock, removal, stop). `refresh()`: a present camera re-opens its session in place; no camera = browser stop + start.
  - `ConnectView.swift`: locked text = "Unlock your iPhone. If the phone asks, tap Trust."
  - User-verified on the real phone (4 checks): yellow at launch with a locked phone; Continue stays off; unlock turns green with no click; Refresh keeps the phone; no phone shows "No phone found".
  - Evidence (research-docs-grounding, Apple docs + SDK headers): `isLocked` = deletion protection, not the passcode state (not used); `isAccessRestrictedAppleDevice` and the two delegate messages are the documented passcode signals; `ICReturn.deviceIsPasscodeLocked = -9943`.
- **M5 accepted**: `ExportProgressView.swift` (Step 4): body "Export selected files"; Ready = "Export" + the stop message when the last copy stopped (`lastRunError`); Copying = "Copied N of M" + hourglass, progress bar, "about N minutes left", Cancel (confirm first); Complete = "Copied M of M", full bar, "Copied to <destination> · 0 problems" (or "· N files not copied"), "Reveal in Finder". `WizardModel.lastRunError` (locked phone: "The copy stopped: the phone is locked. Unlock it, then press Export again."; other: "The copy stopped. Press Export to try again."). Shell: the footer primary on Step 4 is "Continue", hidden during the copy and enabled only when the copy is complete (the temporary footer Export is gone). Verified by `swift build` and code review; the real copy is part of the user's click-through.
- **M5.1 accepted (user-verified on the phone)**: Step 4 "Cancel" stops the copy at once (the task cancel + `ICCameraDevice.cancelDownload()` on the device path; the header documents the method at `ICCameraDevice.h` lines 243–246) and then shows the dialog "The copy stopped. N of M photos copied." with "OK"; the app stays on Step 4; the confirm-first dialog is gone. "Export" again skips the photos that are already in the destination folder (`DeviceSource.download`: same-name file exists → counted as done, no new download, not a failure).
- **M6 accepted**: `SummaryView.swift` renamed to `ConfirmView.swift` (struct `ConfirmView`; the shell's `.confirm` route uses it). Step 5 body: "Delete exported files from iPhone?"; "Delete" grey (disabled) with the note "Available in a later version"; "Deleted 0 of N" with an empty bar (N = the selection count); the destination path on the right (home-relative); "Reveal in Finder" works; no Cancel. Footer on Step 5: "Back", "Quit" (closes the app), "Export more" (the old "Start again": `resetForNewRun()`). The old summary content is removed. User decisions of 2026-12-14 for this screen: all three footer buttons work; the Deleted line is honest (0 of N); Reveal works.
- **Final result (2026-12-14)**: the user clicked through all 5 steps with the phone on build `9274e58` — "works as expected". Alpha's label pass is included: step titles "Connect device", "Select files", "Select destination", "Export files", "Delete files"; checklist item 5 "Delete files from iPhone".

## Plan — 2 epics, 6 milestones

One milestone at a time. Each milestone ends with a report: "CPn done: what changed, build result, blockers". Alpha waits for an answer before the next milestone.

| Epic | Milestone | Scope | Acceptance |
|---|---|---|---|
| A | M1 `WizardModel` | 5-step `Step` enum; Back off on Step 1; gates; `resetForNewRun()`; default destination `~/Pictures/Offload` (made on first use); no "Offload" suffix; real phone always (demo only with `OFFLOAD_DEVICE`); locked-phone flag | `swift build` green; mock mode unchanged |
| A | M2 `WizardShell` | Header "Step N/5 - <title>"; 5 pips; left panel with 4 blocks (Connected devices, Overview, Selected, Status); Status closed from Step 2; Back/Continue footer | `swift build` green; screenshot of Step 1 in demo mode |
| B | M3 Step 1 | One view replaces `WelcomeView`, `NextStepsView`, `ConnectDeviceView`; 3 states (connected, locked, no phone); Refresh; Status checklist | `swift build` green; 3 states reachable in code paths |
| B | M4 Steps 2 and 3 | Step 2 "Select photos": checkbox list; Step 3 "Select destination": Browse + "Selected: <full path>" | `swift build` green |
| B | M5 Step 4 | "Export" starts the copy; states: copying (Copied N of M ⌛, bar, about N minutes left, Cancel) and complete (Copied M of M, result line, Reveal in Finder, Continue on) | `swift build` green |
| B | M6 Step 5 | Inert Delete / progress / Reveal in Finder / Cancel (grey, "Available in a later version"); "Start again" → Step 1 | `swift build` green |
| — | Final | Bundle + diff review + user click-through | User accepts |

## Platform facts added in this session (verified on the user's phone, 2026-12-13)

- With a locked phone connected before the app starts, ImageCaptureCore sends all three lock signals at launch: `isAccessRestrictedAppleDevice = true`, `cameraDeviceDidEnableAccessRestriction`, and the open error `-9943`. The catalog stays empty while locked (the Overview shows "…").
- When the user unlocks the phone, `cameraDeviceDidRemoveAccessRestriction` arrives and a new session open succeeds. A one-time open attempt alone is not sufficient: the app must listen to the delegate message or poll the property.
- `ICCameraDevice.isLocked` stayed `false` during the lock; it is the deletion-protection flag, not the passcode state.
- "Trust This Computer" is a phone-side message that appears only the first time a phone connects to a Mac. A trusted Mac never sees it again.

## Blockers / Risks

- [ ] **Locked-phone signal**: Step 1 needs a "locked" state. `DeviceSource` must expose it (session open error `-9943`). Alpha confirms how the source reports it today, before M1.
- [ ] **Real phone is the default**: a plain `swift run` without `OFFLOAD_DEVICE` now needs a phone and a bundle identity for the GUI. Tests and screenshots use `OFFLOAD_DEVICE=off` (forces demo).
- [ ] **GUI steering**: no auto-typing while the user is active. pi-main verifies with build, diff, and a launch screenshot. The user does the live click-through.

## Decisions Made

- **Design decisions Q20–Q27**: see `agents/wizard-skeleton-grilling.md`. Context: review of the board with the user on 2026-12-13.
- **Two epics, one at a time**: 6 milestones are more than 5, so the work is split. Context: keep Alpha on one small change at a time.
- **Alpha never commits**: pi-main reviews the diff and commits after each accepted milestone. Context: project rule in `AGENTS.md`.

## Files Modified This Session

- `Sources/Offload/WizardModel.swift` — M1 model (see the milestone log)
- `Sources/Offload/DeviceSource.swift` — `DeviceSnapshot.locked`, set from ICC `-9943`
- `Sources/Offload/WizardShell.swift` — M1 temporary chrome (header, 5 pips, 5-case switch); M2 replaces the chrome (left panel, folds, footer); M3: `.connect` routes to `ConnectView`, 3-state dot, selection count, tighter panel spacings
- `Sources/Offload/Screens/ConnectView.swift` — new Step 1 view (M3)
- `Sources/Offload/Screens/ScopeView.swift` — Step 2 body text + checkboxes only (M4)
- `Sources/Offload/Screens/DestinationView.swift` — Step 3 Browse + selected path (M4)
- `Sources/Offload/DeviceSource.swift` — M4.5: lock detection (property + delegate messages + error), retry timer, `refresh()`; `Sources/Offload/Screens/ConnectView.swift` — locked text (M4.5)
- `Sources/Offload/Screens/ExportProgressView.swift` — Step 4 rewrite (M5); `Sources/Offload/WizardModel.swift` — `lastRunError` (M5); `Sources/Offload/WizardShell.swift` — Step 4 footer (M5)
- `Sources/Offload/Screens/WelcomeView.swift`, `NextStepsView.swift`, `ConnectDeviceView.swift` — deleted in M3 (replaced by `ConnectView.swift`)
- `Sources/Offload/WizardShell.swift` — M2 temporary chrome
- `Sources/Offload/Screens/ConnectDeviceView.swift` — APP1 switch removed (temporary view until M3)
- `Sources/Offload/Screens/SummaryView.swift` — caller of `resetForNewRun()` (label still "Export more" until M6)

- `agents/wizard-skeleton-grilling.md` — Q20–Q27 added (commit `02fdbea`)
- `agents/reusable-pieces.md` — link to `jaywcjlove/devtutor` added (not made in this session; committed in `02fdbea`)
- `.agents/skills/swiftui-pro/`, `skills-lock.json`, `assets/screenshot-mockup-transparent-bg.png`, `assets/screenshot-raw.png` — added before this session; committed in `26e5416`
- `agents/progress-5step-redesign.md` — this file

## Evidence of Completion

- [x] Build baseline: `swift build` → "Build complete!" at `c9ff77c`
- [x] Bundle baseline: `sh scripts/make-app.sh` → "bundle ready at .build/Offload.app"
- [x] Build after M1 and its fix: `swift build` → "Build complete!" (pi-main's own run, 2026-12-13 19:56)
- [x] Final `swift build` and `sh scripts/make-app.sh` after M6 (pi-main's run, 2026-12-14 13:54, green)
- [x] Manual verification by the user: all 5 steps with the phone (2026-12-14, "works as expected")

## Notes for Next Session

- The decisions log is `agents/wizard-skeleton-grilling.md` Q20–Q27. Read it before any screen change.
- Mock mode must stay byte-for-byte. Demo mode is only for tests (`OFFLOAD_DEVICE=off`).
- Alpha standing rules: skills first (`write-swift`, `swiftui-expert-skill`, `ponytail`), STOP-and-ask on major issues, report per checkpoint and wait.
- `agents/user-experience.md` is not in git on purpose. Keep it out of commits.
