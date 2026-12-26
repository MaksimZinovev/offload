# Apple Watch

Start with the question someone needs answered when they raise their wrist. Put the answer, its state and the most likely action on the first screen. A watch can complete its own short task. Identify which parts need an iPhone, network, account or sensor. See [Designing for watchOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-watchos).

## A concrete flow

For an interval timer, show the current exercise, time remaining and a large Pause button. A paused timer shows Resume in the same place. Keep detailed trends on a separate screen. Put an intentional confirmation before ending a session if it would discard work.

    Active                Paused                Wrist lowered
    Squats                Squats                Neutral session state
    00:29                 00:29                 No private measurements
    Pause                 Resume                No decorative animation

Derive time from the session clock. A display refresh must never advance the workout by itself. Recompute the correct interval on return. Test lowering the wrist just before an interval ends and returning after it changes. Check that the new interval is correct and that feedback does not repeat.

## Input and layout

* Prefer short vertical lists and platform controls. Use [Digital Crown](https://developer.apple.com/design/human-interface-guidelines/digital-crown) rotation for scrolling or adjustment. Keep the active value visible, avoid competing scroll and adjustment gestures, and offer an accessible alternative. Crown presses belong to the system.
* Check the smallest and largest supported cases, curved edges, the system time and longer localized labels. Allow secondary details to scroll. Keep the main action reachable when text grows.
* Start with the system font and Dynamic Type. Test larger text, Bold Text and VoiceOver. The [HIG control table](https://developer.apple.com/design/human-interface-guidelines/accessibility) gives a default of 44 × 44 points and a minimum of 28 × 28 points. Check the tappable region and surrounding space.
* Pair a meaningful haptic with a visible result. Test with sound off. Announce state changes without reading every timer tick. Check Reduce Motion and the selected wrist orientation on hardware.
* On supported devices test [Always On](https://developer.apple.com/documentation/watchos-apps/designing-your-app-for-the-always-on-state) with the feature enabled and disabled. During reduced luminance, hide sensitive health or financial data, simplify precision and remove motion that suggests live updates. Test a return from the background separately.
* For complications, Smart Stack widgets and notifications, show a useful summary, handle stale data and open the intended context. Check privacy when locked. Do not promise continuous refresh. Silence or deny notifications and repeat the core task.

## App relationships and submission

Determine the actual product relationship from the target settings, archive and release description. A paired app can still operate independently. See [Apple's independent app guide](https://developer.apple.com/documentation/watchos-apps/creating-independent-watchos-apps).

| Product | Test |
| --- | --- |
| Watch app without an iPhone app | Install and finish setup directly on Apple Watch. Check sign in, permissions, data loading and recovery without phone setup. |
| Independent watch app with an iPhone app | Launch before installing the phone app. Change data on both devices, reconnect and check that updates merge once. |
| Watch app that depends on iPhone | Verify first launch without the phone, explain the dependency, reconnect and resume. Avoid endless loading or repeated prompts. |

For preflight choose `--platform watch`. If a companion ships, review the phone build separately with `--platform ios`. Check signing, app groups, health permissions and background sessions where relevant. Inspect the Watch icon, screenshots, supported cases and description against the [App Store Connect instructions](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-watchos-app-information). Include applicable phone screenshots when the product also ships on iPhone.

Record the watch model, watchOS version, pairing state and connectivity. Treat haptics, physical Crown interaction, wrist transitions, reliable delivery and power use as unverified without corresponding hardware tests.
