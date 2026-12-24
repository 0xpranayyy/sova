import SwiftUI

/// How many open tasks fall on each of the next seven days. Built once per
/// render, so the branch doesn't refilter the list for every column.
struct DayLoad {
    let days: [Date]
    let counts: [Date: Int]
    /// Late tasks. They weigh on today until they're done.
    let overdue: Int

    var total: Int { counts.values.reduce(0, +) }

    init(_ tasks: [TaskItem]) {
        let today = Date.now.startOfDay
        let tomorrow = today.adding(days: 1)
        let end = today.adding(days: 7)
        days = (0..<7).map { today.adding(days: $0) }
        var counts: [Date: Int] = [:]
        for task in tasks {
            guard let due = task.dueDate else { continue }
            let day = due < tomorrow ? today : due.startOfDay
            if day < end { counts[day, default: 0] += 1 }
        }
        self.counts = counts
        overdue = tasks.filter { !$0.isDone && ($0.dueDate ?? .distantFuture) < today }.count
    }

    func count(_ day: Date) -> Int { counts[day] ?? 0 }
}

/// The week ahead as a branch: a fruit hangs from each day for every task
/// waiting there, late ones in pink. Tap a day and the owl hops over to it
/// and the list shows just that day; tap it again for everything.
struct WeekBranch: View {
    let load: DayLoad
    @Binding var selection: Date?

    @State private var hops = 0
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let height: CGFloat = 256

    private var owlColumn: Int { load.days.firstIndex { $0 == selection } ?? 0 }

    private var headline: String {
        guard let selection else {
            return load.total == 0 ? String(localized: "A free week") : String(localized: "\(load.total) to do")
        }
        if selection == load.days.first { return String(localized: "Today") }
        if load.days.count > 1, selection == load.days[1] { return String(localized: "Tomorrow") }
        return selection.formatted(.dateTime.weekday(.wide))
    }

    private var detail: String {
        guard let selection else {
            return load.overdue > 0 ? String(localized: "\(load.overdue) overdue, on today") : String(localized: "Tap a day to see just that one")
        }
        let n = load.count(selection)
        if n == 0 { return String(localized: "Nothing hanging here") }
        return n == 1 ? String(localized: "1 task") : String(localized: "\(n) tasks")
    }

    var body: some View {
        let harmony = World.branch(dark: scheme == .dark)
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .topLeading) {
                harmony.bg
                Canvas { context, size in
                    BranchArt.draw(in: context, size: size, harmony: harmony,
                                   counts: load.days.map(load.count), overdue: load.overdue)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)

                SceneTitle(caps: String(localized: "The week ahead"), headline: headline, harmony: harmony) {
                    Text(detail).lineLimit(1)
                }
                .padding(.leading, 20)
                .padding(.trailing, selection == nil ? 20 : 104)
                .padding(.top, 18)

                SceneOwl(size: 42, happy: load.total == 0, celebrate: hops, reactsToTap: false)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .position(x: World.column(owlColumn, width: w),
                              y: BranchArt.branchY(World.column(owlColumn, width: w), width: w) - 22)

                HStack(spacing: 0) {
                    ForEach(Array(load.days.enumerated()), id: \.element) { index, day in
                        dayButton(day, isToday: index == 0, harmony: harmony)
                    }
                }
                .padding(.horizontal, World.inset)
                .frame(maxHeight: .infinity, alignment: .bottom)

                if selection != nil { showAll(harmony) }
            }
        }
        .sceneCard(height: Self.height)
        .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.72), value: selection)
        .sovaFeedback(.selection, trigger: selection)
    }

    private func showAll(_ harmony: Harmony) -> some View {
        Button { selection = nil } label: {
            Text(String(localized: "Show all"))
                .font(.allo(size: 13, weight: .heavy, relativeTo: .footnote))
                .foregroundStyle(harmony.ink)
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(harmony.soft, in: .capsule)
                .contentShape(Capsule().inset(by: -6))
        }
        .buttonStyle(.pressable)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.top, 14)
        .padding(.trailing, 14)
        .transition(.opacity)
    }

    /// The day's name and date on the hill. The whole column is the target.
    private func dayButton(_ day: Date, isToday: Bool, harmony: Harmony) -> some View {
        let on: Bool = selection == day
        let ink: Color = on ? StickerTone.indigo.deep : harmony.ink
        let count: Int = load.count(day)
        return Button {
            selection = on ? nil : day
            hops += 1
            Sounds.play(.tick)
        } label: {
            VStack(spacing: 0) {
                Text(day.formatted(.dateTime.weekday(.abbreviated)).uppercased())
                    .font(.allo(size: 9.5, weight: .heavy, relativeTo: .caption2))
                    .tracking(0.5)
                    .opacity(0.75)
                Text(day.formatted(.dateTime.day()))
                    .font(.allo(size: 18, weight: .heavy, relativeTo: .headline).monospacedDigit())
                    .tracking(-0.5)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background {
                let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
                if on {
                    shape.fill(StickerTone.indigo.fill)
                } else if isToday {
                    shape.fill(harmony.isDark ? harmony.soft : Color.white.opacity(0.7))
                }
            }
            .padding(.horizontal, 2)
            .padding(.bottom, 10)
            .frame(height: 118, alignment: .bottom)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityValue(count == 1 ? String(localized: "1 task") : String(localized: "\(count) tasks"))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// The branch, its leaves and its fruit.
enum BranchArt {
    /// Where fruit hang under the branch, up to six in a bunch.
    private static let spots: [CGPoint] = [CGPoint(x: -9, y: 14), CGPoint(x: 9, y: 16), CGPoint(x: 0, y: 28),
                                           CGPoint(x: -16, y: 27), CGPoint(x: 16, y: 29), CGPoint(x: 0, y: 42)]

    /// The top edge of the branch at `x`, so things can sit on it.
    static func branchY(_ x: CGFloat, width: CGFloat) -> CGFloat {
        154 - 5 * CGFloat(sin(Double(x / max(width, 1)) * .pi * 1.7))
    }

    static func draw(in context: GraphicsContext, size: CGSize, harmony: Harmony, counts: [Int], overdue: Int) {
        let w = size.width
        context.cloud(CGPoint(x: w * 0.84, y: 82), scale: 0.8, harmony.soft)
        context.hills(size, harmony, lift: 8)

        // Bark, thicker where it leaves the trunk on the right.
        var top: [CGPoint] = [], under: [CGPoint] = []
        for step in 0...24 {
            let x = w * CGFloat(step) / 24
            let y = branchY(x, width: w)
            top.append(CGPoint(x: x, y: y))
            under.append(CGPoint(x: x, y: y + 5 + 6 * x / w))
        }
        var bark = Path()
        bark.move(to: top[0])
        for point in top.dropFirst() { bark.addLine(to: point) }
        for point in under.reversed() { bark.addLine(to: point) }
        bark.closeSubpath()
        context.fill(bark, with: .color(harmony.isDark ? harmony.mute : harmony.ink))

        // Leaves between the days, turned a little differently each time.
        for index in 0..<7 {
            let x = World.column(index, width: w) + World.columnWidth(w) * 0.5
            guard x < w - 8 else { continue }
            let y = branchY(x, width: w)
            let turn = Double(index % 3) * 0.22
            context.leaf(CGPoint(x: x, y: y + 1), length: 17, angle: -0.9 - turn, World.leaf)
            context.leaf(CGPoint(x: x - 2, y: y + 1), length: 13, angle: -2.2 + turn, World.leafDeep)
        }

        for (index, count) in counts.enumerated() where count > 0 {
            let x = World.column(index, width: w)
            let y = branchY(x, width: w) + 5
            // Center a single fruit; bunches spread out.
            let places = count == 1 ? [CGPoint(x: 0, y: 17)] : Array(spots.prefix(count))
            for spot in places {
                var stem = Path()
                stem.move(to: CGPoint(x: x + spot.x * 0.3, y: y))
                stem.addLine(to: CGPoint(x: x + spot.x, y: y + spot.y))
                context.stroke(stem, with: .color(World.leafDeep), lineWidth: 2)
            }
            for (n, spot) in places.enumerated() {
                let center = CGPoint(x: x + spot.x, y: y + spot.y)
                let late = index == 0 && n < overdue
                context.disc(center, 8, late ? StickerTone.pink.fill : StickerTone.orange.fill)
                context.disc(CGPoint(x: center.x - 2.6, y: center.y - 2.8), 2, Color.white.opacity(0.75))
            }
        }
    }
}
