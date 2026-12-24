import SwiftUI
import SwiftData
import TipKit

/// Every task, wherever it falls. Today only shows today; this is where
/// everything else lives.
///
/// Up top, the week ahead as a branch: a fruit per task on each day, with the
/// owl perched on the day you're looking at. Tap a day to see just that one.
/// Below, quick filters, then the tasks in
/// groups: Overdue, Today, Tomorrow, the days ahead, Later and Someday.
struct TasksView: View {
    @Environment(AppRouter.self) private var router
    @Query private var open: [TaskItem]
    @Query private var recentlyDone: [TaskItem]

    @State private var focusDay: Date?
    @State private var filter: TaskFilter = .all
    @State private var showDone = false
    @State private var clearedCheers = 0

    init() {
        _open = Query(filter: #Predicate<TaskItem> { !$0.isDone }, sort: \TaskItem.createdAt, order: .reverse)
        var done = FetchDescriptor<TaskItem>(predicate: #Predicate { $0.isDone },
                                             sortBy: [SortDescriptor(\.completedAt, order: .reverse)])
        done.fetchLimit = 60
        _recentlyDone = Query(done)
    }

    var body: some View {
        let today = Date.now.startOfDay
        let weekAgo = today.adding(days: -7)
        let doneThisWeek = recentlyDone.filter { ($0.completedAt ?? .distantPast) >= weekAgo }
        // A filter with nothing left lets go, since its chip is gone too.
        let active: TaskFilter = open.contains(where: filter.matches) ? filter : .all
        let filtered = open.filter(active.matches)
        let groups = TaskGroup.build(filtered, focus: focusDay)
        // Late means from an earlier day; a time that passed today is still today.
        let load = DayLoad(open)

        NavigationStack {
            List {
                ScreenTitle(title: String(localized: "Tasks"), subtitle: subtitle(overdue: load.overdue)) {
                    HStack(spacing: 8) {
                        CircleAction(symbol: "magnifyingglass", label: String(localized: "Search")) { router.sheet = .search }
                        CircleAction(symbol: "plus", label: String(localized: "New task")) { router.sheet = .newTask(nil) }
                    }
                }
                .cardRow(top: 4, bottom: 14)

                if !open.isEmpty {
                    WeekBranch(load: load, selection: $focusDay).cardRow(bottom: 18)
                }

                InlineAdd(day: focusDay).cardRow(bottom: 14)

                TipView(TasksTabTip()).cardRow(bottom: 10)

                if open.isEmpty {
                    AllClear(hadTasks: !doneThisWeek.isEmpty, cheers: clearedCheers) { router.sheet = .newTask(nil) }
                        .cardRow(top: 4)
                } else {
                    FilterChips(selection: Binding(get: { active }, set: { filter = $0 }), counts: TaskFilter.counts(in: open))
                        .readableRow(bottom: 4, side: 0)

                    if groups.isEmpty {
                        NothingHere(isFiltered: active != .all) {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                focusDay = nil
                                filter = .all
                            }
                        }
                        .cardRow(top: 18)
                    }

                    ForEach(groups) { group in
                        GroupHeader(group: group) {
                            if group.kind == .overdue {
                                TaskActions.moveOverdueToToday(group.tasks, router: router)
                            }
                        }
                        .cardRow(top: 20, bottom: 8)

                        ForEach(group.tasks) { task in
                            row(task, overdue: group.kind == .overdue)
                        }
                    }
                }

                if focusDay == nil && active == .all && !doneThisWeek.isEmpty {
                    doneSection(doneThisWeek)
                }

                Color.clear.frame(height: 80).cardRow()
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollIndicators(.hidden)
            .environment(\.defaultMinListRowHeight, 0)
            .readableMargins()
            .background { CanvasBackground() }
            .toolbarVisibility(.hidden, for: .navigationBar)
            .animation(.spring(response: 0.45, dampingFraction: 0.86), value: focusDay)
            .animation(.spring(response: 0.45, dampingFraction: 0.86), value: filter)
            .animation(.spring(response: 0.45, dampingFraction: 0.86), value: open.count)
            .refreshable {
                // A small secret: pull down and the owl shares a fact.
                await MainActor.run { Haptics.owl() }
                try? await Task.sleep(for: .milliseconds(450))
                await MainActor.run { router.show(Toast(message: OwlFacts.random())) }
            }
            .onChange(of: open.count) { old, new in
                // Inbox zero: the whole list, done.
                if old > 0, new == 0 {
                    clearedCheers += 1
                    Haptics.celebrate()
                }
            }
        }
    }

    private func subtitle(overdue: Int) -> String {
        if open.isEmpty { return String(localized: "All clear") }
        if overdue > 0 { return String(localized: "\(open.count) open · \(overdue) overdue") }
        return String(localized: "\(open.count) open")
    }

    private func row(_ task: TaskItem, overdue: Bool) -> some View {
        DayRow(entry: TimelineEntry(source: .task(task), section: overdue ? .overdue : .anytime, sortKey: 0)) {
            router.sheet = .task(task)
        }
        .cardRow(top: 4, bottom: 4)
        .taskSwipeActions(task)
        .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity),
                                removal: .scale(scale: 0.92).combined(with: .opacity)))
    }

    @ViewBuilder
    private func doneSection(_ done: [TaskItem]) -> some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { showDone.toggle() }
            Haptics.soft(0.4)
        } label: {
            HStack(spacing: 6) {
                SectionLabel(String(localized: "Done this week"), trailing: "\(done.count)")
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Color.inkTertiary)
                    .rotationEffect(.degrees(showDone ? 90 : 0))
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardRow(top: 24, bottom: 10)
        if showDone {
            ForEach(done) { row($0, overdue: false) }
        }
    }
}

// MARK: - Filters

/// Quick ways to narrow the list.
enum TaskFilter: Hashable, CaseIterable {
    case all, urgent, timed, goals, repeating

    var title: String {
        switch self {
        case .all: String(localized: "All")
        case .urgent: String(localized: "Priority")
        case .timed: String(localized: "Timed")
        case .goals: String(localized: "For a goal")
        case .repeating: String(localized: "Repeating")
        }
    }

    var symbol: String {
        switch self {
        case .all: "tray.full.fill"
        case .urgent: "exclamationmark.2"
        case .timed: "clock.fill"
        case .goals: "flag.fill"
        case .repeating: "repeat"
        }
    }

    var tone: StickerTone {
        switch self {
        case .all: .indigo
        case .urgent: .pink
        case .timed: .yellow
        case .goals: .cyan
        case .repeating: .mint
        }
    }

    func matches(_ task: TaskItem) -> Bool {
        switch self {
        case .all: true
        case .urgent: task.priority != .low
        case .timed: task.hasTime
        case .goals: task.goal != nil
        case .repeating: task.repeatRule != .none
        }
    }

    static func counts(in tasks: [TaskItem]) -> [TaskFilter: Int] {
        var counts: [TaskFilter: Int] = [:]
        for task in tasks {
            for filter in allCases where filter.matches(task) { counts[filter, default: 0] += 1 }
        }
        return counts
    }
}

private struct FilterChips: View {
    @Binding var selection: TaskFilter
    let counts: [TaskFilter: Int]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(TaskFilter.allCases, id: \.self) { filter in
                    let on = selection == filter
                    let n = counts[filter] ?? 0
                    if filter == .all || n > 0 {
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                selection = on && filter != .all ? .all : filter
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: filter.symbol)
                                    .font(.system(size: 12, weight: .heavy))
                                    .symbolEffect(.bounce, value: on)
                                Text(filter.title)
                                    .font(.allo(size: 14, weight: .heavy, relativeTo: .subheadline))
                                Text("\(n)")
                                    .font(.allo(size: 12, weight: .heavy, relativeTo: .caption2).monospacedDigit())
                                    .opacity(0.6)
                                    .contentTransition(.numericText(value: Double(n)))
                            }
                            .foregroundStyle(on ? (filter.tone == .indigo ? Color.white : filter.tone.deep) : Color.ink)
                            .padding(.horizontal, 14)
                            .frame(height: 38)
                            .background(on ? filter.tone.fill : Color.surface, in: .capsule)
                            .overlay(Capsule().strokeBorder(Color.hairline, lineWidth: on ? 0 : 1.5))
                        }
                        .buttonStyle(.pressable)
                        .accessibilityAddTraits(on ? .isSelected : [])
                        .transition(.scale.combined(with: .opacity))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
        .sovaFeedback(.selection, trigger: selection)
    }
}

// MARK: - Groups

/// A run of tasks under one heading.
struct TaskGroup: Identifiable {
    enum Kind: Hashable {
        case overdue, today, tomorrow, day(Date), later, someday
    }

    let kind: Kind
    let tasks: [TaskItem]
    var id: Kind { kind }

    var title: String {
        switch kind {
        case .overdue: String(localized: "Overdue")
        case .today: String(localized: "Today")
        case .tomorrow: String(localized: "Tomorrow")
        case .day(let date): date.formatted(.dateTime.weekday(.wide))
        case .later: String(localized: "Later")
        case .someday: String(localized: "Someday")
        }
    }

    var caption: String? {
        switch kind {
        case .day(let date): date.formatted(.dateTime.month(.abbreviated).day())
        case .tomorrow: Date.now.adding(days: 1).formatted(.dateTime.weekday(.abbreviated).day())
        case .later: String(localized: "After this week")
        case .someday: String(localized: "No date")
        default: nil
        }
    }

    /// Open tasks grouped by when they're due. With `focus`, only that day.
    static func build(_ tasks: [TaskItem], focus: Date?) -> [TaskGroup] {
        let today = Date.now.startOfDay
        let tomorrow = today.adding(days: 1)
        let weekOut = today.adding(days: 7)
        let order: (TaskItem, TaskItem) -> Bool = { a, b in
            let ad = a.dueDate ?? .distantFuture, bd = b.dueDate ?? .distantFuture
            if a.priorityRaw != b.priorityRaw, ad.isSameDay(as: bd) { return a.priorityRaw > b.priorityRaw }
            if ad != bd { return ad < bd }
            return a.createdAt > b.createdAt
        }

        var buckets: [Kind: [TaskItem]] = [:]
        var dayKinds = Set<Date>()
        for task in tasks {
            let kind: Kind
            if let due = task.dueDate {
                let day = due.startOfDay
                if day < today && task.isOverdue { kind = .overdue }
                else if day < tomorrow { kind = .today }
                else if day == tomorrow { kind = .tomorrow }
                else if day < weekOut { kind = .day(day); dayKinds.insert(day) }
                else { kind = .later }
            } else {
                kind = .someday
            }
            buckets[kind, default: []].append(task)
        }

        var kinds: [Kind] = [.overdue, .today, .tomorrow] + dayKinds.sorted().map { .day($0) } + [.later, .someday]
        if let focus {
            let day = focus.startOfDay
            // Overdue work belongs to today until it's done.
            kinds = day == today ? [.overdue, .today] : day == tomorrow ? [.tomorrow] : [.day(day)]
        }
        return kinds.compactMap { kind in
            guard let items = buckets[kind], !items.isEmpty else { return nil }
            return TaskGroup(kind: kind, tasks: items.sorted(by: order))
        }
    }
}

/// A group's heading: a tilted sticker icon, the name, the date, a count,
/// and for overdue work, one tap to bring it all to today.
private struct GroupHeader: View {
    let group: TaskGroup
    let onAction: () -> Void

    /// The day this group is for, if it's one day.
    private var day: Date? {
        let today = Date.now.startOfDay
        switch group.kind {
        case .today: return today
        case .tomorrow: return today.adding(days: 1)
        case .day(let date): return date
        default: return nil
        }
    }

    var body: some View {
        if group.kind == .overdue {
            HStack(spacing: 8) {
                SectionCaps(title: group.title, count: "\(group.tasks.count)", color: Color.alertInk)
                Button(action: onAction) {
                    Text(String(localized: "All to today"))
                        .font(.allo(size: 13, weight: .heavy, relativeTo: .footnote))
                        .foregroundStyle(StickerTone.pink.onPage)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(StickerTone.pink.fill.opacity(0.35), in: .capsule)
                }
                .buttonStyle(.pressable)
            }
        } else {
            let caption: String = subtitle.map { "\(group.title) · \($0)" } ?? group.title
            SectionCaps(title: caption, count: "\(group.tasks.count)")
        }
    }

    private var subtitle: String? {
        switch group.kind {
        case .today, .tomorrow: day?.formatted(.dateTime.weekday(.wide))
        case .day(let date): date.formatted(.dateTime.month(.abbreviated).day())
        default: group.caption
        }
    }

}

// MARK: - Empty states

/// Nothing left to do: the owl celebrates (with sparkles, the first time it
/// happens) and offers to add the next thing.
private struct AllClear: View {
    let hadTasks: Bool
    let cheers: Int
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(StickerTone.mint.fill).frame(width: 128, height: 128)
                OwlMark(size: 84, happy: true, celebrate: cheers)
                SparkleBurst(trigger: cheers, radius: CGSize(width: 130, height: 110), count: 14)
            }
            .padding(.top, 8)
            Text(hadTasks ? String(localized: "All clear!") : String(localized: "No tasks yet"))
                .font(.hero(34, weight: .heavy))
                .tracking(-1.2)
                .foregroundStyle(Color.ink)
            Text(hadTasks ? String(localized: "Every task is done. The owl is very proud of you.")
                          : String(localized: "Add one for today, tomorrow or someday. They'll all live here."))
                .font(.allo(.body, .semibold))
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            Button(String(localized: "New task"), action: onAdd)
                .buttonStyle(.inkCompact)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .cardBackground(Radius.hero)
    }
}

private struct NothingHere: View {
    let isFiltered: Bool
    let onReset: () -> Void

    var body: some View {
        // The same empty state as every other tab.
        EmptyState(title: isFiltered ? String(localized: "Nothing matches") : String(localized: "A free day"),
                   message: isFiltered ? String(localized: "Try another filter.") : String(localized: "Nothing planned for this day yet."),
                   actionTitle: String(localized: "Show everything"), action: onReset)
    }
}

/// True owl facts, for anyone who pulls to refresh.
enum OwlFacts {
    static let all = [
        String(localized: "🦉 Owl fact: owls can turn their heads about 270 degrees."),
        String(localized: "🦉 Owl fact: a group of owls is called a parliament."),
        String(localized: "🦉 Owl fact: owls can't move their eyes, so they turn their heads instead."),
        String(localized: "🦉 Owl fact: soft feather edges let most owls fly almost silently."),
        String(localized: "🦉 Owl fact: some owls' ears sit at different heights, to pinpoint sounds."),
        String(localized: "🦉 Owl fact: baby owls are called owlets."),
    ]

    static func random() -> String { all.randomElement() ?? all[0] }
}

#Preview {
    TasksView()
        .environment(AppRouter())
        .modelContainer(for: [TaskItem.self, Goal.self, Milestone.self, Routine.self], inMemory: true)
}
