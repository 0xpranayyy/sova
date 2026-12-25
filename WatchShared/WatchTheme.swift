import SwiftUI
import CoreText

// Sova's look on the Watch: the poster palette and the Allo typeface.
// (The iPhone's Shared/Theme isn't compiled here, so this mirrors it.)

extension Color {
    init(watchHex hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// The eight poster colors, by the names the iPhone sends.
enum WatchTone: String {
    case yellow, mint, lilac, pink, orange, cyan, lime, indigo

    init(name: String) { self = WatchTone(rawValue: name) ?? .yellow }

    var fill: Color {
        switch self {
        case .yellow: Color(watchHex: 0xFFD23F)
        case .mint: Color(watchHex: 0x34C77F)
        case .lilac: Color(watchHex: 0xA5A3FF)
        case .pink: Color(watchHex: 0xFFB1D0)
        case .orange: Color(watchHex: 0xFF6B4A)
        case .cyan: Color(watchHex: 0x4DB3FF)
        case .lime: Color(watchHex: 0xB9E34F)
        case .indigo: Color(watchHex: 0x1E4FA8)
        }
    }

    /// Text and glyphs on the fill: navy, or white on the deep blue.
    var deep: Color { self == .indigo ? .white : WatchPalette.navy }

    /// The lighter block, for discs and what's still empty.
    var lighter: Color {
        switch self {
        case .yellow: Color(watchHex: 0xFFE699)
        case .mint: Color(watchHex: 0x7FE0AF)
        case .lilac: Color(watchHex: 0xCFCEFF)
        case .pink: Color(watchHex: 0xFFD3E4)
        case .orange: Color(watchHex: 0xFF9A7D)
        case .cyan: Color(watchHex: 0x8FD0FF)
        case .lime: Color(watchHex: 0xDDF3A4)
        case .indigo: Color(watchHex: 0x3A6FD0)
        }
    }
}

/// The part of the day: the poster's color and the greeting, as on the iPhone.
enum WatchPart {
    case dawn, morning, afternoon, evening, night, late

    static func at(_ date: Date) -> WatchPart {
        switch Calendar.current.component(.hour, from: date) {
        case 0..<5: .late
        case 5..<8: .dawn
        case 8..<12: .morning
        case 12..<17: .afternoon
        case 17..<20: .evening
        default: .night
        }
    }

    var tone: WatchTone {
        switch self {
        case .dawn: .pink
        case .morning, .afternoon: .cyan
        case .evening: .orange
        case .night, .late: .indigo
        }
    }

    /// Short enough to sit beside the clock.
    var greeting: String {
        switch self {
        case .dawn, .morning: String(localized: "Morning")
        case .afternoon: String(localized: "Afternoon")
        case .evening, .night: String(localized: "Evening")
        case .late: String(localized: "Still up")
        }
    }
}

enum WatchPalette {
    static let navy = Color(watchHex: 0x0A1C38)
    /// Cards and rows on the black screen.
    static let surface = Color(watchHex: 0x18305A)
    /// The front of a two-part card.
    static let raised = Color(watchHex: 0x24427A)
    /// The main button.
    static let blue = Color(watchHex: 0x2F62D9)
    static let violet = Color(watchHex: 0x5456DA)
    /// Late things and priority marks.
    static let late = Color(watchHex: 0xFF8A6E)
    static let indigo = Color(watchHex: 0x2B1677)
    static let yellow = Color(watchHex: 0xFFE94D)
    static let belly = Color(watchHex: 0xFFF4A8)
    static let pink = Color(watchHex: 0xFF5C93)
    static let orange = Color(watchHex: 0xFFA03A)
}

/// Typeface: Allo by Josh Puckett (SIL Open Font License 1.1, see
/// WatchShared/Fonts/Allo-OFL.txt).
enum WatchAllo {
    /// Registers the bundled Allo fonts for this process. Call once at launch.
    static func register() {
        let urls = Bundle.main.urls(forResourcesWithExtension: "otf", subdirectory: nil) ?? []
        for url in urls where url.lastPathComponent.hasPrefix("Allo-") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func name(_ weight: Font.Weight) -> String {
        switch weight {
        case .black, .heavy: "Allo-ExtraBold"
        case .bold: "Allo-Bold"
        case .semibold: "Allo-SemiBold"
        case .medium: "Allo-Medium"
        default: "Allo-Regular"
        }
    }
}

extension Font {
    /// Allo at a size that still follows the Watch's text size setting.
    static func sova(_ size: CGFloat, _ weight: Font.Weight = .bold, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(WatchAllo.name(weight), size: size, relativeTo: style)
    }
}
