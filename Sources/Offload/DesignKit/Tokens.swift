import AppKit
import SwiftUI

// Offload design kit — design/KIT.md. Three layers:
// Palette (raw colors, read only here), Ink (meaning, light/dark), and the
// scales (KitType, Metric, Motion). macOS 13-safe: no glass, no macOS 14/26
// environment values.
//
// Check: Palette. is used only in this file; no raw colors, fonts, symbols,
// radii, or durations outside it (scripts/check.sh).

// MARK: - Layer 1: Palette (measured from Journal 2.0, design/KIT.md)

enum Palette {
    // Light values
    static let titleLight = Color(hex: 0x282828)
    static let textLight = Color(hex: 0x2C2C2C)
    static let secondaryLight = Color(hex: 0x6C6C6C)
    static let sidebarLabelLight = Color(hex: 0x6C6868)
    static let accentLight = Color(hex: 0x6054F4)
    static let selectionLight = Color(hex: 0xF1EDED)
    static let cardLight = Color(hex: 0xFCFCFC)
    static let dividerLight = Color(hex: 0xE9E9E9)
    static let borderLight = Color(hex: 0xE4E1E2)
    static let windowLight = Color(hex: 0xEFEDEE)
    static let sidebarLight = Color(hex: 0xFBFAFA)
    static let contentLight = Color(hex: 0xF4F1F2)

    // Dark values
    static let titleDark = Color(hex: 0xDCDCE0)
    static let textDark = Color(hex: 0xE0E0E0)
    static let secondaryDark = Color(hex: 0xA4A0A4)
    static let sidebarLabelDark = Color(hex: 0xACACAC)
    static let accentDark = Color(hex: 0x6D7CFF)
    static let selectionDark = Color(hex: 0x2E2B33)
    static let cardDark = Color(hex: 0x201C24)
    static let dividerDark = Color(hex: 0x3C3943)
    static let borderDark = Color(hex: 0x38333F)
    static let windowDark = Color(hex: 0x17141B)
    static let sidebarDark = Color(hex: 0x1F1B26)
    static let contentDark = Color(hex: 0x1A1620)

    // Fixed values
    static let white = Color(hex: 0xFFFFFF)
    static let black = Color(hex: 0x000000)

    // Offload status dots (Q23), system colors, adapted (not from Journal)
    static let systemGreen = Color(nsColor: .systemGreen)
    static let systemYellow = Color(nsColor: .systemYellow)
}

// MARK: - Layer 2: Meaning (parts read only this)

enum Ink {
    static let window = Color(light: Palette.windowLight, dark: Palette.windowDark)
    static let sidebar = Color(light: Palette.sidebarLight, dark: Palette.sidebarDark)
    static let content = Color(light: Palette.contentLight, dark: Palette.contentDark)
    static let card = Color(light: Palette.cardLight, dark: Palette.cardDark)
    static let selection = Color(light: Palette.selectionLight, dark: Palette.selectionDark)
    static let divider = Color(light: Palette.dividerLight, dark: Palette.dividerDark)
    static let border = Color(light: Palette.borderLight, dark: Palette.borderDark)
    static let text = Color(light: Palette.textLight, dark: Palette.textDark)
    static let secondary = Color(light: Palette.secondaryLight, dark: Palette.secondaryDark)
    static let sidebarLabel = Color(light: Palette.sidebarLabelLight, dark: Palette.sidebarLabelDark)
    static let accent = Color(light: Palette.accentLight, dark: Palette.accentDark)
    static let onAccent = Color(light: Palette.white, dark: Palette.white)
    static let highlight = Color(light: Palette.white, dark: Palette.white)
    static let pressShade = Color(light: Palette.black, dark: Palette.black)
    static let statusOK = Palette.systemGreen
    static let statusLocked = Palette.systemYellow
}

// MARK: - Layer 3: Scales

enum KitType {
    static let pageTitle = Font.system(size: 26, weight: .bold)
    static let sectionTitle = Font.system(size: 17, weight: .bold)
    static let cardTitle = Font.system(size: 15, weight: .semibold)
    static let body = Font.system(size: 15, weight: .regular)
    static let sidebarSection = Font.system(size: 13, weight: .bold)
    static let sidebarRow = Font.system(size: 13, weight: .regular)
    static let meta = Font.system(size: 10.5, weight: .regular)
    static let stamp = Font.system(size: 10.5, weight: .regular).monospaced()
    static let control = Font.system(size: 13, weight: .medium)
    // Icon glyph sizes (KIT.md Icons)
    static let chevron = Font.system(size: 11, weight: .semibold)
    static let checkGlyph = Font.system(size: 9, weight: .bold)
}

enum Metric {
    static let windowMinWidth: CGFloat = 760
    static let windowMinHeight: CGFloat = 560
    static let sidebarWidth: CGFloat = 268
    static let sidebarInset: CGFloat = 8
    static let sidebarRadius: CGFloat = 18
    static let sidebarPadding: CGFloat = 10
    static let sidebarBlockGap: CGFloat = 16
    static let sidebarCardRadius: CGFloat = 14
    static let sidebarCardPadding: CGFloat = 10
    static let sidebarRowHeight: CGFloat = 32
    static let sidebarRowRadius: CGFloat = 8
    static let rowInset: CGFloat = 10
    static let rowIconSize: CGFloat = 17
    static let rowIconGap: CGFloat = 10
    static let valueRowHeight: CGFloat = 20
    static let foldHeaderHeight: CGFloat = 20
    static let foldHeaderGap: CGFloat = 4
    static let foldGap: CGFloat = 12
    static let rowGap: CGFloat = 2
    static let checklistGap: CGFloat = 6
    static let contentPageMargin: CGFloat = 20
    static let cardRadius: CGFloat = 16
    static let cardPadding: CGFloat = 16
    static let cardHeight: CGFloat = 105
    static let cardDividerOffset: CGFloat = 75
    static let cardMetaRowHeight: CGFloat = 30
    static let cardGap: CGFloat = 20
    static let headerTop: CGFloat = 16
    static let headerBottom: CGFloat = 12
    static let controlHeight: CGFloat = 28
    static let controlRadius: CGFloat = 8
    static let controlPadH: CGFloat = 12
    static let pipSize: CGFloat = 8
    static let pipRadius: CGFloat = 2
    static let pipGap: CGFloat = 6
    static let checkboxSize: CGFloat = 14
    static let checkboxRadius: CGFloat = 3
    static let statusDot: CGFloat = 10
    static let focusRing: CGFloat = 2
    static let hairline: CGFloat = 0.5
    static let disabledOpacity: Double = 0.4
}

enum Motion {
    static let hover = Animation.easeOut(duration: 0.12)
    static let press = Animation.easeOut(duration: 0.08)
    static let fold = Animation.easeInOut(duration: 0.12)
}

// MARK: - Icons (views name a KitIcon, never an SF Symbol)

enum KitIcon {
    case chevronRight
    case chevronDown
    case checkmark

    var systemName: String {
        switch self {
        case .chevronRight: "chevron.right"
        case .chevronDown: "chevron.down"
        case .checkmark: "checkmark"
        }
    }
}

extension Image {
    init(kit icon: KitIcon) {
        self.init(systemName: icon.systemName)
    }
}

// MARK: - Helpers

extension Color {
    /// Raw sRGB hex — Palette only (design/KIT.md).
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    /// Light and dark values resolved by the system appearance.
    init(light: Color, dark: Color) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return NSColor(isDark ? dark : light)
        })
    }
}

extension View {
    /// The only way views set type (design/KIT.md Type).
    func kitType(_ font: Font) -> some View {
        self.font(font)
    }
}
