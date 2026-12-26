# Shared review protocol

Start with the content people came for. Name one dominant action per decision. Prefer a clear label over a tooltip. Use familiar symbols for familiar actions, include accessible names and do not rely on color or motion. Keep data and controls visually distinct. A hidden swipe, hover or long press needs an obvious alternative.

## System behavior

* Use native text styles, semantic foregrounds, backgrounds and separators. Test supported appearances and increased contrast. On Apple Watch include reduced luminance where supported. Avoid embedding fonts or redistributing Apple assets without appropriate rights. Use system symbols through supported platform APIs, with fallbacks.
* On supported systems let standard navigation, toolbars and controls adopt Liquid Glass automatically. Keep content legible on its own layer. Avoid stacked translucent panels, especially over moving media. Inspect scroll edges, bright images and Reduce Transparency with an opaque fallback. Use standard materials on older systems.
* Start with platform defaults. Apple’s [accessibility table](https://developer.apple.com/design/human-interface-guidelines/accessibility) gives default and minimum control sizes in points. iPhone, iPad and Apple Watch use 44 × 44 and 28 × 28, Mac 28 × 28 and 20 × 20. Aim for the default, increase space for frequent actions, measure the interactive region and check adjacent hit areas. These are design checks. Web uses CSS pixels.
* Use motion for continuity or feedback. Preserve spatial context, support interruption and replace large movement with a short fade or instant transition under Reduce Motion. Pair sound with visible feedback. Allow pausing extended automatic motion.
* At large text sizes let actions stack, titles wrap and cells grow. Try long localized strings, right to left layout, pluralization and locale specific dates and amounts. Retain typed values after validation errors. Reserve destructive confirmation for meaningful loss and offer undo where practical.

## Verification sequence

Run the [largest text and VoiceOver checks](accessibility.md) on the main task and one recovery path. Repeat after the user changes text size with the screen open. Record which screens, settings and states you actually checked.

Run the main task with VoiceOver and then with the appropriate keyboard, switch or touch input. Check name, role, value, reading order, adjustable actions, focus restoration and announcement of meaningful changes. Hide decorative elements. Avoid reading a timer every second. Test keyboard dismissal, progress, cancellation and retry. Check color differentiation and reduced motion with real settings.

For native apps use Accessibility Inspector and, where supported, an XCTest UI test with `try app.performAccessibilityAudit()` on each important screen after reaching a stable state. Inspect findings individually. Automated audits do not exercise the full task. For claims in App Store Connect test Apple's current evaluation criteria across **all common tasks** per supported device. Document exceptions and unknowns.
