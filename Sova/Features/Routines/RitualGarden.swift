import SwiftUI

/// This week as a garden: every day grows a plant, as tall as the share of
/// that day's rituals you kept, and a day you kept them all blooms.
struct RitualGarden: View {
    let routines: [Routine]
    let done: Int
    let total: Int

    @State private var grown = false
    @State private var cheers = 0
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let height: CGFloat = 222

    private var headline: String {
        if total == 0 { return String(localized: "A rest day") }
        if done == total { return String(localized: "In full bloom") }
        return done == 0 ? String(localized: "Ready to grow") : String(localized: "\(total - done) left to grow")
    }

    var body: some View {
        let harmony = World.garden(dark: scheme == .dark)
        let plots = GardenPlot.week(of: routines)
        let blooms = plots.filter { ($0.share ?? 0) >= 1 }.count
        let streak = routines.map(\.streak).max() ?? 0

        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .topLeading) {
                harmony.bg
                Canvas { context, size in
                    context.cloud(CGPoint(x: size.width * 0.91, y: 52), scale: 0.7, harmony.soft)
                    context.hills(size, harmony, lift: 22)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)

                SceneOwl(size: 54, happy: total > 0 && done == total, celebrate: cheers)
                    .overlay { SparkleBurst(trigger: cheers, radius: CGSize(width: 110, height: 80)) }
                    .position(x: w * 0.8, y: 104)
                    .accessibilityHidden(true)

                SceneTitle(caps: String(localized: "This week's garden"), headline: headline, harmony: harmony) {
                    HStack(spacing: 8) {
                        Text(blooms == 1 ? String(localized: "1 day in bloom") : String(localized: "\(blooms) days in bloom"))
                            .lineLimit(1)
                            .contentTransition(.numericText())
                        if streak > 1 { StreakSticker(streak: streak) }
                    }
                }
                .padding(.leading, 20)
                .padding(.trailing, 100)
                .padding(.top, 18)

                ForEach(Array(plots.enumerated()), id: \.element.id) { index, plot in
                    column(plot, index: index, harmony: harmony)
                        .frame(width: World.columnWidth(w))
                        .position(x: World.column(index, width: w), y: Self.height - 58)
                }
            }
        }
        .sceneCard(height: Self.height)
        .onAppear { grown = true }
        .onChange(of: done) { old, new in
            // Today's screen plays the haptics; here the owl just cheers.
            if total > 0, new == total, old < total { cheers += 1 }
        }
    }

    private func column(_ plot: GardenPlot, index: Int, harmony: Harmony) -> some View {
        let growth: Double = grown || reduceMotion ? plot.growth : 0
        return VStack(spacing: 5) {
            GardenPlant(growth: growth, petal: GardenPlant.petals[index % GardenPlant.petals.count],
                        soil: harmony.top, isAhead: plot.isAhead)
                .frame(width: 48, height: 74)
                .animation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.7).delay(Double(index) * 0.05),
                           value: growth)
            Text(plot.day.formatted(.dateTime.weekday(.narrow)))
                .font(.allo(size: 12, weight: .heavy, relativeTo: .caption2))
                .foregroundStyle(plot.isToday ? StickerTone.indigo.deep : harmony.mute)
                .frame(width: 24, height: 24)
                .background(plot.isToday ? StickerTone.indigo.fill : Color.clear, in: .circle)
        }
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
    let soil: Color
    var isAhead = false

    static let petals: [Color] = [StickerTone.pink.fill, StickerTone.yellow.fill, .white, StickerTone.orange.fill,
                                  StickerTone.lilac.lip, StickerTone.cyan.fill, StickerTone.pink.fill]

    var animatableData: Double {
        get { growth }
        set { growth = newValue }
    }

    var body: some View {
        Canvas { context, size in
            Self.draw(in: context, size: size, growth: growth, petal: petal, soil: soil, isAhead: isAhead)
        }
    }

    static func draw(in context: GraphicsContext, size: CGSize, growth: Double, petal: Color, soil: Color, isAhead: Bool) {
        let g = CGFloat(max(growth, 0))
        let base = CGPoint(x: size.width / 2, y: size.height - 5)
        let mound = CGRect(x: base.x - 13, y: base.y - 4, width: 26, height: 9)
        context.fill(Path(ellipseIn: mound), with: .color(soil.opacity(isAhead ? 0.5 : 1)))
        guard g > 0.01 else {
            if !isAhead { context.disc(CGPoint(x: base.x, y: base.y - 3), 2.5, World.leafDeep) }
            return
        }

        let tall = 46 * min(g, 1.08)
        let lean = 3 * g
        let head = CGPoint(x: base.x + lean, y: base.y - tall)
        var stem = Path()
        stem.move(to: base)
        stem.addQuadCurve(to: head, control: CGPoint(x: base.x - lean, y: base.y - tall * 0.5))
        context.stroke(stem, with: .color(World.leafDeep), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))

        let leaf = 7 + 10 * min(g, 1)
        let joint = CGPoint(x: base.x - lean * 0.4, y: base.y - tall * 0.34)
        context.leaf(joint, length: leaf, angle: -0.55, World.leaf)
        context.leaf(joint, length: leaf, angle: -.pi + 0.55, World.leaf)

        // The bud swells first; the petals open only at the end.
        let open = min(max((g - 0.7) / 0.3, 0), 1.1)
        let bud = min(max((g - 0.35) / 0.3, 0), 1) * 6.5
        if open > 0 {
            for index in 0..<6 {
                let angle = Double(index) / 6 * 2 * .pi - .pi / 2
                let reach = 9 * open
                context.disc(CGPoint(x: head.x + CGFloat(cos(angle)) * reach, y: head.y + CGFloat(sin(angle)) * reach),
                             6.6 * open, petal)
            }
        }
        if bud > 2 {
            context.disc(head, bud, open > 0 ? StickerTone.yellow.lip : petal)
        } else {
            context.leaf(head, length: 9, angle: -1.9, World.leaf)
            context.leaf(head, length: 9, angle: -1.1, World.leaf)
        }
    }
}
