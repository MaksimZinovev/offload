# Store preflight

Run for iOS, iPadOS, watchOS or Mac App Store review. For a universal purchase check each build. For Catalyst use mac for the Mac build. For a website alone skip store checks. For direct distribution on Mac check Developer ID and notarization separately. Do not apply store only constraints to direct distribution.

## Establish evidence

Identify version, build, platform, store region, minimum OS, distribution, new versus update, features and available artifacts. Compare current [review guidelines](https://developer.apple.com/app-store/review/guidelines/) and [submission deadlines](https://developer.apple.com/support/upcoming-requirements/) with the actual build SDK, Xcode version and planned submission date. Separate deployment target from SDK version. Cite retrieval date. If offline mark current policy unverified.

The examples use paths relative to the skill directory and Python 3.9 or newer. When working in another project, use the full path to the script. Replace the paths with local paths. Use `ios` for iPhone, `ipad` for iPad, `watch` for Apple Watch and `mac` for Mac App Store builds. For universal iPhone and iPad apps run the device check twice, once per family.

```sh
python3 scripts/preflight.py "/path/to/Product.xcarchive" --platform mac
python3 scripts/preflight.py "/path/to/Product.app" --platform ipad
python3 scripts/preflight.py "/path/to/Workout.app" --platform watch
python3 scripts/preflight.py "/path/to/source" --platform ios
```

## Interpret the JSON

| Check | What the script inspects | What remains to verify |
| --- | --- | --- |
| Bundle | The main app identifier, version, build, package type `APPL`, executable name and presence of a nonempty executable | Check metadata against the store record and launch the actual build |
| Devices | The requested iPhone, iPad or Apple Watch entry in `UIDeviceFamily` | Compare supported devices with the listing and test each family |
| Privacy | Manifest field types, tracking domains, data categories, Boolean link and tracking flags, nonempty purposes and API reason arrays | Match every value to [Apple data categories](https://developer.apple.com/documentation/bundleresources/describing-data-use-in-privacy-manifests) and [approved reasons](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api) for the actual app and its SDKs |
| Permissions | Blank usage description strings and the global arbitrary loads flag | Check for missing permissions, localized descriptions and effective transport settings |
| Entitlements | Debugging rights and the Mac App Sandbox entitlement | Validate the distribution signature and inspect every helper, extension and provisioning profile |

The `coverage` object counts main apps, manifest files, property lists and source entitlement files examined. Only successfully decoded entitlement dictionaries from the main apps count toward `signed_entitlements`. On macOS the script calls `codesign` to read those dictionaries. Missing or unreadable output remains unknown. A mismatched bundle layout skips platform checks. A missing privacy manifest prompts review because applicability depends on API use and SDKs.

For archives the search starts in `Products/Applications`. Source scans can include debug and extension files and can miss generated values. The script skips `.git`, `node_modules`, `.build` and `DerivedData` subdirectories. Inspect excluded dependencies and the final Release export separately.

Exit code 1 indicates a blocking artifact issue. Code 2 indicates invalid input. Code 0 still requires manual review. Never run or upload an untrusted binary as part of static inspection. Redact secrets and test credentials. With screenshots alone, do visual checks and mark unavailable evidence unknown.

## Required human and agent review

Record applicability for every row. Follow live exceptions by region, category and entitlement. Use the section numbers as navigation hints and verify current text before labeling a policy violation.

| Scope | Evidence and test | Guideline |
| --- | --- | --- |
| Release build | Clean install and upgrade from previous supported build. Exercise launch, deep links, network loss, offline recovery, denied permissions, purchase and logout. Check crash logs, production endpoints, working support and privacy links, no placeholders. | 2.1 |
| Reviewer access | Test full feature access with the supplied demo path, live backend, region, MFA instructions, sample QR or hardware steps. Put access details only in private review notes. Explain unusual capabilities. | 2.1, 2.3 |
| Listing | Compare name, descriptions, previews, screenshots by device, app icons, localization, purchase disclosure, age rating, content rights and support contact to actual behavior. Check export compliance and applicable regional declarations in App Store Connect. | 2.3, 5.2 |
| Platform | Verify public API use, energy, memory, background modes, executable downloads, entitlements and appropriate device support. Check useful functionality beyond a thin website, copied UI or duplicate submissions. | 2.4, 2.5, 4.1, 4.2, 4.3 |
| Personal data | Map each data flow through app, backend, analytics and SDKs. Compare recipient, purpose, retention, deletion and tracking to privacy answers and accessible policy in app and listing. Confirm explicit permission before disclosing personal data to third party AI where required. Test refusal. | 5.1 |
| Permissions | Check usage descriptions in every language against actual protected API usage. Verify just in time prompts and restricted state. Check ATT before applicable tracking, including SDK startup. Test declined consent. | 5.1.1, 5.1.2 |
| SDKs | Inventory embedded SDK versions. Compare required signatures, manifests, tracking domains and approved reasons against the current Apple lists. Generate Xcode privacy report. Verify actual use matches each declaration. Never invent reasons. | Apple privacy documentation |
| Accounts | Verify access without unnecessary login. If creation exists test in app deletion initiation through completion. For applicable third party primary login check equivalent privacy preserving login under current exceptions. | 4.8, 5.1.1 |
| Payments | Classify digital goods versus physical services, region and exceptions. Verify required payment route, restore for restorable items, pending, cancellation, renewal price, duration, terms and subscription management. Test in sandbox. | 3.1 |
| Community | For user content verify filtering, reporting, timely moderation, blocking and contact. Check child safety, parental gates, ads, regulated products, health claims and rights when applicable. | 1.2, 1.3, 1.4, 5 |
| Accessibility | Run [largest Dynamic Type sizes and VoiceOver labels](accessibility.md) separately across common tasks on each target. Verify any support claims against current criteria. Keep design findings separate from store requirements. | Apple accessibility documentation |

### iPhone and iPad

Compare UIDeviceFamily, supported orientations, launch, icon assets, minimum OS and screenshots to the supported devices. Exercise the smallest supported phone and iPad windows when applicable. Check extension targets, notification actions, permission denial, background transitions and restoring navigation. Validate each embedded target's provisioning and capabilities. Check tracking consent through a first install.

### Apple Watch

With `--platform watch` the checker looks for a watch app directly or in an archive, including a phone application's `Watch` directory and app wrappers. It uses supported platforms, device family and watch target markers to identify the bundle. If it finds no clear target or several candidates, it records unknown. Point it at the specific watch app to narrow the scope.

For a single candidate it inspects the selected watch bundle and its descendants. It reviews device family 4, device platform, the Watch app marker and any supplied companion identifier. If the parent build is missing it cannot compare identifiers. An absent companion is valid for a standalone app.

Use the [watchOS review](watch.md) for standalone, independent and dependent configurations. Inspect the intended Watch product. Verify phone and watch pairing, signing and extension capabilities against the release target. Review the companion app separately when one ships. Verify the store listing and test reduced luminance, interruptions and disconnected use on a device.

### Mac App Store

Review every clause of 2.4.5. Verify App Sandbox on the signed main app and appropriate sandbox or inheritance for each helper. Compare network, file, camera, microphone, app groups and other entitlements to actual functionality. Test user selected files after relaunch and denied access. Check installation via the store, self containment, absence of external update mechanisms, unauthorized login items, privilege elevation, extra code installers and incompatible licensing prompts. Test quitting and relaunch, menu commands and supported architectures on a clean user account. Notarization alone does not establish store readiness.

### Finish

Use Xcode Organizer validation for the exact archive when available and authorized. Record any processing warnings provided by App Store Connect. Never submit automatically. Follow [report format](report.md) and rerun failed cases after changes.
