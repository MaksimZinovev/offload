import SwiftUI

// Sidebar parts (design/KIT.md: Sidebar panel, Sidebar card, Sidebar section
// header, Value row, Checklist row). Parts read only Ink, KitType, Metric,
// Motion, and KitIcon.

struct KitSidebarPanel<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Metric.sidebarPadding)
        .background {
            RoundedRectangle(cornerRadius: Metric.sidebarRadius)
                .fill(Ink.sidebar)
        }
        .overlay {
            RoundedRectangle(cornerRadius: Metric.sidebarRadius)
                .stroke(Ink.border, lineWidth: Metric.hairline)
        }
    }
}

enum KitDeviceState {
    case none
    case unlocked
    case locked
}

/// The device block: section label + dot + name. A connected phone gets the
/// card frame (mockup 1.3); no phone is unframed.
struct KitDeviceCard: View {
    let state: KitDeviceState
    let name: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Connected devices")
                .kitType(KitType.sidebarSection)
                .foregroundStyle(Ink.sidebarLabel)
            HStack(spacing: 8) {
                Circle()
                    .fill(dotFill)
                    .overlay {
                        if state == .none {
                            Circle().stroke(Ink.secondary, lineWidth: 1)
                        }
                    }
                    .frame(width: Metric.statusDot, height: Metric.statusDot)
                    .accessibilityHidden(true)
                Text(name)
                    .kitType(KitType.sidebarRow)
                    .foregroundStyle(state == .none ? Ink.secondary : Ink.text)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .help(name)
                Spacer(minLength: 0)
            }
        }
        .padding(Metric.sidebarCardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if state != .none {
                RoundedRectangle(cornerRadius: Metric.sidebarCardRadius)
                    .fill(Ink.card)
            }
        }
        .overlay {
            if state != .none {
                RoundedRectangle(cornerRadius: Metric.sidebarCardRadius)
                    .stroke(Ink.divider, lineWidth: Metric.hairline)
            }
        }
    }

    private var dotFill: Color {
        switch state {
        case .none: Color.clear
        case .unlocked: Ink.statusOK
        case .locked: Ink.statusLocked
        }
    }
}

/// Fold header: a real Button with hover fill, pressed dim, focus ring, and
/// the optional busy spinner + "Scanning iPhone…" line.
struct KitFoldHeader: View {
    let title: String
    let busy: Bool
    let open: Bool
    let action: () -> Void

    @State private var hovering = false
    @FocusState private var focused: Bool

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title)
                    .kitType(KitType.sidebarSection)
                    .foregroundStyle(Ink.sidebarLabel)
                    .lineLimit(1)
                if busy {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityHidden(true)
                    Text("Scanning iPhone…")
                        .kitType(KitType.meta)
                        .foregroundStyle(Ink.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(kit: open ? .chevronDown : .chevronRight)
                    .kitType(KitType.chevron)
                    .foregroundStyle(Ink.secondary)
            }
            .padding(.horizontal, Metric.rowInset)
            .frame(minHeight: Metric.foldHeaderHeight)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if hovering {
                    RoundedRectangle(cornerRadius: Metric.controlRadius)
                        .fill(Ink.selection)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(KitFoldPressStyle())
        .focused($focused)
        .overlay {
            if focused {
                RoundedRectangle(cornerRadius: Metric.controlRadius)
                    .stroke(Ink.accent, lineWidth: Metric.focusRing)
            }
        }
        .onHover { hovering = $0 }
        .animation(Motion.hover, value: hovering)
        .accessibilityLabel("\(open ? "Hide" : "Show") \(title)\(busy ? ", scanning iPhone" : "")")
    }
}

/// Label left, value right; one line, numbers use tabular digits.
struct KitValueRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(label)
                .foregroundStyle(Ink.secondary)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text(value)
                .foregroundStyle(Ink.text)
                .monospacedDigit()
                .lineLimit(1)
                .help(value)
        }
        .kitType(KitType.sidebarRow)
        .frame(minHeight: Metric.valueRowHeight)
    }
}

/// One Status item: 14 pt checkbox + label.
struct KitChecklistRow: View {
    let text: String
    let done: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: Metric.checkboxRadius)
                    .stroke(Ink.secondary, lineWidth: 1)
                Image(kit: .checkmark)
                    .kitType(KitType.checkGlyph)
                    .foregroundStyle(Ink.accent)
                    .opacity(done ? 1 : 0)
            }
            .frame(width: Metric.checkboxSize, height: Metric.checkboxSize)
            .accessibilityHidden(true)
            Text(text)
                .kitType(KitType.sidebarRow)
                .foregroundStyle(Ink.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
