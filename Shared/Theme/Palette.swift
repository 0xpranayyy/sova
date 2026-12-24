import SwiftUI
import UIKit

// MARK: - Color primitives

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(uiColor: UIColor(hex: hex, alpha: opacity))
    }

    /// A color that follows the system appearance.
    init(light: UIColor, dark: UIColor) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }

    init(light: UInt32, dark: UInt32) {
        self.init(light: UIColor(hex: light), dark: UIColor(hex: dark))
    }
}

// MARK: - Semantic tokens
//
// Flat poster colors: navy ink on saturated blocks, a pale blue page, white
// cards. No shadows, rings or gradients; depth comes from one panel's rounded
// top sitting over the next, and from things tucked behind it.

extension Color {
    static let ink = Color(light: 0x0A1C38, dark: 0xF3F8FF)
    static let night = Color.ink
    /// Navy in both modes: text on any of the bright colors.
    static let navy = Color(hex: 0x0A1C38)
    /// Priority marks and overdue text.
    static let ember = Color(light: 0xC93A1E, dark: 0xFF8A6E)

    /// The page: pale blue by day, navy after dark.
    static let canvas = Color(light: 0xE6F3FE, dark: 0x0A1C38)
    static let inkSecondary = Color.ink.opacity(0.68)
    static let inkTertiary = Color.ink.opacity(0.42)
    static let inkInverse = Color(light: 0xFFFFFF, dark: 0x0A1C38)
    static let well = Color.ink.opacity(0.08)
    /// Cards, fields and round buttons.
    static let surface = Color(light: 0xFFFFFF, dark: 0x18305A)
    static let surfaceRaised = Color(light: 0xFFFFFF, dark: 0x24427A)
    /// Small chips inside a card (time labels).
    static let surfaceMuted = Color(light: 0xE6F3FE, dark: 0x24427A)
    static let hairline = Color.ink.opacity(0.1)
    /// A full-width panel that breaks up the page.
    static let panel = Color(light: 0x0A1C38, dark: 0x18305A)
    static let danger = Color.ember
    /// Green for good news, readable on the page in both modes.
    static let positive = Color(light: 0x0F6E43, dark: 0x4FE09A)
    /// The owl's pale yellow belly.
    static let owlBelly = Color(hex: 0xFFF4A8)
    /// The owl's own colors, from the logo. They never follow the theme.
    static let owlBody = Color(hex: 0xFFE94D)
    static let owlEye = Color(hex: 0x2B1677)
    /// Overdue and warning text on the page.
    static let alertInk = Color.ember

    static let skyMorning = StickerTone.orange.fill
    static let skyAfternoon = StickerTone.yellow.fill
    static let skyEvening = StickerTone.lilac.fill

    static func sky(for date: Date = .now) -> Color {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<12: .skyMorning
        case 12..<17: .skyAfternoon
        default: .skyEvening
        }
    }

    static func sky(for period: DayPeriod) -> Color {
        switch period {
        case .morning: .skyMorning
        case .afternoon, .anytime: .skyAfternoon
        case .evening: .skyEvening
        }
    }
}

// MARK: - Accents

/// Item colors (kept for stored data and the accent setting).
enum Accent: String, CaseIterable, Identifiable {
    case ink, lime, ember, marigold, moss, lagoon, tide, plum, rose, clay, graphite

    var id: String { rawValue }

    var name: String {
        switch self {
        case .ink: "Night"
        case .lime: "Lime"
        case .ember: "Ember"
        case .marigold: "Sun"
        case .moss: "Fern"
        case .lagoon: "Teal"
        case .tide: "Lake"
        case .plum: "Plum"
        case .rose: "Rose"
        case .clay: "Sand"
        case .graphite: "Slate"
        }
    }

    var color: Color {
        switch self {
        case .ink: Color.ink
        case .lime: Color(hex: 0x6E9A1F)
        case .ember: StickerTone.orange.fill
        case .marigold: Color(hex: 0xE0A100)
        case .moss: Color(hex: 0x2E9E6B)
        case .lagoon: Color(hex: 0x14919A)
        case .tide: Color(hex: 0x3E6FE0)
        case .plum: Color(hex: 0x7B57D6)
        case .rose: Color(hex: 0xE0457B)
        case .clay: Color(hex: 0xB9825A)
        case .graphite: Color(hex: 0x4A4E55)
        }
    }

    var gradient: Color { color }
    var soft: Color { color.opacity(0.12) }
}

// MARK: - Themes

/// The accent for checks, progress and the create button.
enum SovaTheme: String, CaseIterable, Identifiable {
    case ember, plum, tide, moss, ink

    var id: String { rawValue }
    var name: String { accent.name }

    var accent: Accent {
        switch self {
        case .ember: .ember
        case .plum: .plum
        case .tide: .tide
        case .moss: .moss
        case .ink: .ink
        }
    }

    var companion: Accent { accent }
    var swatch: Color { accent.color }

    static var current: SovaTheme {
        SovaTheme(rawValue: UserDefaults.standard.string(forKey: "theme") ?? "") ?? .ember
    }
}

// MARK: - Appearance

/// Light, dark, or whatever the iPhone is set to.
enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var name: String {
        switch self {
        case .system: String(localized: "System")
        case .light: String(localized: "Light")
        case .dark: String(localized: "Dark")
        }
    }

    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
