import SwiftUI

/// The top of Goals: all of them on one mountain. Each goal is a flag in its
/// own color, as far up the trail as it is done, and the owl waits on top.
struct GoalSummit: View {
    let goals: [Goal]
    let achieved: Int
    var actions: [PosterAction] = []

    @State private var climbed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let height: CGFloat = 348

    private var average: Double {
        goals.isEmpty ? (achieved > 0 ? 1 : 0) : goals.map(\.progress).reduce(0, +) / Double(goals.count)
    }

    private var percent: Int { Int((average * 100).rounded()) }
    private var isNew: Bool { goals.isEmpty && achieved == 0 }

    private var headline: String {
        if isNew { return String(localized: "Aim high.") }
        return goals.isEmpty ? String(localized: "On top.") : String(localized: "\(percent)% up.")
    }

    private var detail: String {
        if isNew { return String(localized: "Pick something big") }
        if goals.isEmpty { return String(localized: "Every goal reached") }
        return goals.count == 1 ? String(localized: "on your goal") : String(localized: "across \(goals.count) goals")
    }

    /// The goal with the nearest deadline.
    private var nextDeadline: Goal? {
        goals.filter { $0.deadline != nil }.min { ($0.deadline ?? .distantFuture) < ($1.deadline ?? .distantFuture) }
    }

    var body: some View {
        let climbers = Array(goals.sorted { $0.progress < $1.progress }.suffix(6))
        let marks = SummitArt.spread(climbers.map(\.progress))
        let up: Bool = climbed || reduceMotion

        Poster(harmony: World.goals, caption: String(localized: "Goals"), headline: [headline], detail: detail,
               height: Self.height, actions: actions) { size in
            let peak = SummitArt.peak(size)
            ZStack {
                Canvas { context, size in SummitArt.draw(in: context, size: size) }
                ForEach(Array(climbers.enumerated()), id: \.element.id) { index, goal in
                    TrailFlag(place: up ? marks[index] : 0, color: StickerTone(goal.accent).fill)
                        .animation(reduceMotion ? nil : .spring(response: 1.0, dampingFraction: 0.85).delay(Double(index) * 0.07),
                                   value: up ? marks[index] : 0)
                }
                SceneOwl(size: 54, happy: average >= 0.5, reactsToTap: false)
                    .position(x: peak.x, y: peak.y - 24)
                if let goal = nextDeadline, let text = goal.deadlineText {
                    deadline(goal, text: text)
                        .frame(width: size.width * 0.36, alignment: .leading)
                        .position(x: 20 + size.width * 0.18, y: size.height - Radius.sheet - 48)
                }
            }
            .accessibilityHidden(true)
        }
        .onAppear { climbed = true }
    }

    /// The nearest deadline: the goal's name, then how long is left.
    private func deadline(_ goal: Goal, text: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(goal.title)
                .font(.allo(size: 14, weight: .heavy, relativeTo: .footnote))
                .foregroundStyle(Color.navy)
            Text(text)
                .font(.allo(size: 13, weight: .semibold, relativeTo: .caption))
                .foregroundStyle((goal.daysLeft ?? 1) < 0 ? StickerTone.orange.lip : Color.navy.opacity(0.75))
        }
        .lineLimit(1)
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .background(Color.white, in: .rect(cornerRadius: 16, style: .continuous))
    }
}

/// A pennant planted on the trail. It follows the path as it climbs.
private struct TrailFlag: View, Animatable {
    var place: Double
    let color: Color

    var animatableData: Double {
        get { place }
        set { place = newValue }
    }

    var body: some View {
        Canvas { context, size in
            SummitArt.flag(in: context, at: SummitArt.point(place, size: size), color: color)
        }
        .allowsHitTesting(false)
    }
}

/// The mountain, its trail, and where things stand on it.
enum SummitArt {
    static func peak(_ size: CGSize) -> CGPoint { CGPoint(x: size.width * 0.70, y: 122) }

    /// The trail's turns, from the foot to just below the peak.
    private static func turns(_ size: CGSize) -> [CGPoint] {
        let w = size.width, h = size.height
        let foot = h - Radius.sheet - 16, top: CGFloat = 138
        func y(_ share: CGFloat) -> CGFloat { foot + (top - foot) * share }
        return [CGPoint(x: w * 0.50, y: y(0)), CGPoint(x: w * 0.88, y: y(0.27)), CGPoint(x: w * 0.60, y: y(0.53)),
                CGPoint(x: w * 0.77, y: y(0.77)), CGPoint(x: w * 0.70, y: y(1))]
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

    static func draw(in context: GraphicsContext, size: CGSize) {
        let w = size.width, h = size.height
        let peak = peak(size)

        context.cloud(CGPoint(x: w * 0.96, y: 156), scale: 0.95)

        var range = Path()
        range.move(to: CGPoint(x: -w * 0.2, y: h))
        range.addLine(to: CGPoint(x: w * 0.13, y: h - 142))
        range.addQuadCurve(to: CGPoint(x: w * 0.19, y: h - 142), control: CGPoint(x: w * 0.16, y: h - 156))
        range.addLine(to: CGPoint(x: w * 0.56, y: h))
        range.closeSubpath()
        context.fill(range, with: .color(StickerTone.pink.lip))

        // The peak has rounded shoulders, so it belongs with the hills.
        var mountain = Path()
        mountain.move(to: CGPoint(x: w * 0.30, y: h))
        mountain.addLine(to: CGPoint(x: peak.x - 12, y: peak.y + 8))
        mountain.addQuadCurve(to: CGPoint(x: peak.x + 12, y: peak.y + 8), control: CGPoint(x: peak.x, y: peak.y - 8))
        mountain.addLine(to: CGPoint(x: w * 1.10, y: h))
        mountain.closeSubpath()
        context.fill(mountain, with: .color(StickerTone.lilac.lip))

        // Snow runs down both flanks to the same height, with a soft hem.
        func flank(_ y: CGFloat, left: Bool) -> CGPoint {
            let share = (y - peak.y - 8) / (h - peak.y - 8)
            let top = peak.x + (left ? -12 : 12), foot = left ? w * 0.30 : w * 1.10
            return CGPoint(x: top + (foot - top) * share, y: y)
        }
        let hem = peak.y + 46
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
        context.stroke(trail, with: .color(.white), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round, dash: [0.1, 11]))
    }

    static func flag(in context: GraphicsContext, at foot: CGPoint, color: Color) {
        var pole = Path()
        pole.move(to: foot)
        pole.addLine(to: CGPoint(x: foot.x, y: foot.y - 36))
        var cloth = Path()
        cloth.move(to: CGPoint(x: foot.x, y: foot.y - 36))
        cloth.addLine(to: CGPoint(x: foot.x + 26, y: foot.y - 27))
        cloth.addLine(to: CGPoint(x: foot.x, y: foot.y - 17))
        cloth.closeSubpath()
        context.stroke(cloth, with: .color(color), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        context.fill(cloth, with: .color(color))
        context.stroke(pole, with: .color(.navy), style: StrokeStyle(lineWidth: 4, lineCap: .round))
    }
}
