import SwiftUI
import SwiftData

/// How you've been doing: the week as a constellation under the share of
/// rituals you kept, the numbers as soft stickers, your power day
/// and best time of day, the most consistent rituals, a heatmap you can tap, and badges to collect.
///
/// Everything is read from one index built per render, so the screen scans
/// your history once instead of once per heatmap square.
struct InsightsView: View {
    @Environment(AppRouter.self) private var router
    @Query private var tasks: [TaskItem]
    @Query(sort: \Routine.order) private var routines: [Routine]
    @Query private var goals: [Goal]

    @State private var range: InsightRange = .month
    @State private var picked: Date?
    @State private var owlTaps = 0
    @State private var secret = 0
    @AppStorage("weeklyReviewHidden") private var reviewHiddenWeek = 0

    static let weeks = 17
    static let mintInk = Color.positive
    static let mintWash = Color(light: 0xC9FAE6, dark: 0x10332B)

    var body: some View {
        let index = ActivityIndex(tasks: tasks, routines: routines, days: max(Self.weeks * 7, 180))
        let current = consistency(days: range.days)
        let previous = consistency(days: range.days, endingDaysAgo: range.days)
        let delta = Int(((current - previous) * 100).rounded())
        let canCompare = routines.contains { $0.createdAt < Date.now.adding(days: -range.days) }
        let hasHistory = !routines.isEmpty || index.tasksDone > 0
        let badges = Badge.all(index: index, routines: routines, goals: goals, weekKept: Badge.weekKept(routines))

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ScreenTitle(title: String(localized: "Insights"), subtitle: range.subtitle) { EmptyView() }
                        .padding(.top, 4)

                    if WeeklyReview.isReviewTime, reviewHiddenWeek != WeeklyReview.weekKey {
                        let review = WeeklyReview(tasks: tasks, routines: routines, goals: goals.filter { !$0.isArchived })
                        if review.hasAnything {
                            WeeklyReviewCard(review: review) {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                    reviewHiddenWeek = WeeklyReview.weekKey
                                }
                            }
                            .transition(.scale(scale: 0.96).combined(with: .opacity))
                        }
                    }

                    RangePicker(selection: $range)

                    WeekConstellation(kept: current, delta: delta, canCompare: canCompare, hasHistory: hasHistory,
                                      rangeName: range.short, days: index.lastSeven,
                                      owlHappy: current >= 0.5 || owlTaps > 0, secret: secret, onOwl: pokeOwl)

                    HStack(spacing: 8) {
                        StatSticker(label: String(localized: "Tasks"), value: "\(index.tasks(inLast: range.days))", tone: .pink)
                        StatSticker(label: String(localized: "Streak"), value: "\(routines.map(\.streak).max() ?? 0)d", tone: .orange)
                        StatSticker(label: String(localized: "Goals"), value: "\(Int((goalAverage * 100).rounded()))%", tone: .lime)
                    }

                    if hasHistory {
                        FlowLayout(spacing: 8) {
                            if let day = index.powerWeekday {
                                FactChip(text: "⚡ " + String(localized: "Power day · \(Calendar.current.shortWeekdaySymbols[day - 1])"))
                            }
                            if let period = index.bestPeriod {
                                FactChip(text: "🌅 " + String(localized: "Best time · \(period.name)"))
                            }
                        }
                    }

                    if !routines.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            MonoCaps(String(localized: "Most consistent · \(range.short)"))
                            let ranked = routines.map { ($0, $0.consistency(days: range.days)) }
                                .sorted { $0.1 > $1.1 }
                                .prefix(5)
                            ForEach(Array(ranked.enumerated()), id: \.offset) { place, item in
                                ConsistencyRow(routine: item.0, value: item.1, place: place)
                            }
                        }
                        .surface(cornerRadius: 30, padding: 18)
                    }

                    heatmap(index)

                    BadgeShelf(badges: badges) { badge in
                        if badge.earned {
                            router.badgeCollection = (badges.filter(\.earned).count, badges.count)
                            router.unlockedBadge = badge
                        } else {
                            Haptics.pop(0.4)
                            router.show(Toast(message: String(localized: "🔒 \(badge.title): \(badge.howTo) (\(badge.progressText))")))
                        }
                    }
                }
                .readableColumn()
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
                .animation(.spring(response: 0.5, dampingFraction: 0.85), value: range)
            }
            .scrollIndicators(.hidden)
            .background { CanvasBackground() }
            .toolbarVisibility(.hidden, for: .navigationBar)
            .onAppear {
                BadgeBook.markSeen()
                router.newBadges = 0
            }
            .refreshable {
                // Pull down and the owl reads you a fun stat.
                await MainActor.run { Haptics.owl() }
                try? await Task.sleep(for: .milliseconds(450))
                await MainActor.run { router.show(Toast(message: funLine(index))) }
            }
        }
    }

    // MARK: Numbers

    private var goalAverage: Double {
        let live = goals.filter { !$0.isArchived }
        return live.isEmpty ? 0 : live.map(\.progress).reduce(0, +) / Double(live.count)
    }

    /// The share of scheduled ritual days that got done.
    private func consistency(days: Int, endingDaysAgo offset: Int = 0) -> Double {
        let today = Date.now.startOfDay
        var scheduled = 0, done = 0
        for routine in routines {
            let start = routine.createdAt.startOfDay
            for i in offset..<(offset + days) {
                let day = today.adding(days: -i)
                guard day >= start, routine.isScheduled(on: day) else { continue }
                let kept = routine.isDone(on: day)
                // Today isn't missed until it's over.
                if i == 0 && !kept { continue }
                scheduled += 1
                if kept { done += 1 }
            }
        }
        return scheduled == 0 ? 0 : Double(done) / Double(scheduled)
    }

    private func funLine(_ index: ActivityIndex) -> String {
        let total = index.tasksDone + index.checkIns
        let options = [
            String(localized: "🦉 You've finished \(index.tasksDone) tasks and kept \(index.checkIns) rituals here. Hoo!"),
            total > 0 ? String(localized: "🦉 That's \(total) little wins. The owl counted every one.")
                      : String(localized: "🦉 Every big streak starts with one tick."),
            String(localized: "🦉 Your busiest day had \(index.peak) things done."),
        ]
        return options.randomElement() ?? options[0]
    }

    /// A small secret: poke the owl five times.
    private func pokeOwl() {
        owlTaps += 1
        Haptics.owl()
        if owlTaps == 5 {
            owlTaps = 0
            secret += 1
            Haptics.celebrate()
            router.show(Toast(message: String(localized: "Hoo! The owl's own stats: 100% naps kept. 🦉")))
        }
    }

    // MARK: Heatmap

    /// Columns of seven days (one per week), oldest first, ending this week.
    private var grid: [[Date?]] {
        let today = Date.now.startOfDay
        let weekStart = Calendar.sova.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        return (0..<Self.weeks).map { column in
            let start = weekStart.adding(days: (column - (Self.weeks - 1)) * 7)
            return (0..<7).map { row in
                let day = start.adding(days: row)
                return day > today ? nil : day
            }
        }
    }

    private func heatmap(_ index: ActivityIndex) -> some View {
        let columns = grid
        let peak = max(index.peak, 1)
        let caption: String = {
            guard let picked else { return String(localized: "Tap a square to see that day") }
            let n = index.count(picked)
            return picked.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()) + " · "
                + (n == 1 ? String(localized: "1 thing done") : String(localized: "\(n) things done"))
        }()
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                MonoCaps(String(localized: "Every day, \(Self.weeks) weeks"), color: Self.mintInk)
                Spacer()
                HStack(spacing: 3) {
                    Text(String(localized: "Less")).font(.allo(.caption2, .bold))
                    ForEach([0.0, 0.3, 0.6, 1.0], id: \.self) { level in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(level == 0 ? Color.well : Self.greenScale(level))
                            .frame(width: 10, height: 10)
                    }
                    Text(String(localized: "More")).font(.allo(.caption2, .bold))
                }
                .foregroundStyle(Self.mintInk.opacity(0.7))
            }

            Text(caption)
                .font(.allo(size: 14, weight: .heavy, relativeTo: .subheadline))
                .foregroundStyle(picked == nil ? Self.mintInk.opacity(0.6) : Self.mintInk)
                .contentTransition(.opacity)
                .animation(.smooth(duration: 0.2), value: picked)

            ScrollView(.horizontal) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 4) {
                        ForEach(Array(columns.enumerated()), id: \.offset) { _, week in
                            VStack(spacing: 4) {
                                ForEach(0..<7, id: \.self) { row in
                                    cell(week[row], index: index, peak: peak)
                                }
                            }
                        }
                    }
                    HStack(spacing: 4) {
                        ForEach(Array(columns.enumerated()), id: \.offset) { position, week in
                            let first = week.compactMap { $0 }.first
                            let showsMonth = first.map { day in
                                position == 0 || Calendar.current.component(.month, from: day)
                                    != Calendar.current.component(.month, from: day.adding(days: -7))
                            } ?? false
                            Color.clear
                                .frame(width: 15, height: 12)
                                .overlay(alignment: .leading) {
                                    if showsMonth, let first {
                                        Text(first, format: .dateTime.month(.abbreviated))
                                            .font(.allo(.caption2))
                                            .foregroundStyle(Color.inkTertiary)
                                            .fixedSize()
                                    }
                                }
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.trailing)
            .sovaFeedback(.selection, trigger: picked)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Self.mintWash, in: .rect(cornerRadius: 30, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "Activity over the last \(Self.weeks) weeks"))
        .accessibilityValue(caption)
    }

    static func greenScale(_ level: Double) -> Color {
        switch level {
        case ..<0.3: Color(hex: 0xB8F7DC)
        case ..<0.55: Color(hex: 0x7EF0C2)
        case ..<0.8: Color(hex: 0x4DF2B0)
        default: Color(hex: 0x12C985)
        }
    }

    @ViewBuilder
    private func cell(_ day: Date?, index: ActivityIndex, peak: Int) -> some View {
        if let day {
            let count = index.count(day)
            let level = count == 0 ? 0 : Double(count) / Double(peak)
            let on = picked == day
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(count == 0 ? Color.well : Self.greenScale(level))
                .frame(width: 15, height: 15)
                .overlay {
                    if day.isSameDay(as: .now) || on {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(on ? Color.ink : InsightsView.mintInk, lineWidth: on ? 2 : 1.5)
                    }
                }
                .scaleEffect(on ? 1.25 : 1)
                .zIndex(on ? 1 : 0)
                .onTapGesture {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { picked = on ? nil : day }
                }
        } else {
            Color.clear.frame(width: 15, height: 15)
        }
    }
}

// MARK: - The index

/// Everything finished, by day, built in one pass over your history.
struct ActivityIndex {
    private(set) var byDay: [Date: Int] = [:]
    private(set) var tasksByDay: [Date: Int] = [:]
    private(set) var tasksDone = 0
    private(set) var checkIns = 0
    private(set) var nightOwl = false
    private(set) var earlyBird = false
    private var weekdayTotals = [Int](repeating: 0, count: 8)
    private var periodTotals: [DayPeriod: Int] = [:]

    init(tasks: [TaskItem], routines: [Routine], days: Int) {
        let since = Date.now.startOfDay.adding(days: -days)
        let cal = Calendar.current
        for task in tasks where task.isDone {
            tasksDone += 1
            guard let done = task.completedAt else { continue }
            let hour = cal.component(.hour, from: done)
            if hour >= 23 || hour < 4 { nightOwl = true }
            if (4..<7).contains(hour) { earlyBird = true }
            guard done >= since else { continue }
            let day = done.startOfDay
            byDay[day, default: 0] += 1
            tasksByDay[day, default: 0] += 1
            weekdayTotals[day.weekday] += 1
            periodTotals[hour < 12 ? .morning : hour < 17 ? .afternoon : .evening, default: 0] += 1
        }
        for routine in routines {
            for completion in routine.completions {
                checkIns += 1
                guard completion >= since else { continue }
                let day = completion.startOfDay
                byDay[day, default: 0] += 1
                weekdayTotals[day.weekday] += 1
            }
        }
    }

    func count(_ day: Date) -> Int { byDay[day.startOfDay] ?? 0 }
    var peak: Int { byDay.values.max() ?? 0 }

    func tasks(inLast days: Int) -> Int {
        let since = Date.now.startOfDay.adding(days: -(days - 1))
        return tasksByDay.filter { $0.key >= since }.values.reduce(0, +)
    }

    func perDay(inLast days: Int) -> Double {
        let since = Date.now.startOfDay.adding(days: -(days - 1))
        return Double(byDay.filter { $0.key >= since }.values.reduce(0, +)) / Double(days)
    }

    var lastSeven: [(Date, Int)] {
        let today = Date.now.startOfDay
        return (0..<7).map { offset in
            let day = today.adding(days: offset - 6)
            return (day, count(day))
        }
    }

    /// The weekday (1 = Sunday) with the most done, once there's enough to say.
    var powerWeekday: Int? {
        guard weekdayTotals.reduce(0, +) >= 5, let top = weekdayTotals.max(), top > 0 else { return nil }
        return weekdayTotals.firstIndex(of: top)
    }

    /// The part of the day you finish most tasks in.
    var bestPeriod: DayPeriod? {
        guard periodTotals.values.reduce(0, +) >= 3 else { return nil }
        return periodTotals.max { $0.value < $1.value }?.key
    }
}

// MARK: - Range

enum InsightRange: Hashable, CaseIterable {
    case week, month, quarter

    var days: Int {
        switch self {
        case .week: 7
        case .month: 30
        case .quarter: 90
        }
    }

    var short: String {
        switch self {
        case .week: String(localized: "7 days")
        case .month: String(localized: "30 days")
        case .quarter: String(localized: "90 days")
        }
    }

    var subtitle: String {
        switch self {
        case .week: String(localized: "Last 7 days")
        case .month: String(localized: "Last 30 days")
        case .quarter: String(localized: "Last 90 days")
        }
    }
}

/// Week, month or quarter, as three sticker buttons that slide.
private struct RangePicker: View {
    @Binding var selection: InsightRange
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 4) {
            ForEach(InsightRange.allCases, id: \.self) { range in
                let on = selection == range
                Button {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) { selection = range }
                } label: {
                    Text(range.short)
                        .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                        .foregroundStyle(on ? StickerTone.indigo.deep : Color.inkSecondary)
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .background {
                            if on {
                                Capsule().fill(StickerTone.indigo.fill)
                                    .matchedGeometryEffect(id: "pill", in: pill)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.pressable)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.surface, in: .capsule)
        .overlay(Capsule().strokeBorder(Color.hairline, lineWidth: 1.5))
        .sovaFeedback(.selection, trigger: selection)
    }
}

// MARK: - Pieces

/// A ritual's consistency as a bar in its own color, with a medal for the
/// top three.
private struct ConsistencyRow: View {
    let routine: Routine
    let value: Double
    let place: Int

    var body: some View {
        let tone = StickerTone(routine.accent)
        HStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: routine.symbol)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(tone == .indigo ? Color.white : tone.deep)
                    .frame(width: 34, height: 34)
                    .background(tone.fill, in: .rect(cornerRadius: 11, style: .continuous))
                if place < 3 && value > 0 {
                    Text(["🥇", "🥈", "🥉"][place])
                        .font(.system(size: 14))
                        .offset(x: 6, y: 6)
                }
            }
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(routine.title).lineLimit(1)
                    Spacer()
                    Text(value, format: .percent.precision(.fractionLength(0)))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: value))
                }
                .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                .foregroundStyle(Color.ink)
                ProgressLine(progress: value, color: tone.fill, height: 10, track: tone.fill.opacity(0.3))
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: value)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// One number on a soft card in its color.
private struct StatSticker: View {
    let label: String
    let value: String
    let tone: StickerTone
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let harmony = Harmony.tone(tone, dark: scheme == .dark)
        VStack(alignment: .leading, spacing: 2) {
            MonoCaps(label, color: harmony.mute, size: 10)
            Text(value)
                .font(.hero(30, weight: .heavy))
                .tracking(-1.2)
                .foregroundStyle(harmony.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(harmony.bg, in: .rect(cornerRadius: Radius.tile, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// A fun fact as a white chip.
private struct FactChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 16)
            .frame(height: 44)
            .background(Color.surface, in: .capsule)
            .overlay(Capsule().strokeBorder(Color.hairline, lineWidth: 1.5))
    }
}

