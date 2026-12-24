import SwiftUI

/// The poster colors: one flat saturated fill each, navy text on all of
/// them, and a deeper shade for whatever stands behind.
enum StickerTone: String, CaseIterable {
    case yellow, mint, lilac, pink, orange, cyan, lime, indigo

    var fill: Color {
        switch self {
        case .yellow: Color(hex: 0xFFD23F)
        case .mint: Color(hex: 0x34C77F)
        case .lilac: Color(hex: 0xA5A3FF)
        case .pink: Color(hex: 0xFFB1D0)
        case .orange: Color(hex: 0xFF6B4A)
        case .cyan: Color(hex: 0x4DB3FF)
        case .lime: Color(hex: 0xB9E34F)
        case .indigo: Color(light: 0x0A1C38, dark: 0x2F62D9)
        }
    }

    /// Text and glyphs on the fill: navy on every bright color.
    var deep: Color { self == .indigo ? .white : .navy }

    /// Text and glyphs straight on the page or a card: navy by day, the
    /// bright color after dark.
    var onPage: Color {
        switch self {
        case .yellow: Color(light: 0x0A1C38, dark: 0xFFD23F)
        case .mint: Color(light: 0x0A1C38, dark: 0x34C77F)
        case .lilac: Color(light: 0x0A1C38, dark: 0xA5A3FF)
        case .pink: Color(light: 0x0A1C38, dark: 0xFFB1D0)
        case .orange: Color(light: 0x0A1C38, dark: 0xFF8A6E)
        case .cyan: Color(light: 0x0A1C38, dark: 0x4DB3FF)
        case .lime: Color(light: 0x0A1C38, dark: 0xB9E34F)
        case .indigo: Color(light: 0x0A1C38, dark: 0xF3F8FF)
        }
    }

    /// Kept for floating things that really do float; flat cards have none.
    var shadow: Color { Color.navy.opacity(0.16) }

    /// The deeper shade that stands behind the fill.
    var lip: Color {
        switch self {
        case .yellow: Color(hex: 0xE29A00)
        case .mint: Color(hex: 0x12804F)
        case .lilac: Color(hex: 0x5456DA)
        case .pink: Color(hex: 0xEC6BA3)
        case .orange: Color(hex: 0xC93A1E)
        case .cyan: Color(hex: 0x186FD6)
        case .lime: Color(hex: 0x6FA512)
        case .indigo: Color(hex: 0x1E4FA8)
        }
    }

    var border: Color { deep }

    /// A stable tone for an item's stored accent.
    init(_ accent: Accent) {
        switch accent {
        case .plum: self = .lilac
        case .lagoon: self = .mint
        case .ember, .clay: self = .orange
        case .tide: self = .cyan
        case .graphite, .ink: self = .indigo
        case .marigold: self = .yellow
        case .rose: self = .pink
        case .moss, .lime: self = .lime
        }
    }
}
