import SwiftUI

/// The top of Rituals: this week as a garden. Every day grows a flower, as
/// tall as the share of that day's rituals you kept, and a day you kept them
/// all blooms. The owl watches from behind the hill.
struct RitualGarden: View {
    let routines: [Routine]
    let done: Int
    let total: Int
    var actions: [PosterAction] = []

    @State private var grown = false
    @State private var cheers = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let height: CGFloat = 324
    /// The hill the flowers stand on, above the sheet.
    private static let hill: CGFloat = 42

    private var headline: String {
        if routines.isEmpty { return String(localized: "Plant one.") }
        if total == 0 { return String(localized: "Rest day.") }
        if done == total { return String(localized: "Full bloom.") }
        return done == 0 ? String(localized: "Let's grow.") : String(localized: "\(total - done) left.")
    }

    private func detail(blooms: Int, streak: Int) -> String {
        if routines.isEmpty { return String(localized: "Little things, every day") }
        var parts: [String] = []
        if total > 0 { parts.append(String(localized: "\(done) of \(total) today")) }
        if streak > 1 { parts.append(String(localized: "\(streak)-day streak")) }
        if parts.count < 2, blooms > 0 {
            parts.append(blooms == 1 ? String(localized: "1 day in bloom") : String(localized: "\(blooms) days in bloom"))
        }
        return parts.isEmpty ? String(localized: "Nothing scheduled today") : parts.joined(separator: " · ")
    }

    var body: some View {
        let plots = GardenPlot.week(of: routines)
        let blooms = plots.filter { ($0.share ?? 0) >= 1 }.count
        let streak = routines.map(\.streak).max() ?? 0

        Poster(harmony: World.rituals, caption: String(localized: "Rituals"), headline: [headline],
               detail: detail(blooms: blooms, streak: streak), height: Self.height, actions: actions) { size in
            let edge: CGFloat = size.height - Radius.sheet
            let ground: CGFloat = edge - Self.hill
            SceneOwl(size: 118, happy: total > 0 && done == total, celebrate: cheers)
                .overlay { SparkleBurst(trigger: cheers, radius: CGSize(width: 130, height: 100)) }
                .position(x: size.width * 0.8, y: ground - 36)
            Canvas { context, size in
                var hill = Path()
                hill.move(to: CGPoint(x: 0, y: ground + 4))
                hill.addQuadCurve(to: CGPoint(x: size.width, y: ground + 4), control: CGPoint(x: size.width / 2, y: ground - 14))
                hill.addLine(to: CGPoint(x: size.width, y: size.height))
                hill.addLine(to: CGPoint(x: 0, y: size.height))
                hill.closeSubpath()
                context.fill(hill, with: .color(World.leaf))
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            ForEach(Array(plots.enumerated()), id: \.element.id) { index, plot in
                column(plot, index: index)
                    .position(x: World.column(index, width: size.width), y: edge - 72)
            }
        }
        .onAppear { grown = true }
        .onChange(of: done) { old, new in
            // Today's screen plays the haptics; here the owl just cheers.
            if total > 0, new == total, old < total { cheers += 1 }
        }
    }

    private func column(_ plot: GardenPlot, index: Int) -> some View {
        let growth: Double = grown || reduceMotion ? plot.growth : 0
        return VStack(spacing: 4) {
            GardenPlant(growth: growth, petal: GardenPlant.petals[index % GardenPlant.petals.count], isAhead: plot.isAhead)
                .frame(width: 60, height: 110)
                .animation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.7).delay(Double(index) * 0.05),
                           value: growth)
            Text(plot.day.formatted(.dateTime.weekday(.narrow)))
                .font(.allo(size: 14, weight: .heavy, relativeTo: .caption))
                .foregroundStyle(plot.isToday ? Color.navy : Color.white)
                .frame(width: 26, height: 26)
                .background(plot.isToday ? Color.white : Color.clear, in: .circle)
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(plot.day.formatted(.dateTime.weekday(.wide)))
        .accessibilityValue(plot.spoken)
    }
}

/// One day of the garden.
struct GardenPlot: Identifiable {
    let day: Date
    /// The share of that day's rituals kept; nil on rest days and days ahead.
    let share: Double?
    let isToday: Bool
    let isAhead: Bool

    var id: Date { day }

    /// 0 is a seed and 1 a flower. Anything short of a whole day stays a bud,
    /// so a bloom always means a day you kept in full.
    var growth: Double {
        guard let share, share > 0 else { return 0 }
        return share >= 1 ? 1 : 0.28 + 0.4 * share
    }

    var spoken: String {
        if isAhead { return String(localized: "Upcoming") }
        guard let share else { return String(localized: "Rest") }
        return share.formatted(.percent.precision(.fractionLength(0)))
    }

    static func week(of routines: [Routine]) -> [GardenPlot] {
        let today = Date.now.startOfDay
        let start = Calendar.sova.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        return (0..<7).map { offset in
            let day = start.adding(days: offset)
            let due = day > today ? [] : routines.filter { $0.isScheduled(on: day) && $0.createdAt.startOfDay <= day }
            let share: Double? = due.isEmpty ? nil : Double(due.filter { $0.isDone(on: day) }.count) / Double(due.count)
            return GardenPlot(day: day, share: share, isToday: day == today, isAhead: day > today)
        }
    }
}

/// A plant that grows without ever swapping drawings: seed, sprout, bud,
/// flower are all one drawing at a different `growth`.
struct GardenPlant: View, Animatable {
    var growth: Double
    let petal: Color
    var isAhead = false

    /// No yellow at the end of the week, where the owl stands behind.
    static let petals: [Color] = [StickerTone.pink.fill, .white, StickerTone.orange.fill, StickerTone.yellow.fill,
                                  StickerTone.lilac.fill, .white, StickerTone.pink.fill]

    var animatableData: Double {
        get { growth }
        set { growth = newValue }
    }

    var body: some View {
        Canvas { context, size in
            Self.draw(in: context, size: size, growth: growth, petal: petal, isAhead: isAhead)
        }
    }

    static func draw(in context: GraphicsContext, size: CGSize, growth: Double, petal: Color, isAhead: Bool) {
        let g = CGFloat(max(growth, 0))
        let base = CGPoint(x: size.width / 2, y: size.height - 2)
        guard g > 0.01 else {
            context.disc(CGPoint(x: base.x, y: base.y - 3), 3.5, isAhead ? World.leafDeep : .white)
            return
        }

        let tall = 72 * min(g, 1.06)
        let lean = 4 * g
        let head = CGPoint(x: base.x + lean, y: base.y - tall)
        var stem = Path()
        stem.move(to: base)
        stem.addQuadCurve(to: head, control: CGPoint(x: base.x - lean, y: base.y - tall * 0.5))
        context.stroke(stem, with: .color(World.leafDeep), style: StrokeStyle(lineWidth: 6, lineCap: .round))

        let leaf = 11 + 13 * min(g, 1)
        let joint = CGPoint(x: base.x - lean * 0.4, y: base.y - tall * 0.3)
        context.leaf(joint, length: leaf, angle: -0.6, World.leafDeep)
        context.leaf(joint, length: leaf, angle: -.pi + 0.6, World.leafDeep)

        // The bud swells first; the petals open only at the end.
        let open = min(max((g - 0.7) / 0.3, 0), 1.1)
        let bud = min(max((g - 0.35) / 0.3, 0), 1) * 9
        if open > 0 {
            for index in 0..<6 {
                let angle = Double(index) / 6 * 2 * .pi - .pi / 2
                let reach = 13.5 * open
                context.disc(CGPoint(x: head.x + CGFloat(cos(angle)) * reach, y: head.y + CGFloat(sin(angle)) * reach),
                             9.5 * open, petal)
            }
        }
        if bud > 3 {
            context.disc(head, bud, open > 0 ? .navy : petal)
        } else {
            context.leaf(head, length: 13, angle: -1.95, World.leafDeep)
            context.leaf(head, length: 13, angle: -1.1, World.leafDeep)
        }
    }
}
