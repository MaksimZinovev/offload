# Session Progress Log — Restyle (bounded Journal pilot)

## Current State

**Last Updated:** 2026-12-18 15:04
**Session ID:** pi-main (orchestrator) + `alpha` (implementer) on the coms-net hub
**Active Feature:** Bounded visual restyle pilot — design-from-app on Journal.app, shell first

## Status

### What's Done

- [x] User decisions (2026-12-18): branch `ui/restyle` from merged main `1636415`; use Journal.app via `design-from-app` as bounded pilot; Alpha dismisses Journal onboarding + creates 2 sample entries; first target = shell; allow brief appearance toggle for light/dark captures; keep 760×560 window; defer kit gallery; tokenization may include mechanical zero-visual-change pass on all 5 screens.
- [x] Design skills copied locally (gitignored) to `.pi/skills/bama/`: added `design-from-app` (+ `measuring.md`, `scripts/measure.swift`, `scripts/compare.swift`) and `design-kit` (+ `kit-spec.md`, `parts.md`).
- [x] Alpha greeted, acknowledged, read skills, inspected Offload UI read-only, and received M1 brief.
- [x] `agents/progress-restyle.md` created.
- [x] **M1 accepted (pi-main reviewed, 2026-12-18)** — Journal reference captures + `design/KIT.md` measurements:
  - `design/reference/journal-dark.png` and `journal-light.png`: Journal main window with 2 sample entries, active window, 918×750 pt @2x (1836×1500 px), window-only capture. Light/dark verified; system appearance restored to dark (`dark mode = true`); Journal window position restored.
  - Sample entries created by Alpha in Journal (to delete later): `Morning walk` — `Left the house before sunrise and walked to the park. The air smelled like rain.`; `Weekend plan` — `Visit the farmers market on Saturday. Then cook soup and read on the couch.`
  - `design/KIT.md`: measured palette, meaning tokens, metrics, motion, type roles, icons, window notes, and shell parts. Key findings: Journal surfaces are translucent over wallpaper → Offload uses measured midpoint opaque surfaces (marked adapted); stable ink/accent/card/divider/selection colors copied. Sidebar width adapted from 200 to 248 at Offload 760×560 so longest value row fits; native title bar and 760×560 kept; Journal brand/Insights gradient/Places map/3-column layout/Liquid Glass not copied.
  - No Offload source changes. pi-main re-ran `measure info` (1836×1500 = 918×750 @2x) and `hline` (sidebar x 8..207) and viewed both reference PNGs.

### What's In Progress

- [ ] **M2 — Offload `DesignKit` tokens + shell restyle (pending brief)**
  - Add `Sources/Offload/DesignKit/Tokens.swift` from `design/KIT.md` and shell parts; restyle `WizardShell` only; keep step bodies visually unchanged; no raw values outside tokens.
  - Keep all states, snapshot env vars, menus, and behavior; macOS 13-safe APIs only.

### What's Next

1. Send M2 brief to Alpha; review shell restyle; commit.
2. M3 — check.sh, selftest, snapshots light/dark, review, close pilot.

## Blockers / Risks

- [ ] Risk: Journal onboarding / sample-entry creation may hit Apple ID or UI blocks — Alpha stops and reports; fallback options already discussed with user.
- [ ] Risk: macOS 26-only BAMA sample APIs — only macOS 13-safe SwiftUI.
- [ ] Risk: snapshot contract 10 standard + 10 state PNGs — keep unchanged; no gallery in pilot.
- [ ] Risk: existing behavior/copy/mock data must not change; no `import Photos`; ImageCaptureCore only in `DeviceSource.swift`; OffloadKit Foundation only.

## Decisions Made

- **Bounded pilot scope:** measure Journal (tokens/parts) → Offload token set → restyle shell first → review before wider restyle. Not a pixel clone; Journal's 3-column writing layout, brand, logo, Liquid Glass (macOS 26-only) are not transferred.
- **First screen = shell:** left panel, cards/rows, typography, footer buttons, window feel; step bodies stay visually unchanged in M2 (mechanical tokenization only if zero visual change).
- **Window stays 760×560** min/default; Journal tokens adapted, adaptations noted in `design/KIT.md`.
- **Gallery deferred** for this pilot; no `OFFLOAD_KIT_GALLERY` work unless requested.
- **Appearance toggle approved:** Alpha captures dark, briefly switches light, restores dark. Window-only captures; no full-screen fallback.

## Files Modified This Session

- `agents/progress-restyle.md` — this progress file (new)
- `design/KIT.md` — measured Journal tokens/parts (M1)
- `design/reference/journal-dark.png`, `design/reference/journal-light.png` — Journal reference captures (M1)
- `.pi/skills/bama/design-from-app/*`, `.pi/skills/bama/design-kit/*` — local-only skills (gitignored)

## Evidence of Completion

- [ ] M1: reference PNGs + measured KIT.md
- [ ] M2: shell restyle + tokens
- [ ] M3: checks, snapshots, review

## Notes for Next Session

- Branch `ui/restyle` from `main` @ `1636415`; PR #1 merged as `1636415`.
- Alpha context usage ~35–40k tokens at M1 start; remind user to compact before next milestone if ≥20%.
