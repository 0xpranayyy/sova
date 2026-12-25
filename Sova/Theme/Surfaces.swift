import SwiftUI

// Content is either a flat white card or a flat block of one color with navy
// text. Nothing has a shadow, a ring or a sheen. Liquid Glass stays on the
// system tab bar, sheets and the undo bar.

/// The corner radii every card in Sova uses, so the app reads as one hand.
enum Radius {
    /// Big cards, and the sheet that slides over a poster.
    static let hero: CGFloat = 32
    static let sheet: CGFloat = 38
    /// White cards and rows.
    static let card: CGFloat = 24
    /// Sticker tiles.
    static let tile: CGFloat = 22
    /// Chips and pills that aren't capsules.
    static let chip: CGFloat = 18
    static let small: CGFloat = 12
}

extension View {
    /// The white card's fill, for cards that set their own padding.
    func cardBackground(_ radius: CGFloat = Radius.card) -> some View {
        background(Color.surface, in: .rect(cornerRadius: radius, style: .continuous))
    }

    /// A white card. Pass `tint` to fill it with a flat color instead.
    func surface(cornerRadius: CGFloat = 24, padding: CGFloat = 16, tint: Color? = nil,
                 interactive: Bool = false) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tint ?? Color.surface, in: .rect(cornerRadius: cornerRadius, style: .continuous))
    }

    /// A flat block in one color.
    func block(_ tone: StickerTone, cornerRadius: CGFloat = 30, padding: CGFloat = 20) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(tone.deep)
            .background(tone.fill, in: .rect(cornerRadius: cornerRadius, style: .continuous))
    }
}

extension Glass {
    static func card(tint: Color? = nil, interactive: Bool = false) -> Glass {
        var glass = Glass.regular
        if let tint { glass = glass.tint(tint.opacity(0.22)) }
        if interactive { glass = glass.interactive() }
        return glass
    }
}

// MARK: - Buttons

/// Big, pretty buttons: tall flat capsules of one solid tone with heavy
/// text. No shine, no 3D edge; a press dims and settles it a touch.
struct BigButtonStyle: ButtonStyle {
    var tone: StickerTone = .indigo
    var height: CGFloat = 60
    var fullWidth = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let pressed: Bool = configuration.isPressed
        configuration.label
            .font(.allo(size: height >= 58 ? 18 : 16, weight: .heavy, relativeTo: .headline))
            .tracking(-0.3)
            .foregroundStyle(tone.deep)
            .padding(.horizontal, 22)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: height)
            .background(tone.fill, in: .capsule)
            .overlay(Capsule().fill(Color.black.opacity(pressed ? 0.08 : 0)))
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(pressed ? 0.97 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.7), value: pressed)
            .sovaFeedback(.impact(flexibility: .soft, intensity: 0.55), trigger: pressed) { _, isDown in isDown }
    }
}

/// The quiet partner of a big button: plain white.
struct QuietButtonStyle: ButtonStyle {
    var height: CGFloat = 50

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.allo(size: 16, weight: .heavy, relativeTo: .headline))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 20)
            .frame(minHeight: height)
            .background(Color.surface, in: .capsule)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.6), value: configuration.isPressed)
            .sovaFeedback(.impact(flexibility: .soft, intensity: 0.4), trigger: configuration.isPressed) { _, pressed in pressed }
    }
}

/// Any custom tappable thing: a small, springy press.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.65), value: configuration.isPressed)
    }
}

/// Kept names for existing call sites.
typealias InkButtonStyle = BigButtonStyle

extension BigButtonStyle {
    init(compact: Bool, ember: Bool = false) {
        self.init(tone: .indigo, height: compact ? 50 : 60, fullWidth: !compact)
    }
}

extension ButtonStyle where Self == BigButtonStyle {
    static var big: BigButtonStyle { BigButtonStyle() }
    static func big(_ tone: StickerTone, height: CGFloat = 60) -> BigButtonStyle {
        BigButtonStyle(tone: tone, height: height)
    }
    static var ink: BigButtonStyle { BigButtonStyle() }
    static var inkCompact: BigButtonStyle { BigButtonStyle(tone: .indigo, height: 50, fullWidth: false) }
    static var ember: BigButtonStyle { BigButtonStyle() }
    static var emberCompact: BigButtonStyle { BigButtonStyle(tone: .indigo, height: 50, fullWidth: false) }
}

extension ButtonStyle where Self == QuietButtonStyle {
    static var quiet: QuietButtonStyle { QuietButtonStyle() }
}

extension ButtonStyle where Self == PressableStyle {
    static var pressable: PressableStyle { PressableStyle() }
}
