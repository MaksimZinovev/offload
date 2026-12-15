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
**Status (2026-12-15):** The deletion is implemented (Q28–Q34). The Step 5 design now is: "Delete" works after the confirmation dialog (Q33), "Reveal in Finder" works, there is no "Cancel", the progress line is live, and the footer has "Back", "Quit" and "Export more" (the old "Start again").

## Q21 — Step 4 "Export": what starts the copy, and what shows when it ends?
A: The copy starts only when the user presses "Export" (not on entry). "Continue" is off until the copy is complete. Two states. During the copy: "Copied 2 of 12 ⌛", progress bar, "about N minutes left", Cancel (confirm first). When complete: "Copied 12 of 12", full bar, "Copied to <destination> · 0 problems" (or "N files not copied"); "Reveal in Finder" works only after the copy; "Export" and "Cancel" hide; checklist item 4 ticks.
**Status (2026-12-13, user decision after the first real copy):** "Cancel" does not ask first. It stops the copy at once, then the dialog "The copy stopped. N of M photos copied." shows with "OK", and the app stays on Step 4. "Export" again skips the photos that are already in the folder.

## Q22 — 5-step MVP: is the phone real by default, and how does the demo mode start?
A: Real phone always. Demo mode only through the `OFFLOAD_DEVICE` env setting (tests). The in-app "My iPhone (real transfer)" switch (APP1) and its persisted pref (`offload.deviceMode`) go away; `envDeviceMode` stays as the test override.

## Q23 — Step 1 "Connect": how many states?
A: Three. Connected: green dot, Continue on. Locked: yellow dot, instruction "Unlock your iPhone. If the phone asks, tap Trust." (changed from "Unlock your iPhone, then tap Trust." on 2026-12-13, because "Trust This Computer" shows on the phone only at the first connection), Continue off. No phone: grey dot + "No phone found", Continue off. Overview and Selected show "…" when a value is unknown. In the Locked state checklist item 1 (connect via USB cable) is ticked (the cable is connected) — per mockup "Step 1.2 - Locked". "Refresh" re-scans.

## Q24 — Which folder receives the photos, and does the app make a folder itself?
A: The user picks the exact destination folder; the app makes no extra folder. The `<base>/Offload` rule (Q19 / IE2) is dropped. Default: `~/Pictures/Offload`, created by the app on first use. "Browse" replaces the default with the picked folder; Step 3 shows the full path after "Selected:". Files go into `year/month` folders inside the destination.

## Q25 — Left panel (Overview / Selected / Status): open or closed by default?
A: Step 1: all three blocks open. From Step 2: Status closed by default (the pips and the title show the same progress); Overview and Selected stay open. The user can open or close any block at any time.

## Q26 — What are the defaults of the window texts (titles, Back button, checklist)? (proposed at the review; no objection; not confirmed one by one)
A: No Back button on Step 1 (no earlier screen); Steps 2–5 keep Back (Step 5 → Step 4 shows the completed copy). Titles: "Step 2/5 - Select photos" and "Step 3/5 - Select destination" (the board says "Select" on both).
**Status (2026-12-14, label pass):** The titles now are "Connect device", "Select files", "Select destination", "Export files" and "Delete files". Checklist item 5 is "5. Delete files from iPhone". One checklist text on all steps: "4. Export selected files" (the Step 1.2 / 1.3 mockups still say "Complete copying process"). The numbers in Overview and Selected on the mockups are placeholders (the 12 selected items show the whole-phone 150 MB / 2020-2026); do not copy them into the app.

## Q27 — How do the 7 old screens map to the 5 new screens? (implemented in M1–M6)
A: Source of truth: `offload.tldraw` page "MVP 1", frames "Step 1" … "Step 5", plus the screenshot states "Step 1.2 - Locked", "Step 1.3 - No Phone", "Step 4.2 - Copied". Step 1 Connect = Welcome + Next steps + Connect device merged into one view (`WelcomeView.swift`, `NextStepsView.swift`, `ConnectDeviceView.swift` are replaced). Step 2 Select photos = photo selection (`ScopeView.swift`). Step 3 Select destination = `DestinationView.swift` (Browse + "Selected: <path>"). Step 4 Export = `ExportProgressView.swift` (Q21). Step 5 Confirm = `SummaryView.swift` → inert delete UI + Start again (Q20). `WizardModel`: `Step` enum with 5 cases, `defaultDestination = ~/Pictures/Offload`, `exportTargetURL` = the destination with no suffix, `resetForNewRun()` for Start again, a "copy complete" result state. `WizardShell`: header "Step N/5 - <title>", 5 pips, left panel with the four blocks (Connected devices, Overview, Selected, Status), Back/Continue footer. Status: review only — implementation is a separate session.

## Q28 — Deletion: which photos can the app delete from the iPhone? (2026-12-14)
A: Only the photos of this export whose copy is verified in the destination folder. Before each deletion the app checks that the file is in the destination year/month folder and that its size is the same as the size of the file on the phone (`ICCameraFile.fileSize`). If the check fails, the app does not delete that photo and counts it as "not deleted". The user decision of 2026-12-14. Alternative declined: delete the photos of this export without a check of the folder.

## Q29 — What does "Delete" do in demo mode (the app started with `OFFLOAD_DEVICE=off`)? (2026-12-14)
A: Demo mode (`OFFLOAD_DEVICE=off`) simulates the deletion, in the same way as it simulates the copy on Step 4: the confirmation, a simulated progress and a result. The demo data does not change. The user decision of 2026-12-14. Alternative declined: "Delete" stays grey in demo mode.

## Q30 — How does the app learn how the iPhone reacts to a deletion that a Mac app starts? (2026-12-14)
A: A test on the user's phone comes before the screen work. A temporary script deletes 2 photos that the user selects (they go to the album "Recently Deleted" on the phone) in two modes: one file per request, and both files in one request. It measures the time per request, the result per file, the values of the progress object (batch mode), and the state of the session and of the file list after a deletion. The user reports what the phone shows. The result decides the pattern for the app (one file at a time, or all files in one request). The user decision of 2026-12-14.

## Q31 — What are the defaults for the Step 5 deletion screen? (proposed by pi-main; the user decides each point in Q32–Q34)
A: "Delete" starts a confirmation dialog on the Mac (destructive button "Delete"; the text gives the count: "Delete 10 photos from your iPhone? The copies stay in the folder on this Mac."). The deletion needs a phone that is connected and not locked (the SDK header: "A locked device does not allow for deletion of any asset"). "Cancel" stops the deletion at once. When the deletion ends, Step 5 shows the result: "Deleted 10 of 10", or "Deleted 8 of 10 · 2 not deleted". "Reveal in Finder", "Back", "Quit" and "Export more" stay as they are. The mode with the Mac Photos library (`OFFLOAD_ENGINE=real`, no phone) keeps "Delete" grey. The README sentence "Nothing is deleted" changes with the release of the deletion.
**Status (2026-12-15):** Changed by the user decisions: "Cancel" does not exist for the deletion (Q32); the button has no lock condition (Q34); the confirmation text is in Q33; in the Mac-library mode the button is replaced by the line "No copied photos to delete."; after a finished deletion the button does not come back. The README now describes the deletion (version 0.2.0).

## Phone test for the deletion (2026-12-15) — what did the iPhone do when a Mac app deleted photos?
A: A temporary script deleted 2 photos per run, in two modes. Results: one photo per request = 209 ms and 141 ms; both photos in one request = 214 ms. The phone showed nothing. The progress object of the single request is exact: `totalUnitCount` = the number of files, `completedUnitCount` reaches the total at the end. The delegate message `cameraDevice(_:didRemove:)` arrives one time for each file. The property `mediaFiles.count` goes down by the number of the deleted files; the old references of the items are not in the list again; the session stays open. The user saw the 4 deleted photos in the album "Recently Deleted" on the iPhone (the view of the device in the Mac Photos app shows them not).

## Q32 — How does the app delete: one request for all photos or one photo at a time, and is there a Cancel button? (pi-main decision from the test results, 2026-12-15)
A: One request for all the photos of the deletion. The live count "Deleted N of M" comes from the delegate message for each removed file. The final count comes from the completion of the request. The app finds each photo in the current file list of the phone by its exact name (0 matches or more than 1 match = not deleted, reason "not found on the phone"); a reference from the time of the copy is not used again. The deletion has no "Cancel" button in this version: the deletion is fast (about 0.1 second for each photo) and the confirmation dialog is the protection. Step 5 shows no time line for the deletion.

## Q33 — What text does the confirmation dialog show before the deletion? (user decision, 2026-12-15)
A: Title: "Delete 10 photos from your iPhone?" (the count is the number of the photos of the deletion). Text: "The copies stay in the folder on this Mac. You can find the deleted photos in Recently Deleted on the iPhone for 30 days." Buttons: "Delete" (destructive) and "Cancel". Alternative declined: "This cannot be undone."

## Q34 — What does the app do when the iPhone is locked during the deletion? (user decision, 2026-12-15, after the test on the phone)
A: The test showed: after the trusted connection, the phone permits the deletion also when it is locked, and the app does not see the lock (the dot stays green; the lock shows only when the phone connects while it is locked). The app accepts this behavior. The "Delete" button does not have a lock condition, and the line "Unlock your iPhone to delete the photos." is removed. This changes Q31 ("the deletion needs a phone that is connected and not locked"): the condition is now only "connected". The protection of the user is the safety check of the copy (Q28) and the confirmation dialog (Q33).
