import SwiftUI

// The owl's world. Every tab opens on a flat, tonal scene, and each scene is
// drawn from your own numbers: Today is the sky, Tasks a fruiting branch,
// Rituals a garden, Goals a mountain, Insights a constellation. They share
// these hills, sparkles and colors, so they read as one place.

/// The world's fixed measurements.
enum World {
    /// The side inset of a week of columns inside a scene.
    static let inset: CGFloat = 14

    /// The middle of one of seven columns across a scene.
    static func column(_ index: Int, width: CGFloat) -> CGFloat {
        inset + columnWidth(width) * (CGFloat(index) + 0.5)
    }

    static func columnWidth(_ width: CGFloat) -> CGFloat { (width - inset * 2) / 7 }

    static let leaf = Color(light: 0x3FA66B, dark: 0x5FD197)
    static let leafDeep = Color(light: 0x2C7F50, dark: 0x3FA66B)

    /// The Tasks sky.
    static func branch(dark: Bool) -> Harmony {
        dark ? .deep(hue: 0.57, saturation: 0.40, lightness: 0.26) : .light(hue: 0.55, saturation: 0.72, lightness: 0.86)
    }

    /// The Rituals garden.
    static func garden(dark: Bool) -> Harmony {
        dark ? .deep(hue: 0.38, saturation: 0.30, lightness: 0.23) : .light(hue: 0.27, saturation: 0.55, lightness: 0.83)
    }

    /// The Goals mountain.
    static func mountain(dark: Bool) -> Harmony {
        dark ? .deep(hue: 0.74, saturation: 0.32, lightness: 0.29) : .light(hue: 0.73, saturation: 0.75, lightness: 0.90)
    }
}

extension Harmony {
    /// A sticker tone turned down to a soft card: a pastel by day, a deep
    /// shade after dark, with text of the same hue.
    static func tone(_ tone: StickerTone, dark: Bool) -> Harmony {
        let hue: Double = switch tone {
        case .yellow: 0.135
        case .mint: 0.43
        case .lilac: 0.71
        case .pink: 0.945
        case .orange: 0.085
        case .cyan: 0.545
        case .lime: 0.23
        case .indigo: 0.69
        }
        return dark ? .deep(hue: hue, saturation: 0.34, lightness: 0.25)
                    : .light(hue: hue, saturation: 0.78, lightness: tone == .indigo ? 0.90 : 0.87)
    }
}

extension DayPeriod {
    /// The same light as Today's sky at that time.
    func harmony(dark: Bool) -> Harmony {
        switch self {
        case .morning: DayPart.morning.harmony(dark: dark)
        case .afternoon: DayPart.afternoon.harmony(dark: dark)
        case .evening: .tone(.lilac, dark: dark)
        case .anytime: .tone(.cyan, dark: dark)
        }
    }
}

// MARK: - Drawing

extension GraphicsContext {
    func disc(_ center: CGPoint, _ radius: CGFloat, _ color: Color) {
        fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                    width: radius * 2, height: radius * 2)), with: .color(color))
    }

    /// Two soft hills in the card's own tints. `lift` raises them both.
    func hills(_ size: CGSize, _ harmony: Harmony, lift: CGFloat = 0) {
        let w = size.width, h = size.height, y = size.height - lift
        var far = Path()
        far.move(to: CGPoint(x: 0, y: y - 64))
        far.addQuadCurve(to: CGPoint(x: w * 0.54, y: y - 72), control: CGPoint(x: w * 0.25, y: y - 102))
        far.addQuadCurve(to: CGPoint(x: w, y: y - 88), control: CGPoint(x: w * 0.8, y: y - 52))
        far.addLine(to: CGPoint(x: w, y: h))
        far.addLine(to: CGPoint(x: 0, y: h))
        far.closeSubpath()
        fill(far, with: .color(harmony.top))

        var near = Path()
        near.move(to: CGPoint(x: 0, y: y - 36))
        near.addQuadCurve(to: CGPoint(x: w * 0.65, y: y - 42), control: CGPoint(x: w * 0.33, y: y - 68))
        near.addQuadCurve(to: CGPoint(x: w, y: y - 46), control: CGPoint(x: w * 0.86, y: y - 20))
        near.addLine(to: CGPoint(x: w, y: h))
        near.addLine(to: CGPoint(x: 0, y: h))
        near.closeSubpath()
        fill(near, with: .color(harmony.pill))
    }

    func cloud(_ center: CGPoint, scale: CGFloat = 1, _ color: Color = .white) {
        var path = Path()
        path.addEllipse(in: CGRect(x: center.x - 34 * scale, y: center.y - 12 * scale, width: 68 * scale, height: 24 * scale))
        path.addEllipse(in: CGRect(x: center.x - 26 * scale, y: center.y - 23 * scale, width: 28 * scale, height: 28 * scale))
        path.addEllipse(in: CGRect(x: center.x - 9 * scale, y: center.y - 32 * scale, width: 36 * scale, height: 36 * scale))
        fill(path, with: .color(color))
    }

    /// Sova's four-point sparkle.
    func sparkle(_ center: CGPoint, _ r: CGFloat, _ color: Color) {
        let k = r * 0.28
        var path = Path()
        path.move(to: CGPoint(x: center.x, y: center.y - r))
        path.addCurve(to: CGPoint(x: center.x + r, y: center.y),
                      control1: CGPoint(x: center.x + k * 0.4, y: center.y - k), control2: CGPoint(x: center.x + k, y: center.y - k * 0.4))
        path.addCurve(to: CGPoint(x: center.x, y: center.y + r),
                      control1: CGPoint(x: center.x + k, y: center.y + k * 0.4), control2: CGPoint(x: center.x + k * 0.4, y: center.y + k))
        path.addCurve(to: CGPoint(x: center.x - r, y: center.y),
                      control1: CGPoint(x: center.x - k * 0.4, y: center.y + k), control2: CGPoint(x: center.x - k, y: center.y + k * 0.4))
        path.addCurve(to: CGPoint(x: center.x, y: center.y - r),
                      control1: CGPoint(x: center.x - k, y: center.y - k * 0.4), control2: CGPoint(x: center.x - k * 0.4, y: center.y - k))
        path.closeSubpath()
        fill(path, with: .color(color))
    }

    /// A pointed leaf that grows from `root` toward `angle` (radians).
    func leaf(_ root: CGPoint, length: CGFloat, angle: Double, _ color: Color) {
        let dx = CGFloat(cos(angle)), dy = CGFloat(sin(angle))
        let tip = CGPoint(x: root.x + dx * length, y: root.y + dy * length)
        let middle = CGPoint(x: root.x + dx * length * 0.45, y: root.y + dy * length * 0.45)
        let bulge = length * 0.5
        var path = Path()
        path.move(to: root)
        path.addQuadCurve(to: tip, control: CGPoint(x: middle.x - dy * bulge, y: middle.y + dx * bulge))
        path.addQuadCurve(to: root, control: CGPoint(x: middle.x + dy * bulge, y: middle.y - dx * bulge))
        path.closeSubpath()
        fill(path, with: .color(color))
    }
}

// MARK: - Shared pieces

/// The small label, the headline and one quiet line, set like Today's hero.
struct SceneTitle<Detail: View>: View {
    let caps: String
    let headline: String
    let harmony: Harmony
    var size: CGFloat = 32
    @ViewBuilder var detail: Detail

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MonoCaps(caps, color: harmony.mute)
                .lineLimit(1)
            Text("\(Text(headline).foregroundStyle(harmony.isDark ? StickerTone.yellow.fill : harmony.ink))\(Text(".").foregroundStyle(harmony.accent))")
                .font(.hero(size, weight: .heavy))
                .tracking(size * -0.04)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
                .padding(.top, 4)
            detail
                .font(.allo(size: 14, weight: .heavy, relativeTo: .subheadline))
                .foregroundStyle(harmony.mute)
                .padding(.top, 5)
        }
    }
}

/// A scene's owl: always the yellow one, so it glows in every color.
struct SceneOwl: View {
    var size: CGFloat
    var happy = false
    var celebrate = 0
    var reactsToTap = true

    var body: some View {
        OwlMark(size: size, happy: happy, bodyColor: StickerTone.yellow.fill, eyeColor: StickerTone.indigo.fill,
                pupilColor: StickerTone.yellow.fill, bellyColor: Color.owlBelly, celebrate: celebrate,
                reactsToTap: reactsToTap)
    }
}

extension View {
    /// The frame every scene sits in.
    func sceneCard(height: CGFloat) -> some View {
        frame(maxWidth: .infinity)
            .frame(height: height)
            .clipShape(.rect(cornerRadius: Radius.hero, style: .continuous))
            // A fixed picture: its text stops growing before it spills.
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}
