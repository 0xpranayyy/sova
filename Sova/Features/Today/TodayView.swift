import SwiftUI
import SwiftData
import TipKit
import StoreKit

struct TodayView: View {
    @Environment(AppRouter.self) private var router
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]
    @Query(sort: \Routine.order) private var routines: [Routine]
    @Query(filter: #Predicate<Goal> { !$0.isArchived }) private var goals: [Goal]
    @AppStorage("userName") private var userName = ""
    @Environment(WaveDirector.self) private var waves
    @Environment(\.requestReview) private var requestReview
    @State private var showSettings = false
    /// Whether the finished tasks at the end of the day are unfolded.
    @State private var showsDone = false
    /// Bumps a moment after a tick, so what's done tidies itself away.
    @State private var settles = 0

    private let captureTip = QuickCaptureTip()
    private let swipeTip = SwipeTip()

    private var greeting: String { Self.greeting(for: userName) }

    static func greeting(for name: String) -> String {
        // Short beside a name, so the headline keeps its size.
        let named = !name.isEmpty
        let base: String = switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: named ? String(localized: "Morning") : String(localized: "Good morning")
        case 12..<17: named ? String(localized: "Afternoon") : String(localized: "Good afternoon")
        case 17..<22: named ? String(localized: "Evening") : String(localized: "Good evening")
        default: String(localized: "Still up")
        }
        return name.isEmpty ? base : base + ", " + name
    }

    /// The whole day is done: once a day, a ring wave from the owl carries
    /// Today into the day's summary. The rating prompt waits until it closes.
    private func dayComplete(from owl: CGRect, summary: DaySummary) {
        let defaults = UserDefaults.standard
        let today = Date.now.startOfDay
        let shown = (defaults.object(forKey: SovaSettings.Key.dayCompleteShown) as? Date).map { $0 >= today } ?? false
        guard !shown, !waves.isActive else { return askForReviewIfDue() }
        defaults.set(today, forKey: SovaSettings.Key.dayCompleteShown)
        Task { @MainActor in
            // Let the ring close and the owl hop first.
            try? await Task.sleep(for: .milliseconds(700))
            let started = waves.play(.dayDone(summary), from: owl, afterDismiss: {
                askForReviewIfDue(after: .milliseconds(600))
            })
            if !started { askForReviewIfDue() }
        }
    }

    /// The latest badge you haven't looked at yet, for the banner.
    private var newestBadge: Badge? {
        let unseen = BadgeBook.unseen
        guard !unseen.isEmpty else { return nil }
        let index = ActivityIndex(tasks: tasks, routines: routines, days: 7)
        let all = Badge.all(index: index, routines: routines, goals: goals, weekKept: Badge.weekKept(routines))
        return all.last { unseen.contains($0.id) && $0.earned }
    }

    /// One new badge opens straight away; several are waiting on Insights.
    private func openNew(_ badge: Badge) {
        guard BadgeBook.unseen.count == 1 else { return router.tab = .insights }
        router.unlockedBadge = badge
        BadgeBook.markSeen()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { router.newBadges = 0 }
    }

    private func askForReviewIfDue(after delay: Duration = .seconds(2.5)) {
        guard ReviewPrompt.shouldAskAfterCelebration() else { return }
        Task {
            try? await Task.sleep(for: delay)
            requestReview()
        }
    }

    private func next(in entries: [TimelineEntry]) -> TimelineEntry? {
        // A high-priority task that slipped past its time goes first.
        if let urgent = entries.first(where: { entry in
            if !entry.isDone, entry.section == .overdue, case .task(let task) = entry.source, task.priority == .high { return true }
            return false
        }) {
            return urgent
        }
        let open = entries.filter { !$0.isDone && $0.section != .overdue }
        if let timed = open.filter({ ($0.dueTime ?? .distantPast) >= .now })
            .min(by: { ($0.dueTime ?? .distantFuture) < ($1.dueTime ?? .distantFuture) }) {
            return timed
        }
        return open.first(where: { $0.section.rawValue >= DaySection.current.rawValue }) ?? open.first
    }

    var body: some View {
        let entries = TimelineEntry.build(tasks: tasks, routines: routines)
        let done = entries.filter(\.isDone)
        let upNext = next(in: entries)
        let _ = settles
        let scheduled = routines.filter { $0.isScheduled(on: .now) }
        // Kept rituals move behind the ones still waiting.
        let todaysRituals = scheduled.filter { !$0.isSettled } + scheduled.filter(\.isSettled)
        let ritualsDone = todaysRituals.filter { $0.isDone(on: .now) }.count
        let taskEntries = entries.filter { !$0.isRoutine }
        let doneTasks = taskEntries.filter(\.isDone)
        let streak = routines.map(\.streak).max() ?? 0
        let timeline = Self.timelineItems(taskEntries, showsDone: showsDone)
        let openTaskCount = taskEntries.filter { !$0.isDone }.count
        let upcoming = tasks.filter { !$0.isDone && !$0.isNextRound && ($0.dueDate.map { $0 >= Date.now.endOfDay } ?? false) }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }

        NavigationStack {
            List {
                DayHeaderCard(greeting: greeting, done: done.count, total: entries.count, streak: streak,
                              things: DayThing.pick(from: entries), actions: [
                                  PosterAction(symbol: "magnifyingglass", label: String(localized: "Search")) { router.sheet = .search },
                                  PosterAction(symbol: "plus", label: String(localized: "New task")) { router.sheet = .quickTask },
                                  PosterAction(symbol: "gearshape.fill", label: String(localized: "Settings")) { showSettings = true },
                              ]) { owl in
                    dayComplete(from: owl, summary: DaySummary(tasks: doneTasks.count, rituals: ritualsDone,
                                                               streak: streak))
                }
                .fullBleedRow()

                OwlSays(line: DayBriefing.line(tasks: tasks, routines: routines, goals: goals))
                    .cardRow(top: 4, bottom: 10)

                if router.newBadges > 0, let badge = newestBadge {
                    NewBadgeBanner(badge: badge) { openNew(badge) }
                        .cardRow(top: 4, bottom: 6)
                        .transition(.scale(scale: 0.95).combined(with: .opacity))
                }

                TipView(captureTip).cardRow(bottom: 8)
                if !entries.isEmpty { TipView(swipeTip).cardRow(bottom: 8) }

                if entries.isEmpty {
                    EmptyState(title: String(localized: "Nothing planned"),
                               message: String(localized: "Add a task, or set up a ritual you want to keep."),
                               actionTitle: String(localized: "New task")) { router.sheet = .quickTask }
                        .cardRow(top: 4)
                }

                if let upNext {
                    UpNextCard(entry: upNext) { open(upNext) }
                        .cardRow(top: 6, bottom: 26)
                }

                if !todaysRituals.isEmpty {
                    ritualPanel(todaysRituals, done: ritualsDone)
                        .fullBleedRow()
                }

                if !timeline.isEmpty {
                    SectionCaps(title: String(localized: "Your day"),
                                count: openTaskCount == 0 ? String(localized: "All done") : String(localized: "\(openTaskCount) to do"))
                        .cardRow(top: 0, bottom: 2)

                    ForEach(timeline) { item in
                        switch item {
                        case .header(let section, let done, let total):
                            TimelineSectionHeader(section: section, done: done, total: total)
                                .cardRow(top: 14, bottom: 6)
                        case .done(let count):
                            DoneToday(count: count, isOpen: showsDone) {
                                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { showsDone.toggle() }
                                Haptics.soft(0.4)
                            }
                            .cardRow(top: 16, bottom: 4)
                        case .finished(let entry):
                            doneRow(entry)
                        case .now:
                            NowMarker().cardRow(top: 8, bottom: 8)
                        case .row(let entry):
                            timelineRow(entry, isNext: entry.id == upNext?.id)
                        }
                    }
                }

                if let first = upcoming.first {
                    ComingUpCard(count: upcoming.count, next: first) { router.tab = .tasks }
                        .cardRow(top: 22, bottom: 4)
                }

                Color.clear.frame(height: 80).cardRow()
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollIndicators(.hidden)
            .environment(\.defaultMinListRowHeight, 0)
            .readableMargins()
            .posterPage(DayPart.current.harmony.bg)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .settling(after: done.count, $settles)
            .sheet(isPresented: $showSettings) { SettingsView() }
            .refreshable {
                // Pull down and the owl says something nice about your day.
                await MainActor.run { Haptics.owl() }
                try? await Task.sleep(for: .milliseconds(450))
                await MainActor.run { router.show(Toast(message: "🦉 " + DayBriefing.line(tasks: tasks, routines: routines, goals: goals))) }
            }
            .task {
                for await status in captureTip.statusUpdates {
                    if case .invalidated = status { SwipeTip.isReady = true }
                }
            }
        }
    }

    /// Today's rituals on a deep panel of their own, side by side.
    private func ritualPanel(_ rituals: [Routine], done: Int) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionCaps(title: String(localized: "Rituals"),
                        count: done == rituals.count ? String(localized: "All kept") : String(localized: "\(rituals.count - done) left"),
                        color: .white)
                .readablePadding(16)
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(rituals) { ritual in
                        RitualCard(routine: ritual) { router.sheet = .routine(ritual) }
                    }
                }
                .readablePadding(16)
            }
            .scrollIndicators(.hidden)
        }
        .panel(Color.panel)
    }

    @ViewBuilder
    private func timelineRow(_ entry: TimelineEntry, isNext: Bool) -> some View {
        let base = TimelineRow(time: entry.dueTime, done: entry.isDone, isNext: isNext) {
            DayRow(entry: entry, showsTime: false) { open(entry) }
        }
        .cardRow(top: 3, bottom: 3)
        .transition(.opacity.combined(with: .move(edge: .top)))
        if case .task(let task) = entry.source {
            base.taskSwipeActions(task)
        } else {
            base
        }
    }

    @ViewBuilder
    private func doneRow(_ entry: TimelineEntry) -> some View {
        if case .task(let task) = entry.source {
            DayRow(entry: entry) { open(entry) }
                .cardRow(top: 3, bottom: 3)
                .taskSwipeActions(task)
                .transition(.opacity)
        }
    }

    /// The day's tasks as a timeline: a header per part of the day and a Now
    /// marker where you are. What's done leaves for one line at the end.
    static func timelineItems(_ all: [TimelineEntry], showsDone: Bool) -> [TimelineItem] {
        let now = Date.now
        let current = DaySection.current
        let finished = all.filter(\.isSettled).sorted { ($0.finishedAt ?? .distantPast) > ($1.finishedAt ?? .distantPast) }
        let entries = all.filter { !$0.isSettled }
        let present = DaySection.allCases.filter { section in entries.contains { $0.section == section } }
        let timed: Set<DaySection> = [.morning, .afternoon, .evening]
        let hasTimed = present.contains { timed.contains($0) }
        var items: [TimelineItem] = []
        var placedNow = !hasTimed
        for section in present {
            let rows = entries.filter { $0.section == section }
            if !placedNow && (section == .anytime || (timed.contains(section) && section.rawValue > current.rawValue)) {
                items.append(.now)
                placedNow = true
            }
            // Counts what's already tidied away too.
            let whole = all.filter { $0.section == section }
            items.append(.header(section, whole.filter(\.isDone).count, whole.count))
            for row in rows {
                if !placedNow && section == current, let time = row.dueTime, time > now {
                    items.append(.now)
                    placedNow = true
                }
                items.append(.row(row))
            }
            if !placedNow && section == current {
                items.append(.now)
                placedNow = true
            }
        }
        if !placedNow { items.append(.now) }
        if !finished.isEmpty {
            items.append(.done(finished.count))
            if showsDone { items += finished.map { .finished($0) } }
        }
        return items
    }

    private func open(_ entry: TimelineEntry) {
        switch entry.source {
        case .task(let t): router.sheet = .task(t)
        case .routine(let r): router.sheet = .routine(r)
        }
    }
}

extension View {
    /// A List row with no chrome and standard side margins.
    func cardRow(top: CGFloat = 0, bottom: CGFloat = 0) -> some View {
        readableRow(top: top, bottom: bottom)
    }
}

/// What's planned after today, as one card that opens the Tasks tab.
struct ComingUpCard: View {
    let count: Int
    let next: TaskItem
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 14) {
                Image(systemName: "calendar")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(StickerTone.lilac.deep)
                    .frame(width: 46, height: 46)
                    .background(StickerTone.lilac.fill, in: .rect(cornerRadius: 15, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(count == 1 ? String(localized: "1 task coming up") : String(localized: "\(count) tasks coming up"))
                        .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                        .tracking(-0.3)
                        .foregroundStyle(Color.ink)
                    Text(String(localized: "Next: \(next.title), \((next.dueDate ?? .now).relativeDayText(includingTime: next.hasTime))"))
                        .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
                        .foregroundStyle(Color.inkSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Color.inkTertiary)
            }
            .padding(14)
            .cardBackground()
        }
        .buttonStyle(.pressable)
        .accessibilityHint(String(localized: "Opens Tasks"))
    }
}

/// The one thing to do next: a yellow card with a clock, its paper or its
/// symbol standing behind it, and two buttons.
struct UpNextCard: View {
    let entry: TimelineEntry
    var onOpen: () -> Void

    @Environment(AppRouter.self) private var router

    var body: some View {
        let late: Bool = entry.section == .overdue
        let tone: StickerTone = late ? .orange : .yellow
        VStack(alignment: .leading, spacing: 0) {
            Text(late ? String(localized: "Overdue, so first things first") : String(localized: "Up next"))
                .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
            Text(title)
                .font(.hero(28, weight: .heavy))
                .tracking(-1.1)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
            Text(subline)
                .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                .opacity(0.8)
                .lineLimit(1)
                .padding(.top, 4)
            HStack(spacing: 8) {
                Button(action: complete) {
                    Text(String(localized: "Done"))
                        .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Color.navy, in: .capsule)
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(String(localized: "Mark \(title) as done"))
                if case .task(let t) = entry.source {
                    Button {
                        TaskActions.moveToTomorrow(t, router: router)
                    } label: {
                        Text(String(localized: "Tomorrow"))
                            .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                            .lineLimit(1)
                            .padding(.horizontal, 20)
                            .frame(minHeight: 50)
                            .background(Color.white, in: .capsule)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(String(localized: "Move to tomorrow"))
                }
            }
            .padding(.top, 18)
        }
        .foregroundStyle(Color.navy)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tone.fill, in: .rect(cornerRadius: Radius.hero, style: .continuous))
        .contentShape(.rect)
        .onTapGesture(perform: onOpen)
        .background(alignment: .topTrailing) {
            behind
                .offset(x: -26, y: -46)
                .accessibilityHidden(true)
        }
        .padding(.top, 46)
    }

    /// What stands behind the card: the time it's due, or the thing itself.
    @ViewBuilder
    private var behind: some View {
        if let due = entry.dueTime {
            ClockFace(date: due).frame(width: 92, height: 92)
        } else if case .routine(let r) = entry.source {
            Thing(symbol: r.symbol, tone: StickerTone(r.accent), width: 78).rotationEffect(.degrees(6))
        } else {
            Thing(width: 78).rotationEffect(.degrees(6))
        }
    }

    /// "6:00 PM · in 2 h" or what it's for.
    private var subline: String {
        var parts: [String] = []
        if let meta { parts.append(meta) }
        let timing = label.replacingOccurrences(of: String(localized: "Up next · "), with: "")
        if timing != label { parts.append(timing) }
        return parts.isEmpty ? String(localized: "Any time today") : parts.joined(separator: " · ")
    }

    private var title: String {
        switch entry.source {
        case .task(let t): t.title
        case .routine(let r): r.title
        }
    }

    private var meta: String? {
        var parts: [String] = []
        if let due = entry.dueTime { parts.append(due.formatted(date: .omitted, time: .shortened)) }
        switch entry.source {
        case .task(let t):
            if let goal = t.goal { parts.append(goal.title) } else if !t.notes.isEmpty { parts.append(t.notes) }
        case .routine(let r):
            parts.append(r.streak > 1 ? String(localized: "Ritual · \(r.streak)-day streak") : String(localized: "Ritual"))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var label: String {
        guard let due = entry.dueTime, due > .now else {
            return entry.section == .overdue ? String(localized: "Overdue · first things first") : String(localized: "Up next")
        }
        let minutes = Int(due.timeIntervalSinceNow / 60)
        if minutes < 60 { return String(localized: "Up next · in \(max(minutes, 1)) min") }
        return minutes < 12 * 60 ? String(localized: "Up next · in \(minutes / 60) h") : String(localized: "Up next")
    }

    private func complete() {
        Haptics.success()
        Sounds.play(.check)
        switch entry.source {
        case .task(let t): TaskActions.toggle(t, router: router)
        case .routine(let r):
            RitualActions.advance(r, router: router)
        }
    }
}

/// A flat clock showing one time.
struct ClockFace: View {
    let date: Date

    var body: some View {
        Canvas { context, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2), r = size.width / 2
            context.disc(c, r, .navy)
            context.disc(c, r * 0.84, .white)
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            let minute = Double(parts.minute ?? 0) / 60, hour = (Double((parts.hour ?? 0) % 12) + minute) / 12
            for (turn, reach, weight, color) in [(hour, 0.42, 0.13, Color.navy), (minute, 0.62, 0.09, StickerTone.orange.fill)] {
                let angle = turn * 2 * .pi - .pi / 2
                var hand = Path()
                hand.move(to: c)
                hand.addLine(to: CGPoint(x: c.x + r * reach * CGFloat(cos(angle)), y: c.y + r * reach * CGFloat(sin(angle))))
                context.stroke(hand, with: .color(color), style: StrokeStyle(lineWidth: r * weight, lineCap: .round))
            }
            context.disc(c, r * 0.1, .navy)
        }
    }
}

/// A ritual in two halves: its symbol on its own color above, its name on
/// white below. The symbol waits half hidden and pops up once it's done.
struct RitualCard: View {
    let routine: Routine
    /// A fixed width for the Today strip; nil fills the column it's in.
    var width: CGFloat? = 144
    var onOpen: () -> Void

    @State private var wiggle = 0
    @State private var cheers = 0
    /// Missing in the welcome after onboarding, which plays above the tabs.
    @Environment(AppRouter.self) private var router: AppRouter?

    static let height: CGFloat = 176

    /// The line under the name: the count, a nudge, or the streak.
    private func status(done: Bool) -> String {
        if done { return routine.streak > 1 ? String(localized: "\(routine.streak)-day streak") : String(localized: "Done") }
        if routine.isCounted { return String(localized: "\(routine.tally(on: .now)) of \(routine.target)") }
        if routine.isSlipping { return String(localized: "Slipping") }
        return routine.streak > 1 ? String(localized: "\(routine.streak)-day streak") : String(localized: "To do")
    }

    var body: some View {
        let tone: StickerTone = StickerTone(routine.accent)
        let done: Bool = routine.isDone(on: .now)
        let actionName: String = done ? String(localized: "Mark as not done") : String(localized: "Mark as done")
        ZStack(alignment: .bottom) {
            tone.fill
            Image(systemName: routine.symbol)
                .font(.system(size: 50, weight: .bold))
                .foregroundStyle(tone.deep)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.leading, 16)
                .padding(.top, done ? 24 : 54)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(routine.title)
                    .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                    .tracking(-0.4)
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(status(done: done))
                    .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote).monospacedDigit())
                    .foregroundStyle(!done && routine.isSlipping ? Color.alertInk : Color.inkSecondary)
                    .lineLimit(1)
                    .contentTransition(.numericText())
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(Color.surfaceRaised, in: .rect(cornerRadius: 22, style: .continuous))
            check(tone: tone, done: done)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(6)
        }
        .frame(width: width, height: Self.height)
        .frame(maxWidth: width == nil ? .infinity : nil)
        .clipShape(.rect(cornerRadius: Radius.card, style: .continuous))
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .wiggle(on: wiggle)
        .overlay { SparkleBurst(trigger: cheers, radius: CGSize(width: 90, height: 100), count: 10) }
        .contentShape(.rect)
        .onTapGesture(perform: onOpen)
        .animation(.spring(response: 0.4, dampingFraction: 0.62), value: done)
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: Text(actionName)) {
            advance()
        }
        .contextMenu {
            Button(actionName, systemImage: done ? "arrow.uturn.backward" : "checkmark.circle", action: advance)
            Button(String(localized: "Edit Ritual"), systemImage: "pencil", action: onOpen)
        }
    }

    @ViewBuilder
    private func check(tone: StickerTone, done: Bool) -> some View {
        if routine.isCounted {
            CountCheck(routine: routine, ink: tone.deep, fill: tone.fill, size: 32, action: advance)
        } else {
            CheckButton(isOn: done, color: tone.deep, round: true, size: 32, checkColor: tone.fill,
                        label: routine.title, action: advance)
        }
    }

    private func advance() {
        let result = RitualActions.advance(routine, router: router)
        if result != .open { wiggle += 1 }
        if result == .milestone { cheers += 1 }
    }
}

/// A task as a white card.
struct DayRow: View {
    let entry: TimelineEntry
    var showsTime = true
    var onOpen: () -> Void

    @Environment(AppRouter.self) private var router

    var body: some View {
        if case .task(let t) = entry.source {
            HStack(spacing: 10) {
                CheckButton(isOn: entry.isDone, color: Color.ink, round: true, size: 30, label: t.title, action: toggle)
                    .padding(.leading, -6)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        if !t.priority.marks.isEmpty && !t.isDone {
                            Text(t.priority.marks).foregroundStyle(Color.ember)
                        }
                        Text(t.title)
                            .strikethrough(t.isDone)
                            .foregroundStyle(t.isDone ? Color.inkTertiary : Color.ink)
                    }
                    .font(.allo(size: 18, weight: .heavy, relativeTo: .headline))
                    .tracking(-0.4)
                    .lineLimit(2)
                    Text(meta(t))
                        .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
                        .foregroundStyle(entry.section == .overdue && !t.isDone ? Color.ember : Color.inkSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                if !t.checklist.isEmpty && !t.isDone {
                    HStack(spacing: 3) {
                        Image(systemName: "checklist")
                        Text("\(t.checklistDone)/\(t.checklist.count)").monospacedDigit()
                    }
                    .font(.allo(size: 12, weight: .heavy, relativeTo: .caption2))
                    .foregroundStyle(t.checklistDone == t.checklist.count ? Color.positive : Color.inkTertiary)
                    .accessibilityLabel(String(localized: "\(t.checklistDone) of \(t.checklist.count) steps"))
                }
                if t.repeatRule != .none && !t.isDone {
                    Image(systemName: "repeat")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Color.inkTertiary)
                        .accessibilityLabel(t.repeatRule.label)
                }
                if showsTime, let time = time(t) {
                    Text(time)
                        .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline).monospacedDigit())
                        .foregroundStyle(t.isOverdue ? Color.ember : Color.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.surfaceMuted, in: .rect(cornerRadius: 12, style: .continuous))
                }
            }
            .padding(.leading, 14)
            .padding(.trailing, 14)
            .padding(.vertical, 11)
            .cardBackground()
            .contentShape(.rect)
            .onTapGesture(perform: onOpen)
            .accessibilityElement(children: .combine)
            .accessibilityAction(named: entry.isDone ? "Mark as not done" : "Mark as done", toggle)
        }
    }

    private func meta(_ t: TaskItem) -> String {
        if entry.section == .overdue, let due = t.dueDate {
            return String(localized: "Was due \(due.formatted(.dateTime.month(.abbreviated).day()))")
        }
        if let goal = t.goal { return goal.title }
        if !t.notes.isEmpty { return t.notes }
        return t.repeatRule == .none ? String(localized: "Task") : t.repeatRule.label
    }

    private func time(_ t: TaskItem) -> String? {
        if t.isDone, let done = t.completedAt { return done.formatted(date: .omitted, time: .shortened) }
        if t.hasTime, let due = t.dueDate { return due.formatted(date: .omitted, time: .shortened) }
        return nil
    }

    private func toggle() {
        if case .task(let t) = entry.source { TaskActions.toggle(t, router: router) }
    }
}

#Preview {
    TodayView()
        .environment(AppRouter())
        .environment(WaveDirector())
        .modelContainer(for: [TaskItem.self, Goal.self, Milestone.self, Routine.self], inMemory: true)
}

/// One line of Today's timeline.
enum TimelineItem: Identifiable {
    case header(DaySection, Int, Int)
    case row(TimelineEntry)
    case done(Int)
    case finished(TimelineEntry)
    case now

    var id: String {
        switch self {
        case .header(let section, _, _): "h\(section.rawValue)"
        case .row(let entry), .finished(let entry): entry.id
        case .done: "done"
        case .now: "now"
        }
    }
}
