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
    /// Finished parts of the day you've unfolded again.
    @State private var expanded: Set<DaySection> = []

    private let captureTip = QuickCaptureTip()
    private let swipeTip = SwipeTip()

    private var greeting: String { Self.greeting(for: userName) }

    static func greeting(for name: String) -> String {
        let base: String = switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: String(localized: "Good morning")
        case 12..<17: String(localized: "Good afternoon")
        case 17..<22: String(localized: "Good evening")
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
        let todaysRituals = routines.filter { $0.isScheduled(on: .now) }
        let ritualsDone = todaysRituals.filter { $0.isDone(on: .now) }.count
        let taskEntries = entries.filter { !$0.isRoutine }
        let doneTasks = taskEntries.filter(\.isDone)
        let streak = routines.map(\.streak).max() ?? 0
        let timeline = Self.timelineItems(taskEntries, expanded: expanded)
        let openTaskCount = taskEntries.filter { !$0.isDone }.count
        let upcoming = tasks.filter { !$0.isDone && ($0.dueDate.map { $0 >= Date.now.endOfDay } ?? false) }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }

        NavigationStack {
            List {
                ScreenTitle(title: String(localized: "Today"),
                            subtitle: Date.now.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())) {
                    HStack(spacing: 8) {
                        CircleAction(symbol: "magnifyingglass", label: String(localized: "Search")) { router.sheet = .search }
                        CircleAction(symbol: "plus", label: String(localized: "New task")) { router.sheet = .quickTask }
                        CircleAction(symbol: "gearshape", label: String(localized: "Settings")) { showSettings = true }
                    }
                }
                .cardRow(top: 4, bottom: 14)

                DayHeaderCard(greeting: greeting, done: done.count, total: entries.count, streak: streak) { owl in
                    dayComplete(from: owl, summary: DaySummary(tasks: doneTasks.count, rituals: ritualsDone,
                                                               streak: streak))
                }
                .cardRow(bottom: 6)

                // The owl's line about your day, from what's actually going on.
                if router.newBadges > 0, let badge = newestBadge {
                    NewStickerBanner(badge: badge) { router.tab = .insights }
                        .cardRow(top: 4, bottom: 6)
                        .transition(.scale(scale: 0.95).combined(with: .opacity))
                }

                OwlSays(line: DayBriefing.line(tasks: tasks, routines: routines, goals: goals))
                    .padding(.top, 8)
                    .cardRow(bottom: 12)

                TipView(captureTip).cardRow(bottom: 8)
                if !entries.isEmpty { TipView(swipeTip).cardRow(bottom: 8) }

                if entries.isEmpty {
                    EmptyState(title: String(localized: "Nothing planned"),
                               message: String(localized: "Add a task, or set up a ritual you want to keep."),
                               actionTitle: String(localized: "New task")) { router.sheet = .quickTask }
                        .cardRow(top: 4)
                }

                if let upNext {
                    SectionCaps(title: upNext.section == .overdue ? String(localized: "Overdue · first things first")
                                                                  : String(localized: "Up next"),
                                color: upNext.section == .overdue ? Color.alertInk : Color.ink.opacity(0.5))
                        .cardRow(top: 10, bottom: 8)
                    UpNextCard(entry: upNext) { open(upNext) }
                        .cardRow(top: 0, bottom: 6)
                }

                if !todaysRituals.isEmpty {
                    SectionCaps(title: String(localized: "Rituals"),
                                count: ritualsDone == todaysRituals.count ? String(localized: "All kept")
                                                                          : String(localized: "\(todaysRituals.count - ritualsDone) left"))
                        .cardRow(top: 18, bottom: 4)

                    ScrollView(.horizontal) {
                        HStack(spacing: 10) {
                            ForEach(Array(todaysRituals.enumerated()), id: \.element.id) { index, ritual in
                                RitualCard(routine: ritual, tilt: index.isMultiple(of: 2) ? -2 : 2) {
                                    router.sheet = .routine(ritual)
                                }
                            }
                        }
                        .readablePadding(16)
                        .padding(.vertical, 8)
                    }
                    .scrollIndicators(.hidden)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }

                if !timeline.isEmpty {
                    SectionCaps(title: String(localized: "Your day"), count: "\(openTaskCount)")
                        .cardRow(top: 18, bottom: 2)

                    ForEach(timeline) { item in
                        switch item {
                        case .header(let section, let done, let total):
                            TimelineSectionHeader(section: section, done: done, total: total)
                                .cardRow(top: 14, bottom: 6)
                        case .folded(let section, let count):
                            FoldedSection(section: section, count: count) {
                                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { _ = expanded.insert(section) }
                                Haptics.soft(0.4)
                            }
                            .cardRow(top: 10, bottom: 2)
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
            .background { CanvasBackground() }
            .toolbarVisibility(.hidden, for: .navigationBar)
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

    /// The day's tasks as a timeline: a header per part of the day, a Now
    /// marker where you are, and finished past parts folded to one line.
    static func timelineItems(_ entries: [TimelineEntry], expanded: Set<DaySection>) -> [TimelineItem] {
        let now = Date.now
        let current = DaySection.current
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
            let done = rows.filter(\.isDone).count
            let finishedPast = done == rows.count && timed.contains(section) && section.rawValue < current.rawValue
            if finishedPast && !expanded.contains(section) {
                items.append(.folded(section, rows.count))
                continue
            }
            items.append(.header(section, done, rows.count))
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
                    .rotationEffect(.degrees(-5))
                VStack(alignment: .leading, spacing: 2) {
                    Text(count == 1 ? String(localized: "1 task coming up") : String(localized: "\(count) tasks coming up"))
                        .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                        .tracking(-0.3)
                        .foregroundStyle(Color.ink)
                    Text(String(localized: "Next: \(next.title), \((next.dueDate ?? .now).relativeDayText(includingTime: next.hasTime))"))
                        .font(.allo(.footnote, .bold))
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

/// The one thing to do next: a yellow block with big buttons.
struct UpNextCard: View {
    let entry: TimelineEntry
    var onOpen: () -> Void

    @Environment(AppRouter.self) private var router
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        // Soft butter by day, soft lavender at night, with text tinted to
        // match; both go deep in dark mode, so the card never glows.
        let night: Bool = DayPart.current.isNight
        let harmony = Harmony.tone(night ? .lilac : .yellow, dark: scheme == .dark)
        let cardInk: Color = harmony.ink
        HStack(spacing: 14) {
            Button(action: complete) {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(cardInk, lineWidth: 3)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle().inset(by: -8))
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(String(localized: "Mark \(title) as done"))
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if case .task(let t) = entry.source, !t.priority.marks.isEmpty {
                        Text(t.priority.marks).foregroundStyle(Color.alertInk)
                    }
                    Text(title)
                }
                .font(.allo(size: 21, weight: .heavy, relativeTo: .title3))
                .tracking(-0.5)
                .lineLimit(2)
                Text(subline)
                    .font(.allo(size: 13, weight: .heavy, relativeTo: .footnote))
                    .opacity(0.7)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            if case .task(let t) = entry.source {
                Button {
                    TaskActions.moveToTomorrow(t, router: router)
                } label: {
                    Image(systemName: "arrow.turn.up.right")
                        .font(.system(size: 14, weight: .heavy))
                        .frame(width: 36, height: 36)
                        .background(harmony.isDark ? harmony.soft : Color.white, in: .circle)
                        .contentShape(Circle().inset(by: -4))
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(String(localized: "Move to tomorrow"))
            }
        }
        .foregroundStyle(cardInk)
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, minHeight: 78, alignment: .leading)
        .background(harmony.bg, in: .rect(cornerRadius: Radius.card, style: .continuous))
        .contentShape(.rect)
        .onTapGesture(perform: onOpen)
    }

    /// "6:00 PM · in 2 h" or what it's for.
    private var subline: String {
        var parts: [String] = []
        if let meta { parts.append(meta) }
        let timing = label.replacingOccurrences(of: String(localized: "Up next · "), with: "")
        if timing != label { parts.append(timing) }
        return parts.isEmpty ? String(localized: "Tap to open") : parts.joined(separator: " · ")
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

/// A ritual as a square, slightly tilted tile in its color.
struct RitualCard: View {
    let routine: Routine
    var tilt: Double = 0
    /// A fixed width for the Today strip; nil fills the column it's in.
    var width: CGFloat? = 128
    var onOpen: () -> Void

    @State private var wiggle = 0
    @State private var cheers = 0
    /// Missing in the welcome after onboarding, which plays above the tabs.
    @Environment(AppRouter.self) private var router: AppRouter?

    /// The tile's content: icon and check, the name, and a count or tag.
    private func tile(tone: StickerTone, ink: Color, done: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Image(systemName: routine.symbol)
                    .font(.system(size: done ? 24 : 18, weight: .semibold))
                    .foregroundStyle(done ? ink : tone.onPage)
                    .frame(width: done ? nil : 36, height: done ? nil : 36)
                    .background(done ? Color.clear : tone.fill.opacity(0.35), in: .rect(cornerRadius: 12, style: .continuous))
                Spacer()
                check(tone: tone, done: done)
                    .padding(-7)
            }
            Spacer(minLength: 8)
            Text(routine.title)
                .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                .tracking(-0.4)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            if routine.isCounted && !done {
                Text("\(routine.tally(on: .now)) / \(routine.target)")
                    .font(.allo(size: 12, weight: .heavy, relativeTo: .caption2).monospacedDigit())
                    .opacity(0.7)
                    .padding(.top, 2)
            } else if !done && routine.isSlipping {
                SlippingTag(ink: ink)
                    .padding(.top, 4)
            } else if done && routine.streak > 1 {
                Text("🔥 \(routine.streak)")
                    .font(.allo(size: 12, weight: .heavy, relativeTo: .caption2).monospacedDigit())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .foregroundStyle(StickerTone.indigo.fill)
                    .background(Color.white, in: .capsule)
                    .rotationEffect(.degrees(6))
                    .contentTransition(.numericText())
                    .padding(.top, 4)
            }
        }
    }

    var body: some View {
        let tone: StickerTone = StickerTone(routine.accent)
        let done: Bool = routine.isDone(on: .now)
        let ink: Color = done ? (tone == .indigo ? Color.white : tone.deep) : Color.ink
        let actionName: String = done ? String(localized: "Mark as not done") : String(localized: "Mark as done")
        tile(tone: tone, ink: ink, done: done)
            .foregroundStyle(ink)
            .padding(14)
            .frame(width: width, height: 118, alignment: .topLeading)
            .frame(maxWidth: width == nil ? .infinity : nil, alignment: .topLeading)
            .background { tileBackground(tone, done: done) }
            .wiggle(on: wiggle)
            .overlay { SparkleBurst(trigger: cheers, radius: CGSize(width: 90, height: 80), count: 10) }
            .rotationEffect(.degrees(done ? tilt : 0))
            .contentShape(.rect)
            .onTapGesture(perform: onOpen)
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: done)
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
            CountCheck(routine: routine, ink: done ? tone.deep : tone.onPage, fill: tone.fill, size: 30, action: advance)
        } else {
            CheckButton(isOn: done, color: done ? tone.deep : tone.onPage, round: true, size: 30, checkColor: tone.fill,
                        label: routine.title, action: advance)
        }
    }

    private func advance() {
        let result = RitualActions.advance(routine, router: router)
        if result != .open { wiggle += 1 }
        if result == .milestone { cheers += 1 }
    }

    @ViewBuilder
    private func tileBackground(_ tone: StickerTone, done: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        if done {
            filledBackground(tone)
        } else {
            shape.fill(Color.surface.shadow(.drop(color: Color.cardShadow, radius: 10, y: 5)))
        }
    }

    @ViewBuilder
    private func filledBackground(_ tone: StickerTone) -> some View {
        // A die-cut sticker: flat color, a white border and a soft shadow.
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        shape.fill(tone.fill.shadow(.drop(color: Color.cardShadow, radius: 10, y: 6)))
        shape.strokeBorder(Color.white, lineWidth: 3)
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
                CheckButton(isOn: entry.isDone, color: Color.ink, round: false, size: 30, label: t.title, action: toggle)
                    .padding(.leading, -6)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        if !t.priority.marks.isEmpty && !t.isDone {
                            Text(t.priority.marks).foregroundStyle(Color.ember)
                        }
                        Text(t.title).foregroundStyle(t.isDone ? Color.inkTertiary : Color.ink)
                    }
                    .font(.allo(size: 18, weight: .heavy, relativeTo: .headline))
                    .tracking(-0.4)
                    .lineLimit(2)
                    Text(meta(t))
                        .font(.allo(.footnote, .bold))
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
            .padding(.vertical, 9)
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
        return t.goal?.title ?? (t.notes.isEmpty ? String(localized: "Task") : t.notes)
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
    case folded(DaySection, Int)
    case row(TimelineEntry)
    case now

    var id: String {
        switch self {
        case .header(let section, _, _): "h\(section.rawValue)"
        case .folded(let section, _): "f\(section.rawValue)"
        case .row(let entry): entry.id
        case .now: "now"
        }
    }
}
