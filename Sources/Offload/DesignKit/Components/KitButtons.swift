import SwiftUI

// Footer button styles — real Buttons keep keyboard shortcuts, focus, and
// disabled semantics. States: rest, hover, pressed, focused, disabled
// (design/KIT.md, "Footer buttons"). `focused` is passed in so the gallery
// or a caller can force the state.

struct KitPrimaryButtonStyle: ButtonStyle {
    var focused = false

    func makeBody(configuration: Configuration) -> some View {
        KitButtonBody(configuration: configuration, kind: .primary, focused: focused)
    }
}

struct KitSecondaryButtonStyle: ButtonStyle {
    var focused = false

    func makeBody(configuration: Configuration) -> some View {
        KitButtonBody(configuration: configuration, kind: .secondary, focused: focused)
    }
}

private enum KitButtonKind {
    case primary
    case secondary
}

private struct KitButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let kind: KitButtonKind
    let focused: Bool

    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        configuration.label
            .kitType(KitType.control)
            .foregroundStyle(kind == .primary ? Ink.onAccent : Ink.text)
            .padding(.horizontal, Metric.controlPadH)
            .frame(minHeight: Metric.controlHeight)
            .background {
                RoundedRectangle(cornerRadius: Metric.controlRadius)
                    .fill(baseFill)
            }
            .overlay {
                if let shade {
                    RoundedRectangle(cornerRadius: Metric.controlRadius)
                        .fill(shade)
                }
            }
            .overlay {
                if kind == .secondary {
                    RoundedRectangle(cornerRadius: Metric.controlRadius)
                        .stroke(Ink.border, lineWidth: 1)
                }
            }
            .overlay {
                if focused {
                    RoundedRectangle(cornerRadius: Metric.controlRadius)
                        .stroke(Ink.accent, lineWidth: Metric.focusRing)
                }
            }
            .opacity(isEnabled ? 1 : Metric.disabledOpacity)
            .contentShape(RoundedRectangle(cornerRadius: Metric.controlRadius))
            .onHover { hovering = $0 }
            .animation(Motion.hover, value: hovering)
    }

    private var baseFill: Color {
        switch kind {
        case .primary:
            return Ink.accent
        case .secondary:
            return (hovering || configuration.isPressed) ? Ink.selection : Ink.card
        }
    }

    private var shade: Color? {
        switch kind {
        case .primary:
            if configuration.isPressed { return Ink.pressShade.opacity(0.10) }
            if hovering { return Ink.highlight.opacity(0.06) }
        case .secondary:
            if configuration.isPressed { return Ink.pressShade.opacity(0.06) }
        }
        return nil
    }
}

/// Fold header press feedback: dims slightly while pressed (the hover fill
/// lives in `KitFoldHeader`). A real Button with a plain-like style.
struct KitFoldPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
}
