import SwiftUI
import SwiftData
import TipKit

/// Capture a task as fast as you can type. Dates, times and priority are
/// read out of the text and highlighted in place as you write.
struct QuickCaptureView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @AppStorage("theme") private var themeRaw = SovaTheme.ember.rawValue
    @Query(filter: #Predicate<Goal> { !$0.isArchived }, sort: \Goal.createdAt) private var goals: [Goal]

    @State private var text = ""
    @State private var day: DayChoice = .today
    @State private var added = 0
    /// The sheet is as tall as what you've typed.
    @State private var height: CGFloat = 200
    @FocusState private var focused: Bool

    enum DayChoice: CaseIterable {
        case today, tomorrow, someday

        var label: String {
            switch self {
            case .today: String(localized: "Today")
            case .tomorrow: String(localized: "Tomorrow")
            case .someday: String(localized: "Someday")
            }
        }

        var date: Date? {
            switch self {
            case .today: Date.now.startOfDay
            case .tomorrow: Date.now.startOfDay.adding(days: 1)
            case .someday: nil
            }
        }
    }

    private var theme: SovaTheme { SovaTheme(rawValue: themeRaw) ?? .ember }
    private var parsed: ParsedTask { QuickParse.parse(text, goals: goals.map(\.title)) }
    private var parsedGoal: Goal? {
        guard let i = parsed.goalIndex, goals.indices.contains(i) else { return nil }
        return goals[i]
    }
    private var canSave: Bool { !parsed.title.isEmpty }
    private let fieldFont = Font.hero(28, weight: .heavy)

    /// The typed text with what the parser understood highlighted.
    private var highlighted: AttributedString {
        var attributed = AttributedString(text)
        attributed.foregroundColor = Color.ink
        if let range = parsed.dateRange, let r = Range(range, in: attributed) {
            attributed[r].foregroundColor = Color.navy
            attributed[r].backgroundColor = StickerTone.yellow.fill
        }
        if let range = parsed.repeatRange, let r = Range(range, in: attributed) {
            attributed[r].foregroundColor = StickerTone.mint.deep
            attributed[r].backgroundColor = StickerTone.mint.fill
        }
        if let range = parsed.priorityRange, let r = Range(range, in: attributed) {
            attributed[r].foregroundColor = StickerTone.pink.deep
            attributed[r].backgroundColor = StickerTone.pink.fill
        }
        if let range = parsed.goalRange, let r = Range(range, in: attributed) {
            attributed[r].foregroundColor = StickerTone.cyan.deep
            attributed[r].backgroundColor = StickerTone.cyan.fill
        }
        return attributed
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(added == 0 ? String(localized: "New task") : String(localized: "\(added) added. Keep going"))
                .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Color.navy)
                .contentTransition(.numericText())
                .padding(.leading, 4)

            ZStack(alignment: .topLeading) {
                Text(highlighted)
                    .font(fieldFont)
                    .tracking(-1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .allowsHitTesting(false)
                TextField("", text: $text, prompt: Text("Call Mom tomorrow 6pm !!").foregroundStyle(Color.inkTertiary),
                          axis: .vertical)
                    .font(fieldFont)
                    .tracking(-1)
                    .foregroundStyle(Color.clear)
                    .tint(Color.ink)
                    .lineLimit(1...4)
                    .focused($focused)
                    .submitLabel(.done)
                    .onChange(of: text) { _, newValue in
                        if newValue.contains("\n") {
                            text = newValue.replacingOccurrences(of: "\n", with: "")
                            save()
                        }
                    }
            }
            .padding(18)
            .background(Color.surface, in: .rect(cornerRadius: Radius.card, style: .continuous))
            .contentShape(.rect)
            .onTapGesture { focused = true }
            .padding(.top, 12)

            HStack(spacing: 8) {
                // What Sova read scrolls, so the buttons never get pushed out.
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        if let due = parsed.dueDate {
                            Token(symbol: "calendar",
                                  text: parsed.hasTime
                                    ? due.formatted(.dateTime.weekday(.abbreviated).day().hour().minute())
                                    : due.relativeDayText(includingTime: false))
                        } else {
                            ForEach(DayChoice.allCases, id: \.self) { choice in
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { day = choice }
                                } label: {
                                    Token(symbol: nil, text: choice.label, selected: day == choice)
                                }
                                .buttonStyle(.pressable)
                            }
                        }
                        if parsed.repeatRule != .none {
                            Token(symbol: "repeat", text: parsed.repeatRule.label)
                        }
                        if parsed.priority != .low {
                            Token(symbol: "flag", text: parsed.priority == .high ? String(localized: "High") : String(localized: "Medium"))
                        }
                        if let goal = parsedGoal {
                            Token(symbol: goal.symbol, text: goal.title)
                                .lineLimit(1)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                Button(action: openDetails) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color.navy)
                        .frame(width: 48, height: 48)
                        .background(Color.white, in: .circle)
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("More options")
                Button(action: save) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 19, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.navy, in: .circle)
                }
                .buttonStyle(.pressable)
                .disabled(!canSave)
                .opacity(canSave ? 1 : 0.35)
                .accessibilityLabel("Add task")
            }
            .padding(.top, 12)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: parsed.dueDate)
        }
        .padding(.horizontal, 16)
        .padding(.top, 26)
        .padding(.bottom, 12)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = max(200, $0) }
        .frame(maxHeight: .infinity, alignment: .top)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(World.tasks.bg)
        .sovaFeedback(.success, trigger: added)
        .sovaFeedback(.selection, trigger: parsed.dueDate != nil) { _, found in found }
        .sovaFeedback(.selection, trigger: parsed.priority)
        .sovaFeedback(.selection, trigger: parsed.repeatRule)
        .sovaFeedback(.selection, trigger: parsed.goalIndex)
        .task {
            if !router.captureDraft.isEmpty {
                text = router.captureDraft
                router.captureDraft = ""
            }
            focused = true
        }
    }

    @discardableResult
    private func makeTask() -> TaskItem? {
        let p = parsed
        guard !p.title.isEmpty else { return nil }
        let task = TaskItem(
            title: p.title,
            dueDate: p.dueDate ?? day.date,
            hasTime: p.dueDate != nil && p.hasTime,
            priority: p.priority,
            accent: theme.accent
        )
        task.repeatRule = p.repeatRule
        context.insert(task)
        if let i = p.goalIndex, goals.indices.contains(i) { task.goal = goals[i] }
        TaskAlerts.schedule(task)
        SovaRefresh.changed(context)
        if task.hasTime { Task { await TaskAlerts.requestPermissionIfNeeded() } }
        QuickCaptureTip().invalidate(reason: .actionPerformed)
        SwipeTip.isReady = true
        return task
    }

    private func save() {
        guard makeTask() != nil else { return }
        added += 1
        text = ""
        focused = true
    }

    private func openDetails() {
        if let task = makeTask() {
            router.sheet = .task(task)
        } else {
            router.sheet = .newTask(nil)
        }
    }
}

/// Something Sova read in the text, or a choice, on the poster.
private struct Token: View {
    let symbol: String?
    let text: String
    var selected = true

    var body: some View {
        HStack(spacing: 6) {
            if let symbol { Image(systemName: symbol).font(.system(size: 13, weight: .bold)) }
            Text(text).font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
        }
        .foregroundStyle(selected ? Color.white : Color.navy)
        .padding(.horizontal, 14)
        .frame(height: 42)
        .background(selected ? Color.navy : World.tasks.pill, in: .capsule)
        .contentShape(.capsule)
    }
}
