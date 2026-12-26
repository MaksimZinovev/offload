## Intent

Okay, we need to build a concise checklist of what needs to be done to go from current version of Offload app to a published application in App Store where users can find it, download and start using

Some of the reference links I found in my bookmarks that could be helpful

- [ShivaBhattacharjee/Tokokino: Browser-based screenshot & video beautifier — backgrounds, device frames, shadows, text and annotations, exported on-device as PNG, WebP, or MP4](https://github.com/ShivaBhattacharjee/Tokokino)
- [CristianOlivera1/openvid: Create professional demos and 3D mockups in seconds, directly in your browser](https://github.com/CristianOlivera1/openvid)
- [https://github.com/developrstudio-xyz/Apple-Design-Agent.](https://github.com/developrstudio-xyz/Apple-Design-Agent) Use it to design, build and review interfaces for iPhone, iPad, Mac, Apple Watch and responsive websites. Prepare for submission
- [liamrosenfeld/Iconology: Easily import, modify, and export icons (for Xcode and more)](https://github.com/liamrosenfeld/Iconology)
- [DarkRader/macicon: Generate, customize, and apply Apple continuous-curvature squircle app icons on macOS](https://github.com/DarkRader/macicon)
- See docs/apple-icon-design.md

## Current State

**Last updated:** 2026-12-26 (public web pages published)

**Active feature:** First Mac App Store release

## Status

### What's Done

- [x] Confirmed the baseline from the repo. Offload v0.3.0 ships as an ad-hoc signed GitHub DMG. It targets macOS 13 and later and uses `com.maksimzinovev.Offload` as its bundle ID. The current packaging scripts assemble a debug app and a DMG.
- [x] Read Apple's submission requirements and checked the bookmarked tools. Tokokino and openvid were accessible. The GitHub connector resolved Apple Design Agent after the initial web lookup failed, and the Git installer added its `apple-ui-design` skill to the repo.
- [x] Added skill `.agents/skills/app-store-review` . Use it to evaluate code against Apple's App Store Review Guidelines. Use this skill when reviewing iOS, macOS, tvOS, watchOS, or visionOS app code (Swift, Objective-C, React Native, or Expo) to identify potential App Store rejection issues before submission.

### What's In Progress

- [x] Confirmed with Maksim that Apple Developer Program membership and App Store Connect access are active.
- [x] Signed in to App Store Connect. The selected team is LIFELIKO PTY LTD. Its Apple Developer Program License Agreement shows as accepted.
- [x] Registered and verified the explicit bundle ID `com.maksimzinovev.Offload` in the LIFELIKO PTY LTD developer account.
- [x] Created [Offload Photos](https://appstoreconnect.apple.com/apps/6850986958/distribution) in App Store Connect. Apple ID `6850986958`, platform macOS, primary language English (Australia), bundle ID `com.maksimzinovev.Offload`, SKU `offload-macos`, and Full Access. App Store Connect disabled Limited Access. The macOS version shows **Prepare for Submission**.
- [x] Saved the free launch price in [Pricing and Availability](https://appstoreconnect.apple.com/apps/6850986958/distribution/pricing). Kept the default U.S. base storefront and verified the $0.00 price schedule after reloading. The pricing table covers 175 countries and regions.
- [x] Set and verified launch availability for Australia, Canada, New Zealand, the United Kingdom, and the United States. All five show **Available on App Release**. [Saved App Store availability](https://appstoreconnect.apple.com/apps/6850986958/distribution/pricing/availability)
- [x] Built a separate ad-hoc signed sandbox test app from `2d3d28a` on macOS 26.5.2. The temporary bundle ID is `com.maksimzinovev.Offload.SandboxTest`. Verified the App Sandbox, USB, folder, and Photos Library permissions in its signature. The Mac reports an iPhone over USB.
- [x] Maksim confirmed the sandbox test app detected his unlocked, trusted iPhone and finished loading its photo count.
- [x] Maksim verified a real iPhone export to the default destination. The files appeared in Finder at `/Users/maksim/Pictures/Offload/2026/12`, outside the sandbox container.
- [x] Maksim used Browse to select the new folder `/Users/maksim/Desktop/offload`. The iPhone photos appeared there in Finder, and he left the originals on the phone.
- [x] Maksim verified optional deletion with a batch of 10 photos. He moved one Mac copy from `/Users/maksim/Pictures/Offload/2026/12` to `/Users/maksim/Downloads/move` before confirming. Offload reported 9 deleted and 1 not deleted. Maksim confirmed the original without its copy in the destination stayed on the iPhone and the other nine Mac copies remained in the destination.
- [x] Received the independent sandbox-plan review. It confirmed the trial permissions and identified work for the final binary and privacy policy. Repeat independent review on the signed release candidate.
- [x] Built the optimized iPhone-only candidate with `sh scripts/make-app.sh --app-store`. The candidate is `.build/app-store/Offload Photos.app` with the registered bundle ID. Verified that it links ImageCaptureCore and excludes PhotosExportCore, Photos.framework, and the developer mode switches. A separate package directory preserves the root `Package.resolved`.
- [x] The independent implementation review caught a store-only compilation error and a lockfile change during the first build. Both were corrected and independently rechecked against the rebuilt bundle.
- [x] Maksim confirmed **Offload Photos Store Test**, the ad-hoc signed copy of the optimized iPhone-only candidate, detected his iPhone and copied a fresh batch. He left the originals on the phone. The build was opened with the old developer overrides and did not create a snapshot ready file.
- [x] The independent privacy review found no third-party SDK or app data collection in the native macOS candidate. Apple's required-reason declaration guidance does not list native macOS. The code supports **Data Not Collected** for App Store Connect. [Apple privacy manifest scope](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files) · [App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)
- [x] Added a store-only Privacy Policy menu item and clarified the photo access message for iPhone import. Expanded the local README policy to cover on-device processing, local error logs, and deletion. The menu now points to the live policy page.
- [x] After the peer review, aligned the bundle and the App Store Connect draft at version **1.0.0**. The bundle is build **1**. Verified the version persisted after reload.
- [x] Checked the App Store Connect and Apple Developer status (read-only). The **Free Apps Agreement** is Active (22 Dec 2026 – 4 Oct 2027). The **Paid Apps Agreement** shows **New**, which is not needed for a free app. Version 1.0.0 is **Prepare for Submission** with no screenshots and no uploaded build. The listing fields (description, keywords, Support URL, Marketing URL, copyright) are empty. The certificate creation menu offers **Apple Distribution**, **Mac App Distribution**, and **Mac Installer Distribution**. Only the **Developer ID Application** certificate exists now.
- [x] Created both Mac App Store signing certificates on 2026-12-26 and added them to the login Keychain. A test sign with `codesign` passed, and the chain verifies to **Apple Root CA**. The identities are ready for the signed build.
- [x] Added `ITSAppUsesNonExemptEncryption` = false to the store build only (in `scripts/make-app.sh --app-store`). Rebuilt the store app, signed it with Apple Distribution (Hardened Runtime + the five sandbox entitlements), and built the signed installer package with `productbuild`. Output: `.build/app-store/Offload Photos.pkg` (382 KB). Verified the app, the package signature, and the app inside the expanded package. The app is **arm64 only**; Apple now allows Mac App Store apps that require macOS 13 or later to drop Intel (September 2026).
- [x] Wrote the public web pages in `site/`: marketing page (`site/index.html`), support page (`site/support/index.html`), privacy policy (`site/privacy/index.html`), shared `style.css`, `screenshot.png`, `icon.png`. Added `.github/workflows/deploy-pages.yml` (manual `workflow_dispatch` only, uploads `site/`). **Published** in commit `5d8d0f4`; Pages source is **GitHub Actions**; workflow run 51922709823 succeeded; all three live URLs and assets return 200.

### Public pages (for future agents)

- Live URLs (verified 2026-12-26, HTTP 200): `https://maksimzinovev.github.io/offload/`, `https://maksimzinovev.github.io/offload/support/`, `https://maksimzinovev.github.io/offload/privacy/`. Assets: `/style.css`, `/icon.png`, `/screenshot.png`.
- GitHub Pages is enabled for the `offload` repo with **GitHub Actions** as the source. Deploy by running the **Deploy GitHub Pages** workflow manually (`gh workflow run deploy-pages.yml --ref main`). It does not run on push. Only the `site/` folder is served; repo docs and code are not published.
- [x] Updated the app menu privacy link in `Sources/Offload/OffloadApp.swift` to `https://maksimzinovev.github.io/offload/privacy/`, rebuilt, re-signed the app, and remade the package. Verified the URL string is in the signed binary and the old link is gone.
- Still to do: set the Support, Marketing and Privacy URLs in App Store Connect.
- [x] Installed two project-level skills from skills.sh into `.agents/skills/`: `app-store-optimization` and `app-store-preflight-skills` (via `npx skills add ... --copy`; `skills-lock.json` changed). Not global. Both passed the automatic audit; the optimization skill has one medium Snyk advisory (markdown lint in its docs).
- [x] Wrote the listing draft at `docs/app-store/listing-draft.md`: name, subtitle (chosen: "Simple iPhone photo transfer"), keywords (92 bytes, validated), promotional text, description, What's New, category, copyright, URLs, App Privacy (Data Not Collected), age rating (4+), and the six-section review notes. Open: review phone and video link, and the hardware-only review risk (the store build has no demo mode).
- [x] Documented positioning in the draft: primary audience is non-expert Mac owners who want a simple guided iPhone photo copy, secondary is cautious and privacy-minded users. Standout is the guided five-step flow, byte-size copy check, optional confirmed delete, and no account or uploads. The subtitle uses "transfer" because "photo copy" reads like "photocopy"; "copy" moved to keywords.
- [x] Entered and verified after reload in App Store Connect: App Information name Offload Photos, subtitle Simple iPhone photo transfer, primary category Photo & Video, secondary Utilities; Age Ratings all None/No, calculated 4+ (172 countries or regions); Version 1.0.0 page promotional text, description, keywords, Support URL, Marketing URL, copyright, version 1.0.0; App Privacy Privacy Policy URL and Data Not Collected published; App Review contact Maksim Zinovev, mzn.appstore@fastmail.com, and phone saved (phone not stored in repo). Review notes, screenshots, and the build are still not added.
- Use the same URLs in App Store Connect: Support URL `/offload/support/`, Marketing URL `/offload/`, Privacy Policy URL `/offload/privacy/`.
- The marketing page has an HTML comment placeholder for the Mac App Store link. Add it after the app is live. The page currently says the app is free and does not claim store availability.
- `README.md` Privacy section still points support to GitHub. The site policy uses the support email `mzn.appstore@fastmail.com`. Keep them consistent if you edit one.

### Store build and package (for future agents)

- Build command: `sh scripts/make-app.sh --app-store`. **Trap (fixed):** some agent shells on this M1 Mac run under Rosetta (x86_64), so `swift build` made an x86_64 binary. The `--app-store` branch now detects a Rosetta shell (`sysctl.proc_translated`) and re-runs itself with `arch -arm64`. Check `lipo -info ".build/app-store/Offload Photos.app/Contents/MacOS/Offload"` shows `arm64` before signing. Do not upload an x86_64-only build.
- Sign the app: `codesign --force --sign 26D5D3F01088ED5E2B2E95219946ABBCB0EBC3E6 --options runtime --timestamp --entitlements scripts/Offload-AppStore.entitlements ".build/app-store/Offload Photos.app"`.
- Build the package: `productbuild --sign E6D5685E68592CED90D7E4C952F26A1E6BC5340C --component ".build/app-store/Offload Photos.app" /Applications ".build/app-store/Offload Photos.pkg"`.
- Signed app facts: identifier `com.maksimzinovev.Offload`, version 1.0.0, build 1, team `W628YFAY45`, arm64, Hardened Runtime, 5 sandbox entitlements, `ITSAppUsesNonExemptEncryption` false, `LSMinimumSystemVersion` 13.0.
- Package facts: installs to `/Applications`, min OS 13.0, `hostArchitectures="arm64"`, no scripts. Verify with `pkgutil --check-signature` and `codesign --verify --strict` on the app inside `pkgutil --expand-full`.

### Signing identities (for future agents)

All private keys live **outside the repo** in `~/.offload-signing/` (folder mode 700, keys mode 600). Never commit them. That folder has a `README.txt` with restore and sign commands.

| File | Purpose |
| --- | --- |
| `apple-distribution.key` / `.csr` / `.cer` / `.pem` | App code-signing certificate |
| `mac-installer-distribution.key` / `.csr` / `.cer` / `.pem` | Installer package certificate |
| `AppleWWDRCAG3.cer` | Intermediate certificate (issuer of both), imported in the login Keychain |

The Apple portal calls the certificate types **Apple Distribution** and **Mac Installer Distribution**. The actual Keychain identity names are:

- `Apple Distribution: LIFELIKO PTY LTD (W628YFAY45)` — SHA-1 `26D5D3F01088ED5E2B2E95219946ABBCB0EBC3E6` — signs the `.app`
- `3rd Party Mac Developer Installer: LIFELIKO PTY LTD (W628YFAY45)` — SHA-1 `E6D5685E68592CED90D7E4C952F26A1E6BC5340C` — signs the `.pkg`
- Existing `Developer ID Application: LIFELIKO PTY LTD (W628YFAY45)` — SHA-1 `C4ADE0DB253E58994CB40649AD10FA6384EAF420` — GitHub DMG only, not the store

Both new certificates expire on 2027-12-26. The CSRs were made with `openssl` (emailAddress `mzn.appstore@fastmail.com`, CN `Maksim Zinovev`, C `AU`).

Notes for the next agent:

- OpenSSL 3 makes PKCS#12 files that macOS `security import` rejects with "MAC verification failed". Use `openssl pkcs12 -export -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1 ...`, then `security import` with `-T /usr/bin/codesign` (app) or `-T /usr/bin/productbuild -T /usr/bin/pkgbuild` (installer).
- Verify with `security find-identity -v -p codesigning` (app identity) and `security find-identity -v` (also shows the installer identity; `-p codesigning` filters it out).
- No provisioning profile is needed for the five sandbox entitlements; they are unrestricted entitlements.
- No embedded frameworks/dylibs were found in the app bundle; check `otool -L` again before signing. Apple's guide says do not sign with `--deep`.
- Before signing, add `ITSAppUsesNonExemptEncryption` = `false` to the store `Info.plist` (export compliance; avoids a Transporter prompt). This is not added yet.
- Sign command: `codesign --force --sign 26D5D3F0... --options runtime --timestamp --entitlements scripts/Offload-AppStore.entitlements ".build/app-store/Offload Photos.app"`, then `productbuild --sign E6D5685E... --component ".build/app-store/Offload Photos.app" /Applications Out.pkg`.

### What's Next

1. [x] Confirm whether any agreements are pending for the selected free launch. (Free Apps Agreement is Active. Paid Apps Agreement is not signed and not required for a free launch.) [App Store Connect workflow](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-workflow/)
2. [x] Build and sign a Mac App Store release with App Sandbox enabled. Done: `ITSAppUsesNonExemptEncryption` added, app signed with Apple Distribution, signed installer package built and verified. Output: `.build/app-store/Offload Photos.pkg`. The sandbox default destination `~/Pictures/Offload` was verified earlier in the sandbox test.
3. [ ] On a fresh install of the sandboxed build, use a real iPhone and disposable photos to test discovery, copy, verification, and optional deletion. Check the default and a chosen destination, and confirm the supported macOS versions, including macOS 13 if retained.
4. [ ] Prepare the listing name, description, keywords, category, icon, Mac screenshots, support URL, privacy policy, privacy disclosures, and age rating. Capture screenshots from the final UI at an accepted 16:10 size such as 2560 × 1600. [Listing fields](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/) · [Screenshot specs](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) · [App privacy](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/)
5. [ ] Film the Mac and connected iPhone in use for App Review. Include reviewer instructions for connecting and unlocking the phone, copying photos, and trying optional deletion with disposable photos. [Hardware review requirements](https://developer.apple.com/help/app-review/before-submitting-for-review/complete-review/)
6. [ ] Upload and select the signed build, complete Apple's submission questions, and submit for review. Resolve any review feedback. After approval and release, find the listing in the Mac App Store, install it from there, and verify a first copy with a real iPhone. [Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds) · [Submit an app](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app)
7. [ ] Back up the signing folder `~/.offload-signing/` to an encrypted place (password manager attachment or encrypted disk). Maksim will do this later. Without a backup, losing this Mac requires revoking and recreating the certificates.

## Blockers / Risks

- [ ] The supported SwiftPM route uses the new Apple Distribution identity for the app, the Mac Installer Distribution identity for the package, and Transporter for delivery. `codesign` and `productbuild` are available. Transporter has not been installed, and the installed Command Line Tools do not provide `altool`. [Apple signing](https://developer.apple.com/documentation/xcode/creating-distribution-signed-code-for-the-mac/) · [Apple packaging](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution)
- [ ] The existing DMG does not prove that iPhone access, folder access, or optional deletion work in the required sandbox. Verify these before preparing final screenshots.
- [ ] Update the app menu privacy link to the live policy URL, re-sign the app and package, and set the listing URLs. Verify each URL loads, update the app menu privacy link, check the photo permission message on a fresh install. [App Review Guidelines, section 5.1.1](https://developer.apple.com/app-store/review/guidelines/)
- [x] Enabled GitHub Pages for the `offload` repo (GitHub Actions source) and ran **Deploy GitHub Pages** (run 51922709823, success). The live URLs return 200. Maksim supplied `mzn.appstore@fastmail.com` for the support page. The email can be updated on the page while keeping the same Support URL in App Store Connect.

## Decisions Made

- Ue `ego-browser` skill for accessing Apple Connect account. Ask user for help or clarifications when needed. Always ask permissions before risky actions. 
- The intended deliverable is a concise path from the current GitHub release to a public Mac App Store listing. Any changes to macOS support are still open.
- Maksim approved **Offload Photos** as the store name after Apple reported that **Offload** was already in use.
- Maksim approved a free download at launch.
- Maksim approved starting with five storefronts for the English listing and support. Apple allows storefronts to be added later. [App availability](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-for-your-app-on-the-app-store/)
- Maksim requested an independent agent peer review when preparing the submission and checking Apple requirements.
- Maksim approved the iPhone-over-USB workflow as the only import workflow for the first store release. The GitHub edition keeps Mac Photos Library export and the existing development modes.
- Store build is **arm64 only** (Apple silicon). Apple allows Mac App Store apps that require macOS 13 or later to drop Intel (September 2026). The app still targets macOS 13.0. The earlier tested candidate was arm64.
- App support email: `mzn.appstore@fastmail.com`.

## Files Modified This Session

- `agents/progress-prepare-app-store-submission.md` records the baseline, checklist, and open items.
- `.agents/skills/apple-ui-design/` contains the upstream Apple Design Agent skill.
- `docs/app-store/sandbox-build.md` records the trial permissions, signing approach, and iPhone test steps.
- `scripts/Offload-AppStore.entitlements` records the five permissions from the sandbox test signature for distribution signing.
- `~/.offload-signing/` (local, not in repo) holds both private keys, CSRs, `.cer` files, the intermediate certificate, and `README.txt`. Do not commit this folder.
- `site/` holds the public web pages: `index.html`, `support/index.html`, `privacy/index.html`, `style.css`, `screenshot.png`, `icon.png`.
- `.github/workflows/deploy-pages.yml` deploys `site/` to GitHub Pages when run manually.

## Evidence of Completion

- [x] Repo and referenced Apple documentation checked for the draft checklist.
- [x] `sh scripts/check.sh` passed with 16 tests. The initial restricted run could not access Swift's caches or start the Swift package sandbox.
- [x] `sh scripts/make-app.sh`, `codesign --verify --strict`, and the sandbox test bundle's `--selftest` completed successfully. The self-test reported 12 passed, 0 failed.
- [x] Local sandbox test on macOS 26.5.2 covered real-iPhone discovery, export to both destinations, and deletion with a missing copy. User screenshots show the [confirmation](../../../Pictures/Screenshots/Xnapper-2026-12-23-16.16.13.png) and [9-of-10 result](../../../Pictures/Screenshots/Xnapper-2026-12-23-16.16.30.png).
- [x] After the store build split, the GitHub edition passed 16 tests and 12 bundle self-tests. Captured 10 light and dark wizard screenshots and 10 additional state captures. Inspected all 10 main screenshots. The root dependency pin remained unchanged.
- [x] After the privacy changes, rebuilt the store candidate, verified its version and bundled privacy link, and matched the signing permissions against the test signature. The GitHub build passed 16 tests and 12 self-tests. Inspected 10 main snapshots.
- [x] Created the Apple Distribution and Mac Installer Distribution certificates, imported them with the WWDR G3 intermediate into the login Keychain, and verified a test signature with `codesign --verify --strict` (chain: Apple Distribution → WWDR CA → Apple Root CA).
- [x] Signed store build and installer package: `codesign --verify --strict` passed on `.build/app-store/Offload Photos.app` (arm64, Apple Distribution, Hardened Runtime, 5 entitlements); `pkgutil --check-signature` passed on `.build/app-store/Offload Photos.pkg`; the app inside the expanded package re-verified. Package installs to `/Applications`, min OS 13.0, `hostArchitectures=arm64`.
- [x] After the export-compliance change: `sh scripts/check.sh` passed (16 tests); `sh scripts/make-app.sh` + `.build/Offload.app/Contents/MacOS/Offload --selftest` passed 12/0; root `Package.resolved` unchanged; source `Info.plist` has no release metadata keys.
- [x] Published the web pages from commit `5d8d0f4` through GitHub Pages (Actions source, workflow run 51922709823 success). Live checks: all three pages and three assets return 200; titles and the support email are present.
- [x] Updated the privacy menu link to the live policy page, rebuilt the store app, re-signed it with Apple Distribution, and remade `.build/app-store/Offload Photos.pkg`. Binary now has the new URL and not the old one. `sh scripts/check.sh` passed (16 tests); `sh scripts/snap.sh /tmp/offload-shots/privacy-link` captured 10 light/dark snapshots, all looked correct.
- [x] Installed the signed package through Installer (relocated to `/Applications/Offload.app`, display name Offload Photos) and tested with a real iPhone. Maksim confirmed detection, copy, files, and the Privacy Policy menu all worked. He noticed Step 3 listed `~/Pictures/Offload` in the side panel and the container path in the right panel. Root cause: sandbox home is the container, and `Data/Pictures` is a symlink to the real `Pictures`; files are in the real folder. Fixed `WizardModel.displayPath` to abbreviate the home directory as `~` (so both panels show `~/Pictures/Offload`), added self-test `display-default-path`, rebuilt, re-signed, and remade the package. `sh scripts/check.sh` 16 tests; selftest 13/0; snapshots `/tmp/offload-shots/path-fix` inspected (10 light/dark).
- [x] Maksim noticed the real-device `total size` and `date range` fields showed `…`. Derived them from the loaded catalog (`ICCameraFile.fileSize` and `creationDate`) for the overview and the selected block (selected videos too), with pure helpers in OffloadKit (`DeviceFacts`) and two tests. Demo values stay unchanged. `sh scripts/check.sh` 18 tests; selftest 13/0; demo snapshots `/tmp/offload-shots/stats` inspected (10); store app rebuilt, re-signed, package 386K.
- [x] Added more white space between left-panel sections at Maksim's request: `sidebarBlockGap` 12→16 and `foldGap` 8→12 in `Tokens.swift`; updated `design/KIT.md`. `sh scripts/check.sh` 18 tests; selftest 13/0; snapshots `/tmp/offload-shots/sidebar-gap` inspected (10), build stamp still fits at 760×560. Store app rebuilt, re-signed, package remade.
- [x] Reinstalled the latest signed package and retested with a real iPhone: Maksim confirmed Step 3 shows `~/Pictures/Offload` in both panels, the Overview and Selected `total size` / `date range` fields now show values, and the left-panel section spacing looks good. Installed binary hash matches the built app (Apple Distribution, version 1.0.0 build 1).
- [ ] Listing screenshots, hardware review video link and review notes, upload with Transporter, App Review, and live store install remain pending.

## Notes for Next Session

Use the existing snapshot workflow as a source for listing screenshots once the store build's UI is settled. Tokokino and openvid are optional listing asset tools. Apple's hardware review video needs physical footage.

Resume with the real-iPhone test passed on the installed signed build (except the path display fix needs reinstall). The listing is entered in App Store Connect (name, subtitle, categories, age rating 4+, promotional text, description, keywords, URLs, copyright, App Privacy Data Not Collected, review contact). Next: reinstall `.build/app-store/Offload Photos.pkg` and confirm Step 3 shows `~/Pictures/Offload`, prepare screenshots and the hardware review video, fill review notes, upload the build with Transporter, and submit. Continue to use an independent agent for submission checks. Before submission, run the repo skill `.agents/skills/app-store-review/SKILL.md` against the final code to reduce the risk of rejection (Maksim requested this).
