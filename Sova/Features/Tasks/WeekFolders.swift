import SwiftUI

/// How many open tasks fall on each of the next seven days. Built once per
/// render, so the week doesn't refilter the list for every column.
struct DayLoad {
    let days: [Date]
    let counts: [Date: Int]
    /// Late tasks. They weigh on today until they're done.
    let overdue: Int
    /// Everything open, dated or not. A daily task already done today doesn't
    /// count again just because tomorrow's is waiting.
    let open: Int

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
        open = tasks.filter { !$0.isNextRound }.count
        overdue = tasks.filter { !$0.isDone && ($0.dueDate ?? .distantFuture) < today }.count
    }

    func count(_ day: Date) -> Int { counts[day] ?? 0 }
}

/// The top of Tasks: a folder for each of the next seven days, with a sheet
/// of paper sticking out for every task inside, late ones in pink. Tap a
/// folder and the owl hops over to it and the list shows just that day; tap
/// it again for everything.
struct WeekFolders: View {
    let load: DayLoad
    @Binding var selection: Date?
    var actions: [PosterAction] = []

    @State private var hops = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let height: CGFloat = 348
    /// How far a folder stands above the sheet.
    private static let folder: CGFloat = 72
    private static let tones: [StickerTone] = [.yellow, .cyan, .pink, .mint, .lilac, .lime, .cyan]

    private var headline: String {
        guard let selection else {
            return load.open == 0 ? String(localized: "All clear.") : String(localized: "\(load.open) to do.")
        }
        if selection == load.days.first { return String(localized: "Today.") }
        if load.days.count > 1, selection == load.days[1] { return String(localized: "Tomorrow.") }
        return selection.formatted(.dateTime.weekday(.wide)) + "."
    }

    private var detail: String {
        guard let selection else {
            if load.open == 0 { return String(localized: "Nothing waiting for you") }
            return load.overdue > 0 ? String(localized: "\(load.overdue) overdue") : String(localized: "Tap a day to open it")
        }
        let n = load.count(selection)
        if n == 0 { return String(localized: "Nothing in here") }
        return n == 1 ? String(localized: "1 task") : String(localized: "\(n) tasks")
    }

    var body: some View {
        Poster(harmony: World.tasks, caption: String(localized: "Tasks"), headline: [headline], detail: detail,
               height: Self.height, actions: actions) { size in
            let edge: CGFloat = size.height - Radius.sheet
            let width: CGFloat = World.columnWidth(size.width)
            ForEach(Array(load.days.enumerated()), id: \.element) { index, day in
                folder(day, index: index, width: width - 5)
                    .position(x: World.column(index, width: size.width), y: edge - 60)
            }
            owl(size: size, edge: edge)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.72), value: selection)
        .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.72), value: load.counts)
        .sovaFeedback(.selection, trigger: selection)
    }

    /// How many sheets stick out of a day's folder.
    private func sheets(_ day: Date) -> Int { min(load.count(day), 4) }

    private func rise(_ day: Date) -> CGFloat { selection == day ? 12 : 0 }

    private func owl(size: CGSize, edge: CGFloat) -> some View {
        let column: Int = load.days.firstIndex { $0 == selection } ?? 0
        let day: Date = load.days[column]
        let top: CGFloat = edge - Self.folder - rise(day) - CGFloat(sheets(day)) * 8
        return SceneOwl(size: 40, happy: load.open == 0, celebrate: hops, reactsToTap: false)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .position(x: World.column(column, width: size.width), y: top - 23)
    }

    private func folder(_ day: Date, index: Int, width: CGFloat) -> some View {
        let on: Bool = selection == day
        let count: Int = load.count(day)
        let shown: Int = sheets(day)
        let tone: StickerTone = on ? .indigo : Self.tones[index % Self.tones.count]
        let shape = UnevenRoundedRectangle(topLeadingRadius: 15, topTrailingRadius: 15, style: .continuous)
        return Button {
            selection = on ? nil : day
            hops += 1
            Sounds.play(.tick)
        } label: {
            ZStack(alignment: .top) {
                ForEach(0..<shown, id: \.self) { sheet in
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(index == 0 && sheet < load.overdue ? StickerTone.pink.fill : Color.white)
                        .overlay(alignment: .top) {
                            Capsule().fill(Color.navy.opacity(0.22)).frame(width: width * 0.42, height: 2.5).padding(.top, 4)
                        }
                        .frame(width: width - 9, height: 56)
                        .rotationEffect(.degrees(sheet.isMultiple(of: 2) ? -2 : 2))
                        .offset(y: CGFloat(sheet - shown) * 8)
                }
                VStack(spacing: -1) {
                    Text(index == 0 ? String(localized: "Today") : day.formatted(.dateTime.weekday(.abbreviated)))
                        .font(.allo(size: 12, weight: .semibold, relativeTo: .caption2))
                    Text(day.formatted(.dateTime.day()))
                        .font(.hero(23, weight: .heavy))
                        .tracking(-1)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(on ? Color.white : Color.navy)
                .padding(.top, 11)
                .frame(width: width, height: 130, alignment: .top)
                .background(on ? Color.navy : tone.fill, in: shape)
            }
            .padding(.top, 53)
            .offset(y: -rise(day))
            .frame(width: width, height: 130, alignment: .top)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityValue(count == 1 ? String(localized: "1 task") : String(localized: "\(count) tasks"))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
