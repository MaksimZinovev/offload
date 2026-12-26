# Largest Dynamic Type sizes and VoiceOver labels

Use the person's main task and one recovery path. Record the device, OS, build, language, available width, user settings and exact screens reached. For a review of a design, specify the expected behavior and a test. For a running product, distinguish your own observations from supplied evidence.

## Largest Dynamic Type sizes

1. Establish the default layout, then increase the system text size through the supported range with the screen open. On iPhone and iPad, enable Larger Accessibility Sizes in Settings under Accessibility, Display & Text Size, Larger Text. Try AX1, AX2, AX3, AX4 and AX5. Record the actual sizes reached, including the maximum. A test that stops at the largest standard size misses the accessibility range.
2. Use the narrowest supported screen or window. Repeat with long localized content, the keyboard visible, an error and a sheet when relevant. Verify that text actually grows. Read essential values in full, reach every action and complete or recover the task. Check clipping, overlap, truncation, offscreen controls and lost focus or input after resizing.
3. Look for fixed height rows, single line limits, font caps and controls that shrink text. Treat source matches as leads. Prefer scalable text styles, multiline labels, adaptive stacks, growing containers and scrolling where needed. Retest the same state at the failing size, at maximum and back at default. Preserve visual order and reachable actions.
4. Recheck with VoiceOver enabled at maximum size. If controls moved or collapsed into a menu, confirm that focus follows the new layout and every action remains discoverable.

### Match the target

* iOS and iPadOS. Compare SwiftUI previews using `.environment(\.dynamicTypeSize, .accessibility5)` with the default. For UIKit use the preferred text styles and `adjustsFontForContentSizeCategory` where appropriate. Check the largest category, `.accessibilityExtraExtraExtraLarge`. Confirm the result in the running app. A preview cannot establish interaction behavior.
* watchOS. Use the largest setting on the supported watch size. Check edge clipping, short glances, scrolling and access to the primary action. Record the actual watch setting.
* macOS. Test the largest available system or app text setting, window resizing and accessible scaling where supported. Record limits. Do not assume an iPhone category exists.
* Web. Test 200% text resizing and reflow at 320 CSS pixels. Check keyboard access and VoiceOver in Safari. Record these separately from native Dynamic Type. A browser font multiplier does not reproduce AX5.

## VoiceOver labels

1. Navigate with VoiceOver through every meaningful element in the task, including repeated rows, icons, input fields, errors and custom controls. Compare visible content, the accessibility tree and what you actually hear. Record the expected and observed name, role, value and state separately.
2. Prefer the native name derived from visible text when it is meaningful. For an unnamed icon supply a concise localized action. Distinguish repeated actions by context, such as “Remove blue scarf”. Keep field labels available after entry. A placeholder, automation identifier or hint alone is insufficient evidence of a usable name.
3. Keep the control type and state in traits or values. Avoid a label like “Save button” when VoiceOver already speaks the role. Hide decorative images and duplicate announcements without hiding interactive descendants. Check focus order, grouping and focus restoration after dismissal.
4. Activate each action. For an action button confirm “Play” becomes “Pause” when playback starts. For a toggle keep the label stable and verify the changed value. Confirm errors are announced and reachable, then recover using only VoiceOver.

For SwiftUI, prefer a descriptive `Label` with `.labelStyle(.iconOnly)` when appropriate, or add `.accessibilityLabel` to the control. In UIKit use `accessibilityLabel` on the exposed element. On the web start with semantic elements and associated labels. Confirm the resulting accessible name before adding overrides.

## Evidence and reporting

Return two distinct results per target, **Largest Dynamic Type sizes** and **VoiceOver labels**. Use verified, issue, unknown or inapplicable. State any limits on coverage, even when an issue is confirmed.

* A supplied AX5 screenshot showing a clipped total supports an issue for that state. An ordinary screenshot cannot establish behavior at AX5 or the spoken label of an icon.
* An accessibility tree can establish a missing name. A matching name in the tree alone leaves VoiceOver speech, focus and activation unknown. Provide exact device steps for remaining checks. Never invent a transcript.
* Record the impact, a concrete fix and the same task to repeat. If a test cannot apply, say why and identify the appropriate alternative. Keep store declarations separate from design findings. For a support claim, check all common tasks and the current platform criteria.

## Apple references

* [Larger Text evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/larger-text-evaluation-criteria/) and [VoiceOver evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/voiceover-evaluation-criteria/)
* [SwiftUI accessibility5](https://developer.apple.com/documentation/swiftui/dynamictypesize/accessibility5) and [UIKit maximum category](https://developer.apple.com/documentation/uikit/uicontentsizecategory/accessibilityextraextraextralarge)
* [VoiceOver support](https://developer.apple.com/documentation/uikit/supporting-voiceover-in-your-app) and [UIKit accessibility labels](https://developer.apple.com/documentation/uikit/uiaccessibilityelement/accessibilitylabel)
