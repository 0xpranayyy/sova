import SwiftUI

/// Your goals on one mountain. Each goal is a flag in its own color, as far
/// up the trail as it is done, and the owl waits at the top.
struct GoalSummit: View {
    let goals: [Goal]
    let achieved: Int

    @State private var climbed = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let height: CGFloat = 238

    private var average: Double {
        goals.isEmpty ? (achieved > 0 ? 1 : 0) : goals.map(\.progress).reduce(0, +) / Double(goals.count)
    }

    private var percent: Int { Int((average * 100).rounded()) }

    /// The goal with the nearest deadline.
    private var nextDeadline: Goal? {
        goals.filter { $0.deadline != nil }.min { ($0.deadline ?? .distantFuture) < ($1.deadline ?? .distantFuture) }
    }

    var body: some View {
        let harmony = World.mountain(dark: scheme == .dark)
        let climbers = Array(goals.sorted { $0.progress < $1.progress }.suffix(6))
        let marks = SummitArt.spread(climbers.map(\.progress))
        let up: Bool = climbed || reduceMotion

        GeometryReader { geo in
            let peak = SummitArt.peak(geo.size)
            ZStack(alignment: .topLeading) {
                harmony.bg
                Canvas { context, size in SummitArt.draw(in: context, size: size, harmony: harmony) }

                ForEach(Array(climbers.enumerated()), id: \.element.id) { index, goal in
                    TrailFlag(place: up ? marks[index] : 0, color: StickerTone(goal.accent).fill, ink: harmony.ink)
                        .animation(reduceMotion ? nil : .spring(response: 1.0, dampingFraction: 0.85).delay(Double(index) * 0.07),
                                   value: up ? marks[index] : 0)
                }

                SceneOwl(size: 40, happy: average >= 0.5, reactsToTap: false)
                    .position(x: peak.x, y: peak.y - 17)

                SceneTitle(caps: String(localized: "The climb"),
                           headline: goals.isEmpty ? String(localized: "At the top") : String(localized: "\(percent)% up"),
                           harmony: harmony) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(goals.count == 1 ? String(localized: "on your goal")
                             : goals.isEmpty ? String(localized: "every goal reached")
                             : String(localized: "across \(goals.count) goals"))
                        if let goal = nextDeadline, let text = goal.deadlineText {
                            deadline(goal, text: text, harmony: harmony)
                        }
                    }
                }
                .frame(width: geo.size.width * 0.46, alignment: .leading)
                .padding(.leading, 20)
                .padding(.top, 18)
            }
        }
        .sceneCard(height: Self.height)
        .onAppear { climbed = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "The climb"))
        .accessibilityValue(String(localized: "\(percent) percent average across \(goals.count) goals"))
    }

    /// The nearest deadline: the goal's name, then how long is left.
    private func deadline(_ goal: Goal, text: String, harmony: Harmony) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(goal.title)
                .foregroundStyle(harmony.ink)
            Text(text)
                .foregroundStyle((goal.daysLeft ?? 1) < 0 && !harmony.isDark ? Color.alertInk : harmony.mute)
        }
        .font(.allo(size: 12, weight: .heavy, relativeTo: .caption))
        .lineLimit(1)
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background(harmony.soft, in: .rect(cornerRadius: 14, style: .continuous))
    }
}

/// A pennant planted on the trail. It follows the path as it climbs.
private struct TrailFlag: View, Animatable {
    var place: Double
    let color: Color
    let ink: Color

    var animatableData: Double {
        get { place }
        set { place = newValue }
    }

    var body: some View {
        Canvas { context, size in
            SummitArt.flag(in: context, at: SummitArt.point(place, size: size), color: color, ink: ink)
        }
        .allowsHitTesting(false)
    }
}

/// The mountain, its trail, and where things stand on it.
enum SummitArt {
    static func peak(_ size: CGSize) -> CGPoint { CGPoint(x: size.width * 0.72, y: 70) }

    /// The trail's turns, from the foot to just below the peak.
    private static func turns(_ size: CGSize) -> [CGPoint] {
        let w = size.width, h = size.height
        return [CGPoint(x: w * 0.50, y: h - 26), CGPoint(x: w * 0.86, y: h - 62), CGPoint(x: w * 0.61, y: h - 98),
                CGPoint(x: w * 0.77, y: h - 130), CGPoint(x: w * 0.715, y: 84)]
    }

    /// A place on the trail, 0 at the foot and 1 at the top, by distance walked.
    static func point(_ place: Double, size: CGSize) -> CGPoint {
        let turns = turns(size)
        let legs = zip(turns, turns.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }
        var left = CGFloat(min(max(place, 0), 1)) * legs.reduce(0, +)
        for (index, leg) in legs.enumerated() {
            if left <= leg || index == legs.count - 1 {
                let share = leg == 0 ? 0 : min(left / leg, 1)
                let a = turns[index], b = turns[index + 1]
                return CGPoint(x: a.x + (b.x - a.x) * share, y: a.y + (b.y - a.y) * share)
            }
            left -= leg
        }
        return turns[turns.count - 1]
    }

    /// Nudges goals with nearly the same progress apart, so every flag shows.
    /// Expects progress in rising order, and keeps that order.
    static func spread(_ progress: [Double], gap: Double = 0.085) -> [Double] {
        var places = progress.map { min(max($0, 0), 1) * 0.94 + 0.02 }
        for index in places.indices.dropFirst() { places[index] = max(places[index], places[index - 1] + gap) }
        // Too high at the top? Push back down from there.
        var ceiling = 0.97
        for index in places.indices.reversed() {
            places[index] = min(places[index], ceiling)
            ceiling = places[index] - gap
        }
        return places
    }

    static func draw(in context: GraphicsContext, size: CGSize, harmony: Harmony) {
        let w = size.width, h = size.height
        let peak = peak(size)
        let rock = harmony.isDark ? harmony.soft : StickerTone.lilac.lip

        context.sparkle(CGPoint(x: w * 0.93, y: 34), 9, harmony.isDark ? StickerTone.yellow.fill : .white)
        context.sparkle(CGPoint(x: w * 0.55, y: 40), 6, harmony.isDark ? StickerTone.mint.fill : .white)
        context.cloud(CGPoint(x: w * 0.95, y: 112), scale: 0.8, harmony.soft)

        var range = Path()
        range.move(to: CGPoint(x: -10, y: h))
        range.addLine(to: CGPoint(x: w * 0.2, y: h - 76))
        range.addLine(to: CGPoint(x: w * 0.5, y: h))
        range.closeSubpath()
        context.fill(range, with: .color(harmony.top))

        // The peak has rounded shoulders, so it belongs with the hills.
        var mountain = Path()
        mountain.move(to: CGPoint(x: w * 0.30, y: h))
        mountain.addLine(to: CGPoint(x: peak.x - 12, y: peak.y + 8))
        mountain.addQuadCurve(to: CGPoint(x: peak.x + 12, y: peak.y + 8), control: CGPoint(x: peak.x, y: peak.y - 8))
        mountain.addLine(to: CGPoint(x: w * 1.10, y: h))
        mountain.closeSubpath()
        context.fill(mountain, with: .color(rock))

        // Snow runs down both flanks to the same height, with a soft hem.
        func flank(_ y: CGFloat, left: Bool) -> CGPoint {
            let share = (y - peak.y - 8) / (h - peak.y - 8)
            let top = peak.x + (left ? -12 : 12), foot = left ? w * 0.30 : w * 1.10
            return CGPoint(x: top + (foot - top) * share, y: y)
        }
        let hem = peak.y + 36
        let l = flank(hem, left: true), r = flank(hem, left: false)
        var snow = Path()
        snow.move(to: l)
        snow.addLine(to: CGPoint(x: peak.x - 12, y: peak.y + 8))
        snow.addQuadCurve(to: CGPoint(x: peak.x + 12, y: peak.y + 8), control: CGPoint(x: peak.x, y: peak.y - 8))
        snow.addLine(to: r)
        let wide = r.x - l.x
        for bump in 0..<3 {
            let from = r.x - wide * CGFloat(bump) / 3, to = r.x - wide * CGFloat(bump + 1) / 3
            snow.addQuadCurve(to: CGPoint(x: to, y: hem), control: CGPoint(x: (from + to) / 2, y: hem + (bump == 1 ? 20 : 13)))
        }
        snow.closeSubpath()
        context.fill(snow, with: .color(.white))

        var trail = Path()
        let turns = turns(size)
        trail.move(to: turns[0])
        for point in turns.dropFirst().dropLast() { trail.addLine(to: point) }
        context.stroke(trail, with: .color(Color.white.opacity(harmony.isDark ? 0.45 : 0.8)),
                       style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round, dash: [0.1, 8]))

        var ground = Path()
        ground.move(to: CGPoint(x: 0, y: h - 14))
        ground.addQuadCurve(to: CGPoint(x: w, y: h - 12), control: CGPoint(x: w * 0.5, y: h - 34))
        ground.addLine(to: CGPoint(x: w, y: h))
        ground.addLine(to: CGPoint(x: 0, y: h))
        ground.closeSubpath()
        context.fill(ground, with: .color(harmony.pill))
    }

    static func flag(in context: GraphicsContext, at foot: CGPoint, color: Color, ink: Color) {
        var pole = Path()
        pole.move(to: foot)
        pole.addLine(to: CGPoint(x: foot.x, y: foot.y - 28))
        var cloth = Path()
        cloth.move(to: CGPoint(x: foot.x, y: foot.y - 29))
        cloth.addLine(to: CGPoint(x: foot.x + 20, y: foot.y - 22))
        cloth.addLine(to: CGPoint(x: foot.x, y: foot.y - 14))
        cloth.closeSubpath()
        // A white edge keeps every color clear of the rock behind it.
        context.stroke(cloth, with: .color(.white), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
        context.stroke(cloth, with: .color(color), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
        context.fill(cloth, with: .color(color))
        context.stroke(pole, with: .color(StickerTone.indigo.border), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        context.disc(foot, 3.5, .white)
    }
}
