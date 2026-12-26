# iPhone app

Use SwiftUI, UIKit or equivalent platform semantics. Start from a compact portrait task. Respect safe areas, the keyboard, status regions and the home indicator. Let backgrounds extend where appropriate and keep interactive content clear. Choose a navigation stack for hierarchy, a tab bar for peer destinations, and a sheet for a bounded task with an obvious way out. Preserve each tab's history. Retain standard back behavior and edge gestures.

Example for a workout timer

    Workouts → Session → Summary
    Current exercise, time left, next exercise
    Reset       Pause or Resume       Skip

Keep the main action stable during state changes. Represent progress with a number and a ring. Expose elapsed time as a value, announce interval changes and preserve the timer against interruption. Test backgrounding, device locking, cancelling a reset and resuming a session.

Use text styles and Dynamic Type including accessibility sizes. Shift horizontal buttons to vertical when labels clip. Request permissions only at the feature that needs them. Supply a useful denied path. Verify small and large phones, supported orientations, deep link and back, sheet dismissal with unsaved edits, VoiceOver, text entry and system appearance changes. See [iOS guidance](https://developer.apple.com/design/human-interface-guidelines/designing-for-ios).
