import SwiftUI
import SwiftData

/// Your goals. Up top, one mountain with every goal as a flag on the trail,
/// as high as it is done, and the owl waiting at the summit. Below, quick filters, the goal cards, the
/// ones you've achieved, and the archive.
struct GoalsView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Query(sort: \Goal.createdAt) private var allGoals: [Goal]
    @Namespace private var zoom
    @State private var path: [Goal] = []
    @State private var filter: GoalFilter = .all
    @State private var showArchived = false
    @State private var confirmDelete: Goal?

    var body: some View {
        let live = allGoals.filter { !$0.isArchived }
        let inProgress = live.filter { $0.progress < 1 }
        let achieved = live.filter { $0.progress >= 1 }
        let archived = allGoals.filter(\.isArchived)
        let counts = GoalFilter.counts(in: inProgress)
        // A filter that no longer matches anything lets go, so you never get
        // stuck on an empty list.
        let active: GoalFilter = inProgress.count > 1 && (counts[filter] ?? 0) > 0 ? filter : .all
        let shown = inProgress.filter(active.matches)

        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ScreenTitle(title: String(localized: "Goals"), subtitle: subtitle(inProgress.count, achieved.count)) {
                        CircleAction(symbol: "plus", label: String(localized: "New goal")) { router.sheet = router.newGoalSheet }
                    }
                    .padding(.top, 4)
                    .padding(.bottom, 2)

                    if live.isEmpty {
                        EmptyState(title: String(localized: "No goals yet"),
                                   message: String(localized: "Add a goal and break it into steps you can check off."),
                                   actionTitle: String(localized: "Set a goal")) { router.sheet = router.newGoalSheet }
                    } else {
                        GoalSummit(goals: inProgress, achieved: achieved.count)

                        if inProgress.count > 1 {
                            GoalFilterChips(selection: Binding(get: { active }, set: { filter = $0 }), counts: counts)
                                .padding(.horizontal, -16)
                        }

                        ForEach(shown) { goal in card(goal) }

                        if !achieved.isEmpty {
                            SectionCaps(title: String(localized: "Achieved"), count: "\(achieved.count)")
                                .padding(.top, 18)
                            ForEach(achieved) { goal in
                                TrophyRow(goal: goal) { open(goal) } onArchive: { archive(goal) }
                                    .matchedTransitionSource(id: goal.persistentModelID, in: zoom)
                            }
                        }
                    }

                    if !archived.isEmpty {
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { showArchived.toggle() }
                            Haptics.soft(0.4)
                        } label: {
                            HStack(spacing: 8) {
                                SectionLabel(String(localized: "Archived · \(archived.count)"))
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.heavy))
                                    .foregroundStyle(Color.inkTertiary)
                                    .rotationEffect(.degrees(showArchived ? 90 : 0))
                                Spacer()
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 14)

                        if showArchived {
                            ForEach(archived) { goal in
                                TrophyRow(goal: goal, archived: true) { open(goal) } onArchive: { archive(goal) }
                                    .matchedTransitionSource(id: goal.persistentModelID, in: zoom)
                                    .transition(.move(edge: .top).combined(with: .opacity))
                            }
                        }
                    }
                }
                .readableColumn()
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
                .animation(.spring(response: 0.45, dampingFraction: 0.85), value: filter)
                .animation(.spring(response: 0.45, dampingFraction: 0.85), value: achieved.count)
            }
            .scrollIndicators(.hidden)
            .background { CanvasBackground() }
            .toolbarVisibility(.hidden, for: .navigationBar)
            .refreshable {
                // Pull down for a word from the owl.
                await MainActor.run { Haptics.owl() }
                try? await Task.sleep(for: .milliseconds(450))
                await MainActor.run { router.show(Toast(message: OwlPepTalk.random())) }
            }
            .navigationDestination(for: Goal.self) { goal in
                GoalDetailView(goal: goal)
                    .toolbarVisibility(.visible, for: .navigationBar)
                    .navigationTransition(.zoom(sourceID: goal.persistentModelID, in: zoom))
            }
            .confirmationDialog(String(localized: "Delete “\(confirmDelete?.title ?? "")”?"),
                                isPresented: Binding(get: { confirmDelete != nil }, set: { if !$0 { confirmDelete = nil } }),
                                titleVisibility: .visible) {
                Button(String(localized: "Delete Goal"), role: .destructive) {
                    if let goal = confirmDelete {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { context.delete(goal) }
                        SovaRefresh.changed(context)
                        Haptics.warning()
                    }
                    confirmDelete = nil
                }
            } message: {
                Text(String(localized: "Its steps are deleted too. Linked tasks are kept."))
            }
        }
    }

    private func subtitle(_ inProgress: Int, _ achieved: Int) -> String {
        if inProgress == 0 && achieved == 0 { return String(localized: "Nothing in progress") }
        if achieved > 0 { return String(localized: "\(inProgress) in progress · \(achieved) achieved") }
        return String(localized: "\(inProgress) in progress")
    }

    private func card(_ goal: Goal) -> some View {
        GoalCard(goal: goal)
            .contentShape(.rect)
            .onTapGesture { open(goal) }
            .matchedTransitionSource(id: goal.persistentModelID, in: zoom)
            .contextMenu {
                Button(String(localized: "Edit Goal"), systemImage: "pencil") { router.sheet = .goal(goal) }
                Button(String(localized: "Add a Task"), systemImage: "plus") { router.sheet = .newTask(goal) }
                Button(String(localized: "Archive"), systemImage: "archivebox") { archive(goal) }
                Divider()
                Button(String(localized: "Delete Goal"), systemImage: "trash", role: .destructive) { confirmDelete = goal }
            }
            .scrollTransition(.animated(.spring(response: 0.5, dampingFraction: 0.8))) { content, phase in
                content
                    .scaleEffect(phase.isIdentity ? 1 : 0.94)
                    .opacity(phase.isIdentity ? 1 : 0.55)
                    .offset(y: phase.value * 14)
            }
            .transition(.scale(scale: 0.92).combined(with: .opacity))
    }

    private func open(_ goal: Goal) {
        Haptics.soft(0.45)
        path.append(goal)
    }

    private func archive(_ goal: Goal) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { goal.isArchived.toggle() }
        SovaRefresh.changed(context)
        Haptics.pop(0.5, sound: true)
        let archived = goal.isArchived
        router.show(Toast(message: archived ? String(localized: "Archived “\(goal.title)”")
                                            : String(localized: "Back in progress")) {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { goal.isArchived = !archived }
            SovaRefresh.changed(context)
        })
    }
}

// MARK: - Filters

enum GoalFilter: Hashable, CaseIterable {
    case all, dueSoon, almostThere, justStarted, noDeadline

    var title: String {
        switch self {
        case .all: String(localized: "All")
        case .dueSoon: String(localized: "Due soon")
        case .almostThere: String(localized: "Almost there")
        case .justStarted: String(localized: "Just started")
        case .noDeadline: String(localized: "No deadline")
        }
    }

    var symbol: String {
        switch self {
        case .all: "square.grid.2x2.fill"
        case .dueSoon: "hourglass"
        case .almostThere: "flame.fill"
        case .justStarted: "leaf.fill"
        case .noDeadline: "infinity"
        }
    }

    var tone: StickerTone {
        switch self {
        case .all: .indigo
        case .dueSoon: .pink
        case .almostThere: .orange
        case .justStarted: .mint
        case .noDeadline: .lilac
        }
    }

    func matches(_ goal: Goal) -> Bool {
        switch self {
        case .all: true
        case .dueSoon: (goal.daysLeft ?? .max) <= 14
        case .almostThere: goal.progress >= 0.7
        case .justStarted: goal.progress < 0.25
        case .noDeadline: goal.deadline == nil
        }
    }

    static func counts(in goals: [Goal]) -> [GoalFilter: Int] {
        var counts: [GoalFilter: Int] = [:]
        for goal in goals {
            for filter in allCases where filter.matches(goal) { counts[filter, default: 0] += 1 }
        }
        return counts
    }
}

private struct GoalFilterChips: View {
    @Binding var selection: GoalFilter
    let counts: [GoalFilter: Int]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(GoalFilter.allCases, id: \.self) { filter in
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
                            }
                            .foregroundStyle(on ? (filter.tone == .indigo ? Color.white : filter.tone.deep) : Color.ink)
                            .padding(.horizontal, 14)
                            .frame(height: 38)
                            .background(on ? filter.tone.fill : Color.surface, in: .capsule)
                            .overlay(Capsule().strokeBorder(Color.hairline, lineWidth: on ? 0 : 1.5))
                        }
                        .buttonStyle(.pressable)
                        .accessibilityAddTraits(on ? .isSelected : [])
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

// MARK: - Achieved

/// A finished goal as a small trophy sticker, ready to archive.
private struct TrophyRow: View {
    let goal: Goal
    var archived = false
    let onOpen: () -> Void
    let onArchive: () -> Void

    var body: some View {
        let tone = StickerTone(goal.accent)
        HStack(spacing: 12) {
            ZStack {
                StarburstShape(points: 12)
                    .fill(archived ? Color.well : tone.fill)
                    .frame(width: 48, height: 48)
                Image(systemName: archived ? goal.symbol : "trophy.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(archived ? Color.inkSecondary : (tone == .indigo ? Color.white : tone.deep))
            }
            .rotationEffect(.degrees(-8))
            VStack(alignment: .leading, spacing: 2) {
                Text(goal.title)
                    .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                    .tracking(-0.3)
                    .foregroundStyle(archived ? Color.inkSecondary : Color.ink)
                    .lineLimit(1)
                Text(archived ? String(localized: "\(Int((goal.progress * 100).rounded()))% · archived")
                              : goal.steps.count == 1 ? String(localized: "Achieved · 1 step")
                              : goal.steps.isEmpty ? String(localized: "Achieved") : String(localized: "Achieved · \(goal.steps.count) steps"))
                    .font(.allo(.footnote, .bold))
                    .foregroundStyle(Color.inkTertiary)
            }
            Spacer(minLength: 6)
            Button(action: onArchive) {
                Image(systemName: archived ? "tray.and.arrow.up.fill" : "archivebox.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.inkSecondary)
                    .frame(width: 40, height: 40)
                    .background(Color.well, in: .circle)
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(archived ? String(localized: "Unarchive") : String(localized: "Archive"))
        }
        .padding(12)
        .cardBackground()
        .contentShape(.rect)
        .onTapGesture(perform: onOpen)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// Short, honest encouragement from the owl, for anyone who pulls to refresh.
enum OwlPepTalk {
    static let all = [
        String(localized: "🦉 One step today beats ten someday."),
        String(localized: "🦉 Small steps still move the ring."),
        String(localized: "🦉 Break it down until the next step feels easy."),
        String(localized: "🦉 Progress, not perfect. Hoo!"),
        String(localized: "🦉 The owl believes in you. Quietly, but a lot."),
    ]

    static func random() -> String { all.randomElement() ?? all[0] }
}
