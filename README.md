# Offload

A one-button Mac app that offloads photos from your **iPhone** to a folder on
your Mac. Plug the phone in via USB, click through five simple steps, and
your photos and videos land in the destination folder. **Photos are deleted
from the iPhone only when you press "Delete" on Step 5 and confirm it** —
and only after the app verifies every photo in the destination folder (same
size). Deleted photos stay in **Recently Deleted** on the iPhone for 30 days.

![alt text](assets/screenshot.png)


Built on [PhotosExport](https://github.com/MaksimZinovev/PhotosExport) for
Apple Photos library access, plus direct USB device import via
ImageCaptureCore.

## Status

**Family beta.** SwiftUI wizard (5 steps); the real iPhone is the default
photo source, the Mac-Photos-library engine stays behind
`OFFLOAD_ENGINE=real`. User-verified end to end: real iPhone → folder
transfer (2026-10-11), phone deletion with confirmation (2026-12-15).

## Install (beta DMG)

This is beta software: it is not sold in the App Store and it is not
"notarized" with Apple, so your Mac's Gatekeeper will ask once whether you
trust it. That's expected — follow the steps below exactly and first launch
works.

### Installing on a new Mac

1. Open the downloads page: **<https://github.com/MaksimZinovev/offload/releases>**
2. In the list of releases, open the newest one (tagged with the highest
   version number, and usually marked **Latest**). Download the DMG file
   called **Offload-<number>.dmg** (the download link hides under “Assets”
   — the small triangle if it is folded closed).
3. Find the downloaded file in **Downloads** (Dock, or Finder → Downloads).
4. Double-click the DMG. A window opens showing the **Offload** app icon.
5. In that window, **drag the Offload icon onto the Applications folder**
   (this copies it to your Mac — the normal install step).
6. Close the DMG window and **eject** the disk “Offload” (Finder sidebar →
   Eject symbol). You don't need the DMG file any more.
7. Open **Applications** (Finder sidebar or Launchpad), find **Offload** —
   then **hold Control and click** it (or right-click) and choose **Open**.
8. A Gatekeeper dialog appears (“…can't verify…”). Click **Open** again.
   You only have to do this once — every later launch opens normally.
9. The app starts in the **real-device mode**: it looks for a connected
   iPhone. Without a phone nothing is copied — walking the 5 steps touches
   no file. Demo mode: see "Demo mode" under Quickstart.

If a launch is still blocked after step 8, paste this one line into
Terminal (Applications → Utilities → Terminal) and press Return — then
open Offload like any normal app:

```sh
xattr -dr com.apple.quarantine /Applications/Offload.app
```

The same instructions ship inside the DMG as **“Read Me.rtf”**.

The current release is tagged **v0.3.0** — see “What's new in 0.3.0” on
its release page for what changed.

### Building the installer yourself (developer path)

```sh
sh scripts/make-dmg.sh    # -> dist/Offload-<version>.dmg (app + Read Me.rtf, ad-hoc signed)
```

For App Store preparation, `sh scripts/make-app.sh --app-store` assembles the iPhone-only release candidate at `.build/app-store/Offload Photos.app`. Distribution signing is a separate step. The commands below use the GitHub edition.

## Quickstart

**Requirements:** macOS 13+ · Swift 6 toolchain (Xcode or Command Line
Tools) · for real iPhone import: an iPhone + USB cable.

### Demo mode (`OFFLOAD_DEVICE=off` — no device, no library touched)

```sh
OFFLOAD_DEVICE=off swift run
```

Walk the whole 5-step wizard against simulated data: a pretend phone with
sample photos, a simulated copy and a simulated deletion.

### Real iPhone import (the product)

The installed app already runs the real transfer: the iPhone is the
default photo source, and there is no in-app switch. From Terminal it
works the same way:

```sh
sh scripts/make-app.sh                                  # build + assemble .build/Offload.app
.build/Offload.app/Contents/MacOS/Offload
```

- Plug the phone in with the USB cable; if the phone asks, tap **Trust**.
- "The last 10 photos" = the 10 newest on the phone; year checkboxes filter
  by capture date.
- The default folder is `~/Pictures/Offload` ("Browse" replaces it). Files
  land in `year/month` folders inside the folder you picked, with the
  camera's native filenames (Live Photo pairs — photo + .mov — stay
  together).
- Failed transfers are logged, never silently skipped:
  `<picked-folder>/export_errors.log` (only written when something failed).

### Real export from the Mac's Photos library

```sh
sh scripts/make-app.sh
OFFLOAD_ENGINE=real OFFLOAD_DEVICE=off .build/Offload.app/Contents/MacOS/Offload
```

Reads the **system photo library** (the one designated in
Photos → Settings → General). Exports in `year/month` folders inside the folder you picked.

## Development commands

| Command | What it does |
| --- | --- |
| `swift build` | Build (debug) |
| `swift run` | Run the app — real iPhone mode is the default; `OFFLOAD_DEVICE=off swift run` for the demo |
| `sh scripts/make-app.sh` | Build + assemble `.build/Offload.app` (bundle identity) |
| `sh scripts/test.sh` | Run the unit tests (`OffloadKitTests`, Swift Testing). On a CommandLineTools-only toolchain the script adds the `-F`/rpath flags that `Testing.framework` needs; with full Xcode plain `swift test` also works. |
| `sh scripts/check.sh` | Minimum checks from `AGENTS.md`: `swift build`, the unit tests, the import boundaries (no Photos import; ImageCaptureCore only in `DeviceSource.swift`; OffloadKit Foundation-only), and design-kit token boundaries. |
| `sh scripts/snap.sh [out-dir]` | Build the bundle and capture light/dark window snapshots of all 5 steps plus state captures under `<out>/states/` (default `/tmp/offload-shots`). Needs Screen Recording permission for the shell. |
| `swift run Offload --selftest` | Headless check of the delete and selection rules on a temp folder (real file sizes); exits 0 on all pass. In the bundle: `.build/Offload.app/Contents/MacOS/Offload --selftest`. |
| `swift package clean` | Clean build artifacts (disk is tight) |

Photo-source gates (read once at launch):

| Setting | Mode |
| --- | --- |
| (no setting) | The real iPhone over USB (ImageCaptureCore): discovery, counts, download, deletion of verified copies |
| `OFFLOAD_DEVICE=off` | The demo mode: a pretend phone, a simulated copy, a simulated deletion |
| `OFFLOAD_ENGINE=real` (only together with `OFFLOAD_DEVICE=off`) | The export from the Mac's Photos library (`PhotosExportCore`) |

Precedence: device → engine → mock (the phone is the photo source; the
Mac-library engine applies only in `OFFLOAD_DEVICE=off`).

## Troubleshooting

- **Step 1 shows "No phone found" though the phone is connected** — the first
  connection needs the handshake: unlock the phone and tap **Trust** if it
  asks (`-9943 "Please unlock"` marks that state). Also: launch the
  **bundle binary**, not a stale
  copy — after code changes re-run `sh scripts/make-app.sh`.
- **Real library mode exports 0, no prompt** — a bare (non-bundle) binary
  gets PhotoKit "authorized-but-empty" silently; always launch via
  `.build/Offload.app`. Also check which library is *designated* in
  Photos → Settings → General — PhotoKit reads the system library only.
- **Counts show "…" and the panel says "Scanning iPhone…"** — the device
  catalog is still loading (it lands in one batch at
  `deviceDidBecomeReady(withCompleteContentCatalog:)`); on large camera rolls
  give it a moment. Counts appear when the catalog completes.

## Architecture (short)

- `WizardModel` — one observable state machine: 5 steps, gates, env flags,
  the three-way export branch (device → engine → mock)
- `DeviceSource` — the only ImageCaptureCore import: device browser, session,
  `mediaFiles` catalog, sequential per-item downloads, and the deletion of a
  run's copied photos (each photo verified in the folder first — same size)
- `MockEngine` — demo engine mirroring the real call shape; simulates the
  copy and the deletion
- `OffloadKit` (SPM target) — pure selection, folder-layout, skip-existing and delete-verification rules; no ImageCaptureCore; unit tests in `Tests/OffloadKitTests`
- `PhotosExportCore` (SPM, `from: "0.1.0"`) — the real Photos-library engine
- `DesignKit` (`Sources/Offload/DesignKit/`) — measured design tokens and shell parts from `design/KIT.md`; the restyle covers the wizard shell, while the step views keep their current layouts
- Screens: `Sources/Offload/Screens/*.swift` (one view per wizard step)

## Privacy

Offload Photos, published by LIFELIKO PTY LTD, uses the name of your
connected iPhone and photo information such as filenames, capture dates,
and file sizes to show what is available and verify each copy. It copies
the photos and videos you select over USB to a folder on your Mac. The
app has no account, analytics, advertising, or upload service. We do
not collect or share information from the app.

Copies stay in the destination folder until you move or delete them.
If a copy fails, the app can write a local `export_errors.log` in that
folder with filenames, paths, and error messages. You can delete the
log in Finder. The app does not send it to us.

Offload deletes originals from your iPhone only after you select
**Delete** and confirm. It checks each copy in the destination before
requesting deletion. Deleted photos stay in **Recently Deleted** on
your iPhone for 30 days unless you remove them there sooner.

Disconnect your iPhone to end the app's access to it. Use
[Offload's GitHub repository](https://github.com/MaksimZinovev/offload)
for support. If you choose to share files or logs when asking for
support, remove personal information before posting to the public
repository.

## Roadmap

- Restyle the step screens with DesignKit · real counts in the estimate lines
  (fiction→real bridge) · notarized release
