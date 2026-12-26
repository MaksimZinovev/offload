# Mac App Store sandbox test

Offload v0.3.0 copies from an iPhone over USB. The app uses `~/Pictures/Offload` by default and lets the user choose a different folder. The first sandbox build should test both paths with the existing wizard.

## Local build

Use the existing Swift package and bundle assembly. Sign a separate local copy with these macOS permissions.

| Permission | Purpose |
| --- | --- |
| `com.apple.security.app-sandbox` | Required for the Mac App Store. |
| `com.apple.security.device.usb` | Allows access to the connected iPhone. Apple documents this for ImageCaptureCore on macOS 14 and later. |
| `com.apple.security.personal-information.photos-library` | Apple's ImageCaptureCore import setup calls for the Photos Library entitlement and Hardened Runtime. |
| `com.apple.security.files.user-selected.read-write` | Allows writing to the folder selected through Browse. |
| `com.apple.security.assets.pictures.read-write` | Allows writing to the current default under Pictures without presenting a folder picker. Retain this only if the default works in the sandbox and we keep that workflow. |

Use a temporary bundle identifier for the local build so its sandbox container is separate from the store app's. A local signature can exercise the permissions on this Mac. The upload still needs a distribution signature and the registered store bundle identifier.

## Test with an iPhone

1. Launch the local build, connect and unlock a trusted iPhone, and confirm the photo catalog loads.
2. Copy disposable photos to the default folder. Confirm the expected files appear in Finder inside the year and month folders.
3. Repeat with a new folder chosen through Browse outside Pictures. Confirm the copies are there in Finder and compare their sizes.
4. With separate disposable photos, verify that removing or resizing a copy before pressing Delete causes Offload to keep the matching original. Verify that an intact copy allows the confirmed deletion. The tester must choose the disposable photos and confirm deletion.
5. Test on the oldest macOS version we plan to support before using the result to set the store deployment target. The current source targets macOS 13. Apple's USB guidance explicitly covers macOS 14 and later.

If the existing default fails, review the folder behavior before changing it. A sandboxed app can see its container as its home directory, so a successful write alone is insufficient. Confirm the Finder location is the user's Pictures folder. If the copy succeeds in either destination but verification fails, inspect the actual file path and byte size before changing any deletion rule.

## Before signing for distribution

The first store build ships the iPhone-over-USB workflow. Build that edition explicitly with `sh scripts/make-app.sh --app-store`. It uses the same device, copy, and deletion code as the GitHub edition. Swift compiles out the Mac Photos Library export, demo, snapshot, and headless self-test entry points for the store edition. The default build and snapshot commands continue to build the GitHub edition. Keep the release build and bundle in a separate directory so the existing DMG and snapshot scripts still use the default build.

Check the release binary for the excluded modes and for PhotosExportCore or PhotoKit linkage. Re-run the default build and snapshot checks, then repeat the real-iPhone smoke test on the candidate built with the store option before signing for upload.

The iPhone-only candidate excludes PhotosExportCore. An independent review found no third-party SDK, analytics, network client, or app service that receives user data. Apple's required-reason API declarations cover iOS, iPadOS, tvOS, visionOS, and watchOS. The native macOS candidate needs accurate App Privacy answers and a public policy. The code supports **Data Not Collected** for this build. [Privacy manifest scope](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files) · [App Privacy details](https://developer.apple.com/app-store/app-privacy-details/)

The Offload Photos application menu opens the [live privacy policy](https://maksimzinovev.github.io/offload/privacy/). Use the same URL in App Store Connect before submission. Verify the link from the signed build and check any photo access prompt on a fresh install. [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)

## Distribution signing

The candidate's version is 1.0.0, build 1. Verify that the App Store Connect draft matches. The registered bundle ID is `com.maksimzinovev.Offload`. Use the existing SwiftPM build and command-line signing tools.

1. The team's **Apple Distribution** and **Mac Installer Distribution** identities are created and imported in the login Keychain (2026-12-26, expire 2027-12-26). Private keys stay in `~/.offload-signing/` outside the repo. Keychain names: `Apple Distribution: LIFELIKO PTY LTD (W628YFAY45)` for the app and `3rd Party Mac Developer Installer: LIFELIKO PTY LTD (W628YFAY45)` for the package.
2. `scripts/make-app.sh --app-store` now adds `ITSAppUsesNonExemptEncryption` = `false` to the bundle `Info.plist` for export compliance. Sign the candidate with the Apple Distribution identity, Hardened Runtime, and [the tested entitlements](../../scripts/Offload-AppStore.entitlements). Verify the signature, team, bundle ID, and entitlements before packaging.
3. Use `productbuild` with the Mac Installer Distribution identity to package the app for installation in `/Applications`. Verify the package signature. Use [Transporter](https://apps.apple.com/au/app/transporter/id1450874784) for validation and delivery. The current Command Line Tools installation does not provide `altool`.

**Rosetta trap (guarded):** some agent shells on the M1 Mac run under Rosetta (x86_64), so `swift build` makes an x86_64 binary. The `--app-store` branch in `scripts/make-app.sh` now detects this (`sysctl.proc_translated`) and re-runs itself with `arch -arm64`. Check `lipo -info` shows `arm64`. The store build is arm64 only: Apple allows Mac App Store apps that require macOS 13 or later to drop Intel (September 2026).

The signed output is `.build/app-store/Offload Photos.pkg` (arm64, version 1.0.0 build 1, installs to `/Applications`, min OS 13.0). Both signatures are verified.

Under the sandbox, `FileManager.default.homeDirectoryForCurrentUser` is the app container (`~/Library/Containers/com.maksimzinovev.Offload/Data`). Its `Pictures` folder is a macOS symlink to the user's real `~/Pictures`, so copies land in the real `~/Pictures/Offload` while the URL contains the container path. `WizardModel.displayPath` abbreviates the container home as `~`, so the UI shows `~/Pictures/Offload`. When installing the local pkg, macOS may relocate the app to an existing `/Applications/Offload.app` with the same bundle ID.

Apple says native macOS apps without restricted entitlements can use the direct App Store route without a provisioning profile. TestFlight requires a profile. [Apple's provisioning profile guidance](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles) · [Packaging and verification](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution)

## Sources

- [App Sandbox configuration](https://developer.apple.com/documentation/xcode/configuring-the-macos-app-sandbox)
- [ImageCaptureCore import and USB guidance](https://developer.apple.com/documentation/imagecapturecore/)
- [Pictures folder permission](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.assets.pictures.read-write)
- [Distribution signing](https://developer.apple.com/documentation/xcode/creating-distribution-signed-code-for-the-mac/)
