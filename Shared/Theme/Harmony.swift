import SwiftUI

/// The colors of one poster or solid card: a flat background, a deeper and
/// a lighter block to build pictures from, and the text that reads on it.
struct Harmony: Equatable {
    var bg: Color
    /// The deeper block: hills, folder backs, the far side of things.
    var top: Color
    /// The lighter block.
    var pill: Color
    /// Chips and rows that sit on it.
    var soft: Color
    /// Main text.
    var ink: Color
    /// Secondary text.
    var mute: Color
    /// The one highlight.
    var accent: Color
    /// Whether the text is white.
    var isDark: Bool

    /// Navy text on a bright color. The same in light and dark mode.
    static func bright(_ bg: UInt32, deeper: UInt32, lighter: UInt32) -> Harmony {
        Harmony(bg: Color(hex: bg), top: Color(hex: deeper), pill: Color(hex: lighter), soft: .white,
                ink: .navy, mute: Color.navy.opacity(0.75), accent: .navy, isDark: false)
    }

    /// White text on a deep color, with yellow for the highlight.
    static func bold(_ bg: UInt32, deeper: UInt32, lighter: UInt32) -> Harmony {
        Harmony(bg: Color(hex: bg), top: Color(hex: deeper), pill: Color(hex: lighter), soft: Color(hex: lighter),
                ink: .white, mute: Color.white.opacity(0.82), accent: StickerTone.yellow.fill, isDark: true)
    }

    static let sky = bright(0x4DB3FF, deeper: 0x186FD6, lighter: 0x8FD0FF)
    static let coral = bright(0xFF6B4A, deeper: 0xC93A1E, lighter: 0xFF9A7D)
    static let green = bright(0x34C77F, deeper: 0x12804F, lighter: 0x7FE0AF)
    static let pink = bright(0xFFB1D0, deeper: 0xEC6BA3, lighter: 0xFFD3E4)
    static let yellow = bright(0xFFD23F, deeper: 0xE29A00, lighter: 0xFFE699)
    static let lilac = bright(0xA5A3FF, deeper: 0x5456DA, lighter: 0xCFCEFF)
    static let lime = bright(0xB9E34F, deeper: 0x6FA512, lighter: 0xDDF3A4)
    static let violet = bold(0x5456DA, deeper: 0x3B3DB4, lighter: 0x7577EE)
    static let night = bold(0x1E4FA8, deeper: 0x163D86, lighter: 0x3A6FD0)

    /// A solid card in a sticker tone.
    static func tone(_ tone: StickerTone) -> Harmony {
        switch tone {
        case .yellow: .yellow
        case .mint: .green
        case .lilac: .lilac
        case .pink: .pink
        case .orange: .coral
        case .cyan: .sky
        case .lime: .lime
        case .indigo: .night
        }
    }
}

/// The part of the day, for the hero's color, scene and greeting.
enum DayPart: CaseIterable {
    case dawn, morning, afternoon, evening, night

    static func at(_ date: Date) -> DayPart {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<8: .dawn
        case 8..<12: .morning
        case 12..<17: .afternoon
        case 17..<20: .evening
        default: .night
        }
    }

    static var current: DayPart { at(.now) }

    /// The poster behind Today: pink at dawn, blue by day, coral at dusk and
    /// deep blue at night.
    var harmony: Harmony { .tone(tone) }

    var tone: StickerTone {
        switch self {
        case .dawn: .pink
        case .morning, .afternoon: .cyan
        case .evening: .orange
        case .night: .indigo
        }
    }

    var greeting: String {
        switch self {
        case .dawn: String(localized: "Rise and shine")
        case .morning: String(localized: "Good morning")
        case .afternoon: String(localized: "Good afternoon")
        case .evening: String(localized: "Good evening")
        case .night: Calendar.current.component(.hour, from: .now) < 5 ? String(localized: "Still up")
                                                                      : String(localized: "Good evening")
        }
    }

    var isNight: Bool { self == .night }
}
