# Offload Photos listing draft

Version 1.0.0, build 1. Mac App Store, free, launch regions: Australia, Canada, New Zealand, United Kingdom, United States.

Status: the fields below were entered in App Store Connect on 26 December 2026 and verified after reload, except the review notes (need the hardware video link). Screenshots and the build are not added yet. Fields follow the limits in `.agents/skills/app-store-review` and the copy rules in `.agents/skills/app-store-optimization`.

## Audience and standout

- **Primary audience:** Mac owners who are not photo-workflow experts. Their iPhone is full, or they want a local copy, and they do not want to learn Photos, Image Capture, cloud sync, or a busy transfer tool. They want clear instructions and trust that nothing is lost.
- **Secondary audience:** cautious users who want a local copy before deleting from the phone, and privacy-minded users who do not want an account or uploads.
- **What stands out:** one guided five-step path, one job, plain buttons. It checks every copy by byte size before reporting success, and before any delete. Deletion is optional and needs confirmation. No account, analytics, or uploads.
- **Against competitors:** apps like Photo Transfer App and PhotoSync are multi-feature toolboxes. Image Capture is a bare utility. The gap is simple, guided, and honest about whether the copy worked.
- **Subtitle choice:** "Simple iPhone photo transfer" (28 characters) was chosen over "Copy iPhone photos to Mac" and "Copy iPhone photos in 5 steps". It states the ease benefit and keeps the iPhone search term. "Photo copy" reads like "photocopy", so the verb "copy" moved to the keyword field and "transfer" stayed in the subtitle.

## Proposed fields

### App name (30 characters max)

```text
Offload Photos
```

14 characters. No app named Offload Photos showed in a Mac App Store search on 26 December 2026. Confirm the name is free when saving in App Store Connect.

### Subtitle (30 characters max)

Chosen:

```text
Simple iPhone photo transfer
```

28 characters. States the job and the ease benefit. It uses the Apple product name iPhone only to say what the app works with. The preflight skill flags every Apple product name in metadata, so a stricter option without them is:

```text
Photo transfer over USB
```

23 characters. Lower search value, zero Apple marks. Keep it only if the strict trademark rule is preferred.

### Keywords (100 UTF-8 bytes max)

```text
backup,usb,import,export,camera,library,album,folder,storage,delete,save,phone,download,copy
```

92 bytes, 14 terms, all longer than 2 characters, no spaces after commas.

Validation done against the primary category Photo & Video and the chosen subtitle:
- No word repeats from the name (Offload, Photos), subtitle (Simple, iPhone, photo, transfer), or category (Photo, Video).
- No singular and plural forms of the same word.
- No competitor app names, no pricing words, no other platform names.
- 8 bytes left unused.

Keywords were chosen for relevance first, then search value: backup, import, export, camera, library, album, folder, storage, delete, save, phone, download, copy, usb. "transfer" stays out of the keyword field because it is already in the subtitle.

### Promotional text (170 characters max)

```text
Copy photos and videos from your iPhone to a folder on your Mac over USB. Every copy is checked by byte size. No account, no analytics, no uploads.
```

147 characters. Promotional text can change without a new build. No price words.

### Description (4000 characters max)

```text
Plug in your iPhone. Pick the photos. Copy them to your Mac.

Offload Photos copies photos and videos from your iPhone over USB to a folder you choose. It checks every copy by byte size before it reports success. It deletes originals from the phone only when you press Delete and confirm.

What it does
• Copies photos and videos from a connected iPhone over USB.
• Lets you pick the newest photos or whole years.
• Saves files in year and month folders with the camera's original filenames.
• Checks that each copy has the same byte size as the file on the phone.
• Deletes an original from the iPhone only when you press Delete and confirm, and only when the matching copy is in the destination folder.
• Has no account, no analytics, and no upload service.

How it works
1. Connect your iPhone with a USB cable. Unlock it and tap Trust if the phone asks.
2. Select the newest photos or the years you want.
3. Pick a folder, or keep the default Pictures/Offload folder.
4. Export. The app copies each file and checks the copy.
5. Optionally delete the verified originals from the phone.

What you need
• A Mac with Apple silicon.
• macOS 13 or later.
• An iPhone and a USB cable.
• A trusted connection between the phone and the Mac.

Your files stay on your Mac
Offload Photos has no network service and no server. Copies stay in the folder you choose until you move or delete them. Read the privacy policy at https://maksimzinovev.github.io/offload/privacy/.

Download Offload Photos and make room on your iPhone.
```

1521 characters. Plain text, Unicode bullets, no markdown. No price words. No claims that cannot be checked in code or docs. "Apple silicon" is a factual hardware requirement and is flagged by the strict trademark rule; keep it until the review pass decides.

### What's New in This Version (4000 characters max)

```text
First release. Copy photos and videos from your iPhone over USB to year and month folders on your Mac. Every copy is checked by byte size, and originals are deleted from the phone only after you confirm.
```

203 characters. App Store Connect may hide this field on a first version. Keep it ready for the update after launch.

### Categories

- Primary: Photo & Video (Mac App Store genre, matches similar Mac apps).
- Secondary: Utilities (optional).

### Copyright

```text
2026 LIFELIKO PTY LTD
```

### URLs

- Support URL: https://maksimzinovev.github.io/offload/support/
- Marketing URL: https://maksimzinovev.github.io/offload/
- Privacy Policy URL: https://maksimzinovev.github.io/offload/privacy/

All three returned HTTP 200 on 26 December 2026.

### App Review contact

- First name: Maksim
- Last name: Zinovev
- Email: mzn.appstore@fastmail.com
- Phone: saved in App Store Connect (not stored in this repo)
- Demo account: not needed, the app has no account or login.

## App Privacy answers

- Privacy policy URL: https://maksimzinovev.github.io/offload/privacy/
- Do you or your third-party partners collect data from this app? No.
- Result: Data Not Collected. Do not tick any data type.
- Tracking: No. The app has no tracking SDK, no advertising, and no network entitlement.
- Data linked to the user: none.
- Data used for tracking: none.

Reason: the app reads photo names, dates, and sizes from the iPhone over USB and writes copies to the folder the user chooses. It has no account, analytics, ads, upload service, or server. The local `export_errors.log` file stays in the chosen folder and is never sent to the developer. This matches the independent privacy review recorded in `agents/progress-prepare-app-store-submission.md`.

## Age rating answers

Expected result: 4+. Answer None or No to every content question:
- Cartoon or Fantasy Violence: None
- Realistic Violence: None
- Prolonged Graphic or Sadistic Realistic Violence: None
- Profanity or Crude Humor: None
- Mature or Suggestive Themes: None
- Horror or Fear Themes: None
- Medical or Treatment Information: None
- Alcohol, Tobacco, or Drug Use or References: None
- Simulated Gambling: None
- Sexual Content or Nudity: None
- Graphic Sexual Content and Nudity: None
- Guns or Other Weapons: None
- Contests: None
- Unrestricted Web Access: No
- User-Generated Content: No
- Messaging and Chat: No
- Advertising: No
- In-App Purchases: No
- Social media capability questions (added in 2026): No
- Kids Category: No

Check the exact on-screen wording and answer each new question the same way.

## Review notes draft

```text
Review contact: Maksim Zinovev, mzn.appstore@fastmail.com (phone in App Store Connect).

1. Screen recording
[Add link to the hardware review video here.] The recording starts with launching the app and shows the full flow on a Mac with a physical iPhone connected by USB: connect and unlock the phone, trust the Mac, wait for the photo list, select photos or years, pick a folder, export, and use the optional Delete step with confirmation. It also shows any permission prompt that appears on first run.

2. App purpose
Offload Photos copies photos and videos from an iPhone to a folder on the Mac over USB. It checks each copy by byte size. Deletion from the phone is optional, needs a confirmation, and runs only for files with a matching copy in the destination folder.

3. Access instructions and test credentials
No account or login. The app needs a physical iPhone, a USB cable, and an unlocked, trusted phone. Steps: connect the phone; click Refresh if the phone is not listed; wait for the count; select "The last 10 photos" or whole years; pick a destination; Export; optionally press Delete on step 5 and confirm with disposable photos. There are no hidden features or remote flags. The App Store build has no demo or sample mode; it works only with a connected iPhone. Please use the video above if no iPhone is available, or email us to arrange a call.

4. External services
None. No analytics, advertising, accounts, cloud service, or third-party SDK. The app has no network entitlement and does not send data off the Mac.

5. Regional differences
None. The app works the same in all regions.

6. Regulated industry
Not applicable.
```

1625 characters. The six sections follow the preflight new-submission checklist.

## Preflight findings on this draft

Two items need a decision or later input, and one is a review risk:

1. Hardware-only testing risk (medium). The App Store build has no demo mode and no Mac Photos library path, so App Review cannot finish the flow without a physical iPhone over USB. The planned hardware review video is required to show the flow; it is not filmed yet. Options: rely on the video and clear review notes, or later change the store build to include a reviewer demo mode (needs product approval and another signed build). Recommendation: film the video and use review notes, because a demo mode conflicts with the current store boundary.
2. Apple product names in metadata (low). The chosen subtitle and the description name iPhone, Mac, and Apple silicon to explain compatibility. Apple allows this use in practice, and the app really is iPhone-only. The preflight skill uses a stricter rule and will flag them. Alternative subtitle "Photo transfer over USB" has no Apple marks.
3. Placeholders in review notes (open). The phone number is saved; the video link is not filled yet.
4. Name availability (open). No matching Mac app in search, but App Store Connect is the final check.
5. Privacy manifest (checked). No `PrivacyInfo.xcprivacy` file exists. The progress notes record an independent review that Apple's required-reason declaration guidance does not list the native macOS candidate. Reconfirm during upload validation.
6. Category spelling (checked). Mac App Store uses Photo & Video, not Photography.

## What was entered in App Store Connect

Verified after reload on 26 December 2026:
- App Information: name Offload Photos, subtitle Simple iPhone photo transfer, primary category Photo & Video, secondary category Utilities.
- Age Ratings: all questions answered None or No; calculated rating 4+ (172 countries or regions; regional display includes Brazil ALL, Korea 00+).
- Version 1.0.0 page: promotional text, description, keywords, Support URL, Marketing URL, copyright, version 1.0.0.
- App Privacy: Privacy Policy URL saved; Data Not Collected responses published (page shows "Published a few seconds ago by Maksim Zinovev").
- App Review contact: Maksim Zinovev, mzn.appstore@fastmail.com, and phone saved and verified after reload (phone not stored in this repo).
- Not entered yet: review notes (need the video link), screenshots, build.

## What I did not test

- Review notes, screenshots, and the review video are not filled yet.
- Real-iPhone test of the signed build passed on 26 December 2026, including the final path text, stats, and sidebar spacing fixes.

## Sources used

- `.agents/skills/app-store-optimization/SKILL.md` and `references/keyword-research-methodology.md`
- `.agents/skills/app-store-preflight-skills/` (all_apps, macos, metadata and privacy rules)
- `.agents/skills/app-store-review/rules/2-performance.md`
- `site/index.html`, `site/support/index.html`, `site/privacy/index.html`
- `README.md`, `docs/app-store/sandbox-build.md`, `agents/progress-prepare-app-store-submission.md`
- `Sources/Offload/Info.plist`, `scripts/Offload-AppStore.entitlements`
