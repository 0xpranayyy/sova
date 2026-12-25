import SwiftUI
import SwiftData

/// One field that finds tasks, rituals and goals as you type: a lime poster
/// with the owl peeking over the field, and the results on the sheet below.
/// The poster folds away while you type, so the results get the room.
struct SearchView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]
    @Query(sort: \Routine.order) private var routines: [Routine]
    @Query(sort: \Goal.createdAt) private var goals: [Goal]

    @State private var query = ""
    @FocusState private var focused: Bool

    private let harmony = Harmony.lime
    /// The most tasks shown at once.
    private static let limit = 30

    private var needle: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func hit(_ text: String) -> Bool {
        text.localizedStandardContains(needle)
    }

    var body: some View {
        let found = needle.isEmpty ? [] : tasks.filter {
            hit($0.title) || hit($0.notes) || $0.checklist.contains { hit($0.title) }
        }
        // What's still open first, each half newest first.
        let foundTasks = found.filter { !$0.isDone } + found.filter(\.isDone)
        let foundRituals = needle.isEmpty ? [] : routines.filter { hit($0.title) }
        let foundGoals = needle.isEmpty ? [] : goals.filter { hit($0.title) || hit($0.notes) }
        let total = foundTasks.count + foundRituals.count + foundGoals.count

        VStack(spacing: 0) {
            header(total: total)
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    if needle.isEmpty {
                        shortcuts
                    } else if total == 0 {
                        nothing
                    }
                    if !foundTasks.isEmpty {
                        section(String(localized: "Tasks"), count: foundTasks.count) {
                            ForEach(foundTasks.prefix(Self.limit)) { row($0) }
                            if foundTasks.count > Self.limit {
                                EditorNote(String(localized: "And \(foundTasks.count - Self.limit) more. Keep typing to narrow it down."))
                            }
                        }
                    }
                    if !foundRituals.isEmpty {
                        section(String(localized: "Rituals"), count: foundRituals.count) {
                            ForEach(foundRituals) { row($0) }
                        }
                    }
                    if !foundGoals.isEmpty {
                        section(String(localized: "Goals"), count: foundGoals.count) {
                            ForEach(foundGoals) { row($0) }
                        }
                    }
                }
                .readableColumn()
                .padding(.horizontal, 16)
                .padding(.top, 24)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(Color.canvas)
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet, style: .continuous))
            // The poster shows in the corners.
            .background(alignment: .top) { harmony.bg.frame(height: Radius.sheet) }
        }
        .background(Color.canvas.ignoresSafeArea())
        .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.85), value: needle.isEmpty)
        .onAppear { focused = true }
        .tint(Color.ink)
    }

    // MARK: The poster

    private func header(total: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(needle.isEmpty ? String(localized: "Search") : String(localized: "\(total) found"))
                    .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(harmony.ink)
                    .contentTransition(.numericText())
                    .animation(.smooth(duration: 0.2), value: total)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                CircleAction(symbol: "xmark", label: String(localized: "Close"), inverted: false) { dismiss() }
            }
            .padding(.horizontal, 4)
            if needle.isEmpty {
                HeadlineLines(text: String(localized: "Find\nanything."), size: 48)
                    .foregroundStyle(harmony.ink)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(alignment: .bottomTrailing) {
                        // Stands behind the field, cut off by it.
                        PosterOwl(size: 108, tone: .lime)
                            .offset(x: -6, y: 44)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    .transition(.opacity)
            }
            field
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 16)
        .frame(maxWidth: ReadableLayout.readable + 32)
        .frame(maxWidth: .infinity)
        .background(harmony.bg.ignoresSafeArea(edges: .top))
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private var field: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 19, weight: .heavy))
                .foregroundStyle(Color.ink)
                .accessibilityHidden(true)
            TextField("", text: $query,
                      prompt: Text("Tasks, rituals, goals").foregroundStyle(Color.inkSecondary))
                .font(.hero(23, weight: .heavy))
                .tracking(-0.8)
                .foregroundStyle(Color.ink)
                .focused($focused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .accessibilityLabel(String(localized: "Search tasks, rituals and goals"))
            if !query.isEmpty {
                Button {
                    query = ""
                    focused = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Color.ink)
                        .frame(width: 30, height: 30)
                        .background(Color.well, in: .circle)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(String(localized: "Clear"))
            }
        }
        .padding(.leading, 18)
        .padding(.trailing, query.isEmpty ? 18 : 8)
        .frame(minHeight: 62)
        .cardBackground()
        .contentShape(.rect)
        .onTapGesture { focused = true }
    }

    // MARK: Before and without results

    /// Before you type: what you're most likely looking for.
    @ViewBuilder
    private var shortcuts: some View {
        let open = tasks.filter { !$0.isDone }.sorted(by: TaskItem.ordering).prefix(3)
        let rituals = routines.filter { $0.isScheduled(on: .now) && !$0.isDone(on: .now) }.prefix(2)
        let live = goals.filter { !$0.isArchived && $0.progress < 1 }.prefix(2)
        if open.isEmpty && rituals.isEmpty && live.isEmpty {
            EditorNote(String(localized: "Titles, notes and steps all count."))
        } else {
            section(String(localized: "Jump to"), count: nil) {
                ForEach(open) { row($0) }
                ForEach(rituals) { row($0) }
                ForEach(live) { row($0) }
            }
        }
    }

    private var nothing: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Nothing called “\(needle)”.")
                .font(.hero(28, weight: .heavy))
                .tracking(-1.1)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            Button(String(localized: "Add it as a task")) {
                router.captureDraft = needle
                router.sheet = .quickTask
            }
            .buttonStyle(.inkCompact)
        }
        .foregroundStyle(Color.navy)
        .padding(20)
        .padding(.trailing, 100)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .background(alignment: .bottomTrailing) {
            PosterOwl(size: 104, tone: .pink)
                .offset(x: -8, y: 34)
                .accessibilityHidden(true)
        }
        .background(Harmony.pink.bg)
        .clipShape(.rect(cornerRadius: Radius.hero, style: .continuous))
    }

    // MARK: Rows

    private func section<Rows: View>(_ title: String, count: Int?, @ViewBuilder rows: () -> Rows) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionCaps(title: title, count: count.map { "\($0)" })
            VStack(alignment: .leading, spacing: 8) { rows() }
        }
    }

    private func row(_ task: TaskItem) -> some View {
        let day = task.dueDate.map { $0.relativeDayText(includingTime: task.hasTime) } ?? String(localized: "Someday")
        return result(symbol: task.isDone ? "checkmark" : "circle", tone: StickerTone(task.accent), title: task.title,
                      detail: day + whyFound(task), faded: task.isDone) { router.sheet = .task(task) }
    }

    private func row(_ routine: Routine) -> some View {
        var detail = Weekdays.summary(for: routine.weekdays)
        if routine.streak > 1 { detail += " · " + String(localized: "\(routine.streak)-day streak") }
        return result(symbol: routine.symbol, tone: StickerTone(routine.accent), title: routine.title,
                      detail: detail, faded: false) { router.sheet = .routine(routine) }
    }

    private func row(_ goal: Goal) -> some View {
        var detail = goal.progress.formatted(.percent.precision(.fractionLength(0)))
        if goal.isArchived { detail += " · " + String(localized: "Archived") }
        if !needle.isEmpty && !hit(goal.title) { detail += " · " + String(localized: "In its notes") }
        return result(symbol: goal.symbol, tone: StickerTone(goal.accent), title: goal.title,
                      detail: detail, faded: goal.isArchived) { router.sheet = .goal(goal) }
    }

    /// Where the words are, when they aren't in the title.
    private func whyFound(_ task: TaskItem) -> String {
        guard !needle.isEmpty, !hit(task.title) else { return "" }
        if let step = task.checklist.first(where: { hit($0.title) }) { return " · " + step.title }
        return " · " + String(localized: "In its notes")
    }

    /// The title with the words you typed marked in yellow.
    private func marked(_ title: String) -> AttributedString {
        var text = AttributedString(title)
        if !needle.isEmpty, let range = text.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) {
            text[range].backgroundColor = StickerTone.yellow.fill
            text[range].foregroundColor = Color.navy
        }
        return text
    }

    private func result(symbol: String, tone: StickerTone, title: String, detail: String,
                        faded: Bool, open: @escaping () -> Void) -> some View {
        Button(action: open) {
            HStack(spacing: 12) {
                CardIcon(symbol: symbol, tone: tone, active: !faded)
                VStack(alignment: .leading, spacing: 1) {
                    Text(marked(title))
                        .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                        .tracking(-0.4)
                        .foregroundStyle(faded ? Color.inkSecondary : Color.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(detail)
                        .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
                        .foregroundStyle(Color.inkSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(Color.inkTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 62)
            .cardBackground()
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
    }
}
