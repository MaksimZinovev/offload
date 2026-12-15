# Session Progress Log — Deletion functionality

## Current State

**Last Updated:** 2026-12-15 13:40
**Session ID:** pi-main (orchestrator) + `alpha` (implementer) on the coms-net hub
**Active Feature:** Step 5 "Delete" — delete from the iPhone the photos that the app copied to the destination folder (the button is grey in build `5454f1d` and later)

## Status

### What's Done

- [x] Research of the Apple API (SDK headers `ImageCaptureCore.framework/Headers/ICCameraDevice.h`, `ICCameraFile.h`; Apple Developer Documentation):
  - `requestDeleteFiles(_:deleteFailed:completion:)` (macOS 10.15 or later) deletes a list of files and returns a progress object (`Progress`, optional). The completion gets the result per file (`ICDeleteSuccessful`, `ICDeleteFailed`, `ICDeleteCanceled`) and an error with the code `ICReturnDeleteFilesFailed` when a file failed. The `deleteFailed` block gets the reason per file (`ICDeleteErrorReadOnly`, `ICDeleteErrorFileMissing`).
  - `cancelDelete()` stops a deletion that is in progress.
  - `locked`: "A locked device does not allow for deletion of any asset."
  - `ICCameraFile.fileSize` gives the size of the file on the phone in bytes.
- [x] Decisions Q28–Q30 by the user (2026-12-14), and the proposed defaults Q31, in `agents/wizard-skeleton-grilling.md`.
- [x] Alpha acknowledged the session (fresh session; skills present; no code change).
- [x] Discovery of M7.2: the constant `ICReturnDeleteFilesFailed` of the header comment is not in the SDK of this toolchain; the code does not use it. The delete state stays "running" if the completion never arrives for a reason that the code does not catch (the known case, a phone that disconnects, is caught). Known risk; the test of the user shows the real behavior.

- [x] **M7.1 accepted — test on the user's phone (2026-12-15)**: the facts and the decisions are in `agents/wizard-skeleton-grilling.md` (test facts, Q32, Q33). The temporary script is removed.
- [x] **M7.2 accepted — engine and model**: `CopiedFile` (the name on the phone, the URL in the folder, the size in the folder); the device path builds the list from the downloaded files and the skipped files; `DeviceSource.deleteExported` makes the Q28 check (exact name in the current phone list, one match, equal size) and sends ONE `requestDeleteFiles` request; the events: started, progress (from `cameraDevice(_:didRemove:)`), finished (the completion is the authority), failed (the phone is not connected); the phone counts refresh after the completion (`publishSnapshot()`). `WizardModel`: `copiedFiles`, `deleteState` (not started, running, finished), `lastDeleteError`, `canDelete`, `startDeletion()`; the resets at a new copy. `MockEngine`: a simulated list and a simulated deletion. `ConfirmView.swift` is not changed (M8).

### What's In Progress

- [ ] **M8 — Step 5 screen** (after a compaction of the Alpha session, at the request of the user).
  - Details: the brief follows the acceptance of M7.2.
  - Blockers: none

### What's Next

1. M7.1 test on the phone → the result selects the pattern for the app (one file at a time, or all files in one request). Done: one request (Q32).
2. M7.2 engine: done.
3. M8 Step 5 screen: the confirmation, the progress, the result, the states for a locked phone, a disconnected phone, and a partial failure.
4. M9 final: the README, the build, the app package, the test by the user with the phone, the commit, the push.

## Blockers / Risks

- [ ] **Unknown reaction of the phone**: the phone can show a message for each deletion request. The M7.1 test gives the answer before the screen work.
- [ ] **The README promise**: `README.md` says "Nothing is deleted" (line 5) and that the deletion comes in a later release (line 157). Both sentences change in M9.

## Decisions Made

- **Q28 — Only photos with a verified copy**: the app deletes a photo only when its copy is in the destination folder with the same size as the file on the phone.
  - Context: the deletion is permanent for the user when the album "Recently Deleted" on the phone is empty; the check prevents the loss of a photo that has no copy.
  - Alternatives considered: deletion without a check of the folder (declined by the user).
- **Q29 — Demo mode simulates the deletion**: the same pattern as the simulated copy on Step 4.
  - Context: the screen needs a test without a phone.
  - Alternatives considered: "Delete" stays grey in demo mode (declined by the user).
- **Q30 — Test on the phone first**: the test comes before the screen work.
  - Context: the Apple documentation does not say how the iPhone reacts to a deletion from a Mac app.
  - Alternatives considered: build one file at a time and test at the end (declined by the user).

## Files Modified This Session

- `agents/wizard-skeleton-grilling.md` - decisions Q28–Q31

## Evidence of Completion

- [ ] M7.1: the output of the test script and the report of the user
- [ ] M7.2 and M8: `swift build` green; the diff agrees with Q28–Q31
- [ ] Final: `swift build`, `sh scripts/make-app.sh`, and the test by the user with the phone

## Notes for Next Session

- The decisions log is `agents/wizard-skeleton-grilling.md`. Read Q28–Q31 before any change of the deletion.
- Alpha standing rules: skills first (`write-swift`, `swiftui-expert-skill`, ponytail); no commit; `swift build` is the ground truth; report per milestone and stop.
- Placeholder discipline: no Photos import; ImageCaptureCore only in `DeviceSource.swift`; the demo data does not change.
