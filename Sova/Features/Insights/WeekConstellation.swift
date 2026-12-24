import SwiftUI

/// The top of Insights, on a violet night sky: the share of rituals you kept, and
/// the last seven days as a constellation. The more you did, the higher and
/// bigger that day's star.
struct WeekConstellation: View {
    let kept: Double
    let delta: Int
    let canCompare: Bool
    let hasHistory: Bool
    let rangeName: String
    let days: [(Date, Int)]
    let owlHappy: Bool
    let secret: Int
    let onOwl: () -> Void

    @State private var lit = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let height: CGFloat = 372
    private let harmony = World.insights

    private var percent: Int { Int((kept * 100).rounded()) }

    private var detail: String {
        guard hasHistory else { return String(localized: "Finish something and a star lights up") }
        guard canCompare else { return String(localized: "of your rituals, over \(rangeName)") }
        if delta == 0 { return String(localized: "of your rituals, same as before") }
        return delta > 0 ? String(localized: "of your rituals, up \(delta)%") : String(localized: "of your rituals, down \(-delta)%")
    }

    var body: some View {
        let shown: Bool = lit || reduceMotion
        Poster(harmony: harmony, caption: String(localized: "Insights"),
               headline: [hasHistory ? "\(percent)%" : String(localized: "First star.")], size: hasHistory ? 84 : 54,
               detail: detail, height: Self.height) { size in
            let points = ConstellationArt.points(days.map(\.1), size: size)
            ZStack(alignment: .topLeading) {
                Canvas { context, size in ConstellationArt.sky(in: context, size: size, harmony: harmony) }
                    .allowsHitTesting(false)

                ConstellationLine(points: points)
                    .trim(from: 0, to: shown ? 1 : 0)
                    .stroke(harmony.pill, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.9), value: shown)

                ForEach(Array(days.enumerated()), id: \.offset) { index, item in
                    if points.indices.contains(index) {
                        star(count: item.1, isToday: index == days.count - 1, shown: shown, index: index)
                            .position(points[index])
                        Text(item.0.formatted(.dateTime.weekday(.narrow)))
                            .font(.allo(size: 14, weight: .heavy, relativeTo: .caption))
                            .foregroundStyle(index == days.count - 1 ? harmony.accent : harmony.mute)
                            .position(x: points[index].x, y: Self.height - Radius.sheet - 18)
                    }
                }

                SceneOwl(size: 62, happy: owlHappy, celebrate: secret, reactsToTap: false)
                    .overlay { SparkleBurst(trigger: secret, radius: CGSize(width: 110, height: 90), count: 14) }
                    .contentShape(Rectangle().inset(by: -8))
                    .onTapGesture(perform: onOwl)
                    .position(x: size.width - 70, y: 74)
            }
        }
        .onAppear { lit = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hasHistory ? String(localized: "You kept \(percent)% of your rituals") : detail)
        .accessibilityValue(days.map { "\($0.0.formatted(.dateTime.weekday(.wide))): \($0.1)" }.joined(separator: ", "))
    }

    private func star(count: Int, isToday: Bool, shown: Bool, index: Int) -> some View {
        let peak: Int = max(days.map(\.1).max() ?? 1, 1)
        let size: CGFloat = count == 0 ? 10 : 24 + 16 * CGFloat(count) / CGFloat(peak)
        let color: Color = isToday ? harmony.accent : .white
        return ZStack {
            // A patch of sky, so the line stops short of the star.
            Circle().fill(harmony.bg).frame(width: size + 8, height: size + 8)
            if count == 0 {
                Circle().strokeBorder(isToday ? harmony.accent : harmony.mute, lineWidth: 2).frame(width: size, height: size)
            } else {
                Sparkle().fill(color).frame(width: size, height: size)
            }
        }
        .overlay {
            if count > 0 {
                Text("\(count)")
                    .font(.allo(size: 14, weight: .heavy, relativeTo: .caption).monospacedDigit())
                    .foregroundStyle(isToday ? harmony.accent : harmony.ink)
                    .fixedSize()
                    .offset(y: -size / 2 - 12)
            }
        }
        .scaleEffect(shown ? 1 : 0.6)
        .opacity(shown ? 1 : 0)
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.7).delay(Double(index) * 0.09), value: shown)
    }
}

/// The line from star to star.
struct ConstellationLine: Shape {
    let points: [CGPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        return path
    }
}

enum ConstellationArt {
    /// One star per day; the busiest sits highest.
    static func points(_ counts: [Int], size: CGSize) -> [CGPoint] {
        let peak = CGFloat(max(counts.max() ?? 1, 1))
        let low = size.height - Radius.sheet - 62, high: CGFloat = 222
        return counts.enumerated().map { index, count in
            CGPoint(x: World.column(index, width: size.width), y: low - (low - high) * CGFloat(count) / peak)
        }
    }

    /// The moon the owl sits on, a few quiet stars, and the hills.
    static func sky(in context: GraphicsContext, size: CGSize, harmony: Harmony) {
        let w = size.width, h = size.height
        // A cradle moon, open at the top.
        context.disc(CGPoint(x: w - 70, y: 84), 50, .white)
        context.disc(CGPoint(x: w - 70, y: 60), 47, harmony.bg)

        for (x, y, r) in [(0.56, 40, 5), (0.93, 168, 6), (0.62, 150, 4)] as [(CGFloat, CGFloat, CGFloat)] {
            context.sparkle(CGPoint(x: w * x, y: y), r * 1.6, harmony.pill)
        }

        var ground = Path()
        ground.move(to: CGPoint(x: 0, y: h - 72))
        ground.addQuadCurve(to: CGPoint(x: w * 0.6, y: h - 74), control: CGPoint(x: w * 0.3, y: h - 90))
        ground.addQuadCurve(to: CGPoint(x: w, y: h - 76), control: CGPoint(x: w * 0.82, y: h - 62))
        ground.addLine(to: CGPoint(x: w, y: h))
        ground.addLine(to: CGPoint(x: 0, y: h))
        ground.closeSubpath()
        context.fill(ground, with: .color(harmony.top))
    }
}
