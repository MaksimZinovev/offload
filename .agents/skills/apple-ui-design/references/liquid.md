# Liquid mode, optional

Enable only by explicit request. Combine with any surface and light, dark or system appearance. Preserve the default version. Identify the specific navigation or control group that benefits from seeing context behind it. Avoid glass on the reading surface, data tables, forms, nested cards and other content. If no control benefits, explain the tradeoff and offer a scoped preview.

## Native protocol

Build with an SDK that supports the APIs. Inspect standard toolbars, tabs and sidebars before adding effects. Remove conflicting custom fills only in scope. Use regular glass for most controls. Reserve clear glass for media rich backgrounds with legibility protection. Respect system tint and accessibility choices. Use tint sparingly for the primary action. Do not layer glass on glass. For adjacent custom shapes use GlassEffectContainer where available. Keep touch targets and accessibility semantics intact.

On Apple Watch, check the smaller display and reduced luminance first. Keep the primary readout solid and check the standard toolbar before trying any explicit treatment.

This SwiftUI example assumes a modern SDK, a share closure, and the accessibilityReduceTransparency environment value named reduceTransparency.

```swift
@ViewBuilder var shareAction: some View {
    if #available(iOS 26.0, macOS 26.0, watchOS 26.0, *), !reduceTransparency {
        Button("Share", systemImage: "square.and.arrow.up", action: share)
            .buttonStyle(.glass)
    } else {
        Button("Share", action: share).buttonStyle(.bordered)
    }
}
```

For older compilers omit unsupported symbols at build time. Use native UIKit or AppKit controls before custom materials. Respect Reduce Motion when changing shape or position.

## Web protocol

Start opaque. Apply backdrop filtering only inside a support query with an explicitly selected Liquid class. Preserve a strong backing tint, border and visible keyboard focus. Provide a solid option even if the browser lacks preference detection. Disable transparency in forced colors, increased contrast or reduced transparency. Never require animation for feedback. This is a visual interpretation.

## Acceptance

Compare standard and Liquid at the same size. Move white, black and detailed content behind controls while scrolling. Check text and glyph contrast, clipping, scroll edges, touch, hover, keyboard focus, motion, low power performance and fallback with blur unavailable. Revert failing surfaces to opaque and record the reason. See [Apple materials](https://developer.apple.com/design/human-interface-guidelines/materials).
