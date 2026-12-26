# Component and appearance guide

Resolve platform, minimum system version, available space, input method, content size and user appearance first. Apple supplies adaptive styles across frameworks. There is no single exhaustive theme switch. Use the relevant platform controls and check their current availability. Keep application tokens semantic so overrides do not fork layouts.

## Appearance matrix

| Setting | Protocol | Verify |
| --- | --- | --- |
| System, default | Inherit environment and accent, including Mac user choices | Switch while a sheet is open |
| Light | System backgrounds, primary and secondary labels, subtle separators | Bright surroundings and white media |
| Dark | System dark surfaces and elevated backgrounds | Shadows, black imagery and dimmed controls |
| Increased contrast | Raise foreground distinction, borders and focus visibility | All enabled states remain clear |
| Differentiate without color | Add shapes, labels and status icons | Success and error in grayscale |
| Reduced transparency | Solid backing instead of decorative blur | Scroll moving content underneath |
| Reduced motion | Static end state or gentle fade | No information lost |
| Bold Text and larger type | System weights, scalable symbols, adaptive stacks | Long labels at largest size |
| Tinted or monochrome icons | Use supported asset variants and system rendering | Inspect light, dark, tinted, clear and default presentations where available |

Combine settings. Keep accessibility preferences in force even when a product has its own theme selector. For standard content materials choose the least distracting system thickness that maintains readability. Only open the Liquid guide for explicit opt in.

## Type

Use SF Pro through the system font on iOS, iPadOS and macOS. Use watchOS system styles for the compact watch display. Use the rounded system design for friendly numeric displays, New York through the serif design for editorial passages, and SF Mono through monospaced system styles for code. Use monospaced digits for changing times and totals. Respect script specific fallbacks. On the web use `system-ui` with a generic fallback, `ui-serif` or `ui-monospace`. Do not ship Apple font files from a design download.

| Purpose | SwiftUI | Web equivalent |
| --- | --- | --- |
| Screen or document | .largeTitle or .title | h1 with bounded fluid sizing |
| Group | .title2 or .headline | h2 or h3 following document hierarchy |
| Reading and fields | .body | 1rem baseline, comfortable leading |
| Context | .subheadline or .callout | supporting paragraph |
| Metadata | .footnote or .caption | legible small text, never sole critical status |

Use UIKit preferred fonts with adjustsFontForContentSizeCategory. Scale custom fonts with UIFontMetrics or relativeTo in SwiftUI. On Mac use AppKit system roles and control sizes. Check line breaks, truncation and changing weights with localized text.

## Component choices

| Need | Choose | Behavior |
| --- | --- | --- |
| Main action | Button with .borderedProminent or platform default action | Verb label, only one prominent action per decision |
| Secondary or cancel | Bordered or plain button | Maintain readable contrast and keyboard access |
| Destructive | Destructive role, explicit object name | Show consequences and undo when possible |
| Destination | NavigationLink or web anchor | Preserve history and expected open behavior |
| On or off | Toggle or switch, Mac checkbox as appropriate | Reflect current value immediately, revert on failure |
| Exclusive choice | Picker, segmented control for a short set, menu for longer choices | Show selection, reserve space for chevron and long labels |
| Numeric input | Stepper, slider or formatted field | Announce value and units, offer precision |
| Search and text | Searchable list, TextField, SecureField, TextEditor | Persistent label, correct keyboard, inline correction |
| Collections | List, grid, table or outline | Stable identities, selection and empty result recovery |
| Feedback | ProgressView, status label or inline validation | Preserve action width during loading, avoid duplicate requests |
| Interruption | Alert for critical decision, sheet for a task, popover for context | Dismiss and restore focus safely |
| Commands | Toolbar, menus, optional context menu | Provide alternatives to gestures, keyboard equivalents on Mac |

Exercise idle, pressed, focused, selected, unavailable, pending, failed and completed as applicable. Use real disabled semantics and explain prerequisites. Test repeated activation and cancellation.

## Icons

For meaningful actions combine a text label and an SF Symbol, as in `Label("Share", systemImage: "square.and.arrow.up")`. Pick familiar metaphors, match weight and scale to neighboring text, verify availability in the SF Symbols app and provide a fallback. Choose monochrome for ordinary commands, hierarchical for depth, palette for controlled emphasis and multicolor for symbols with meaningful intrinsic color. Mirror directional icons when appropriate. Keep decorative icons silent. Provide a localized accessible label for icon only buttons. Keep the hit region larger than the glyph.

For app icons use original artwork, platform masks, layered assets and supported appearance variants. Inspect small sizes, transparency and contrast with Xcode or Icon Composer. Avoid baking in platform masks or using restricted symbols as branding. On web use original or licensed SVG with currentColor and an accessible parent.
