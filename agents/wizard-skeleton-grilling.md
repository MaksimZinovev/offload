# Grilling — Offload 7-screen wizard skeleton (placeholders)

**Context:** Offload is a one-button Mac app that offloads an Apple Photos library to a drive. The engine (`PhotosExportCore`) lives in the PhotosExport repo and is consumed via SPM — v0.1.0 is tagged and CI-green (`exportAssets(_:logger:onEvent:) -> ExportSummary`, `ExportEvent` progress enum, `YearSelection`). This grilling session (2026-10-04) settled the design for the next iteration: a 7-screen SwiftUI wizard skeleton in the offload repo, showing the full UI and user flow E2E with **placeholder operations** (no real Photos access, no real copy, no real delete). Two system touches only: a real folder picker (NSOpenPanel) and a real temp folder for "Show in Finder". Execution: main session designs the state machine → `worker` subagent implements → `reviewer` subagent verifies → build → user clicks through E2E via `swift run`.

## Q1 — Where does the placeholder live?
A: At the event level — the wizard consumes real PhotosExportCore types (`ExportEvent`, `ExportRequest`, `ExportSummary`) and calls a `MockEngine` whose `exportAssets` signature mirrors the real one. Swap to real engine later = one call-site change, no rewrite.

## Q2 — What are the 7 screens?
A: 1 Intro/Analysis · 2 Confirm (plan) · 3 USB check · 4 Destination · 5 Scope · 6 Progress · 7 Summary. (Confirmed against the user's own flow notes.)

## Q3 — Visual fidelity?
A: Minimal now (text + basic SwiftUI controls, native window). Style pass comes later; flow/behavior is what this iteration verifies.

## Q4 — Wire SPM to PhotosExportCore v0.1.0 now?
A: Yes. Real types from day one; only the event source is fake. `from: "0.1.0"`.

## Q5 — What does the Confirm screen (2) confirm?
A: It's an informed-consent plan screen at position 2: "I'll check your library → you pick a drive → we copy → nothing is deleted." No parameters confirmation there.

## Q6 — Scope screen model?
A: Preset buttons with counts underneath — [10 recent] [This year] [All years], each showing "N photos · est time". One tap to choose; lowest cognitive load.

## Q7 — Mock pacing & Show in Finder?
A: Realistic pacing (~200-400ms between events; demo run completes in ~30-60s by accelerating the index toward the displayed total). Show in Finder opens a real temp folder the mock pre-creates.

## Q8 — Analysis on the Intro screen?
A: Simulated scan: ~2s spinner ("Looking at your library…") then fictional numbers (photos / size / estimated time). The real version needs the same state.

## Q9 — How to pass the USB screen in testing?
A: "No drive detected…" state + an explicit **(demo: simulate drive)** button — makes the placeholder visible and exercises the detection state.

## Q10 — Delete-exported UI on the Summary?
A: Interactive demo: toggle-section default off + a Delete button that does nothing destructive (flows to next/quit). Real delete ships v1.1.

## Q11 — The "+ custom range" row on Scope?
A: Visible but disabled, marked "(later)". The picker ships when real counting lands (keeps skeleton lean).

## Q12 — Back on the Progress screen?
A: No Back during a copy — a **Cancel** button (confirm-first) that aborts the mock run and returns to Scope. Matches the real engine's `Task.checkCancellation()` semantics.

## Q13 — Where does "Export more" land after the Summary?
A: Screen 1 — a fresh run with clean state (re-scan, nothing kept). Simplest mental model.

## Q14 — Confirmed and built?
A: Confirmed. Chrome: single non-resizable window, "Step N of 7" indicator top, Back/Next footer, confirm-before-step gates. Worker implements (swiftui-expert-skill + write-swift preloaded), reviewer verifies against this spec, then `swift build` / `swift run`.

## Q15 — What is the USB device and the photo source? (post-E2E feedback)
A: The iPhone. Photos live on the phone; the user connects the iPhone via USB; Offload copies phone photos to the destination. Roadmap consequence: PhotosExportCore reads the Mac's Photos library (PHAsset) — direct iPhone access needs a different API (ImageCaptureCore); queued as an engine side-quest, not blocking the skeleton.

## Q16 — Plan screen step list?
A: Name all 5 steps, including "You connect your iPhone via USB": look → connect iPhone → pick destination → copy (nothing deleted) → review summary.

## Q17 — USB screen framing?
A: "Connect your iPhone with a USB cable." Demo state: "iPhone connected: Dad's iPhone (demo)". Summary reframed to "On iPhone: N photos — unchanged".
## Q18 — Clarified user-experience.md adjustments (post-E2E)
A: The clarified doc is authoritative. Screen 2 shows the user's verbatim plan text (connect iPhone → select photos → destination → copy → delete-confirm → nothing deleted). Scope (screen 5) supersedes Q6: [The last 10 photos] preselected default + [This year] + year chips 2026-2023 multi-select + "Number of photos" chips (10/50/100/All), matched count always visible. The iPhone-as-source decision (Q15) is confirmed as the product model.

## Q19 — tldraw mockup round (offload.tldraw, 8 frames)
A: Mockups restructure the wizard. Confirmed by user:
- New 7-step map: 1 Welcome (Connected devices list + unfoldable device details: n photos/l videos/m total size/yyyy-yyyy range/z mins) · 2 Next steps (plan as system-driven checklist — item 1 auto-ticks when connected) · 3 Connect device (demo "Connected - test it", right-side placeholder reserved for a connection visual) · 4 Destination folder (suggested default path in grey, "Choose folder…" demo button, Continue enabled — default counts as set) · 5 Photo selection (checkboxes, "last 10" preselected + uncheckable, selection may be empty → Continue disabled; footer gains Clear selection) · 6 Copying (current design, restyled) · 7 Summary (current design, restyled)
- Header: "Step N of 7 - <title>" + 7 square pips right, filled through the current step; compact "Connected devices:" line (dot + name + unfold) persists top-left on steps 2+
- Old standalone analysis screen is replaced: device details carry n/l/m/yyyy-yyyy/z

## Q20 — 5-step redesign review (2026-12-13): what is Step 5 "Confirm"?
A: UI only for the MVP. "Start again" is the one live action: it resets the run state and returns to Step 1. "Delete", its progress ("Deleted N of M"), "Reveal in Finder" and "Cancel" render inert (grey, "Available in a later version"). Purpose of the step in a later version: delete from the phone the files that were copied. Supersedes the Q10 shape (toggle-section + Delete button); real delete stays a later version.

## Q21 — Step 4 "Export": what starts the copy, and what shows when it ends?
A: The copy starts only when the user presses "Export" (not on entry). "Continue" is off until the copy is complete. Two states. During the copy: "Copied 2 of 12 ⌛", progress bar, "about N minutes left", Cancel (confirm first). When complete: "Copied 12 of 12", full bar, "Copied to <destination> · 0 problems" (or "N files not copied"); "Reveal in Finder" works only after the copy; "Export" and "Cancel" hide; checklist item 4 ticks.

## Q22 — Phone mode in the 5-step MVP
A: Real phone always. Demo mode only through the `OFFLOAD_DEVICE` env setting (tests). The in-app "My iPhone (real transfer)" switch (APP1) and its persisted pref (`offload.deviceMode`) go away; `envDeviceMode` stays as the test override.

## Q23 — Step 1 "Connect": how many states?
A: Three. Connected: green dot, Continue on. Locked: yellow dot, instruction "Unlock your iPhone, then tap Trust.", Continue off. No phone: grey dot + "No phone found", Continue off. Overview and Selected show "…" when a value is unknown. In the Locked state checklist item 1 (connect via USB cable) is ticked (the cable is connected) — per mockup "Step 1.2 - Locked". "Refresh" re-scans.

## Q24 — Destination rule
A: The user picks the exact destination folder; the app makes no extra folder. The `<base>/Offload` rule (Q19 / IE2) is dropped. Default: `~/Pictures/Offload`, created by the app on first use. "Browse" replaces the default with the picked folder; Step 3 shows the full path after "Selected:". Files go into `year/month` folders inside the destination.

## Q25 — Left panel (Overview / Selected / Status): open or closed by default?
A: Step 1: all three blocks open. From Step 2: Status closed by default (the pips and the title show the same progress); Overview and Selected stay open. The user can open or close any block at any time.

## Q26 — Chrome defaults proposed at the review (no objection; not confirmed one by one)
A: No Back button on Step 1 (no earlier screen); Steps 2–5 keep Back (Step 5 → Step 4 shows the completed copy). Titles: "Step 2/5 - Select photos" and "Step 3/5 - Select destination" (the board says "Select" on both). One checklist text on all steps: "4. Export selected files" (the Step 1.2 / 1.3 mockups still say "Complete copying process"). The numbers in Overview and Selected on the mockups are placeholders (the 12 selected items show the whole-phone 150 MB / 2020-2026); do not copy them into the app.

## Q27 — 7 → 5 screen map (not yet implemented)
A: Source of truth: `offload.tldraw` page "MVP 1", frames "Step 1" … "Step 5", plus the screenshot states "Step 1.2 - Locked", "Step 1.3 - No Phone", "Step 4.2 - Copied". Step 1 Connect = Welcome + Next steps + Connect device merged into one view (`WelcomeView.swift`, `NextStepsView.swift`, `ConnectDeviceView.swift` are replaced). Step 2 Select photos = photo selection (`ScopeView.swift`). Step 3 Select destination = `DestinationView.swift` (Browse + "Selected: <path>"). Step 4 Export = `ExportProgressView.swift` (Q21). Step 5 Confirm = `SummaryView.swift` → inert delete UI + Start again (Q20). `WizardModel`: `Step` enum with 5 cases, `defaultDestination = ~/Pictures/Offload`, `exportTargetURL` = the destination with no suffix, `resetForNewRun()` for Start again, a "copy complete" result state. `WizardShell`: header "Step N/5 - <title>", 5 pips, left panel with the four blocks (Connected devices, Overview, Selected, Status), Back/Continue footer. Status: review only — implementation is a separate session.
