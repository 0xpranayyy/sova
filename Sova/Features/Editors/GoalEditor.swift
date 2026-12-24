import SwiftUI
import SwiftData

/// Make or edit a goal. Its name is the poster's headline, and its icon and a
/// slip for each step stand behind the sheet.
struct GoalEditor: View {
    let goal: Goal?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router

    @State private var title: String
    @State private var symbol: String
    @State private var notes: String
    @State private var deadlineChoice: DeadlineChoice
    @State private var deadline: Date
    @State private var accent: Accent
    @State private var stepDraft = ""
    @State private var newSteps: [String] = []
    @State private var hops = 0
    @State private var suggesting = false
    @State private var suggestionFailed = false
    @FocusState private var nameFocused: Bool
    @FocusState private var stepFocused: Bool

    /// Quick deadlines, or a date you pick.
    enum DeadlineChoice: Hashable, CaseIterable {
        case none, month, threeMonths, sixMonths, custom

        var label: String {
            switch self {
            case .none: String(localized: "None")
            case .month: String(localized: "1 month")
            case .threeMonths: String(localized: "3 months")
            case .sixMonths: String(localized: "6 months")
            case .custom: String(localized: "Pick a date")
            }
        }

        var months: Int? {
            switch self {
            case .month: 1
            case .threeMonths: 3
            case .sixMonths: 6
            default: nil
            }
        }
    }

    init(goal: Goal?) {
        self.goal = goal
        _title = State(initialValue: goal?.title ?? "")
        _symbol = State(initialValue: goal?.symbol ?? "flag.checkered")
        _notes = State(initialValue: goal?.notes ?? "")
        _deadlineChoice = State(initialValue: goal == nil ? .threeMonths : (goal?.deadline == nil ? .none : .custom))
        _deadline = State(initialValue: goal?.deadline
                          ?? Calendar.current.date(byAdding: .month, value: 3, to: Date.now.startOfDay) ?? .now)
        _accent = State(initialValue: goal?.accent ?? .tide)
    }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var tone: StickerTone { StickerTone(accent) }
    private var hasDeadline: Bool { deadlineChoice != .none }
    private var trimmedDraft: String { stepDraft.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var draftSteps: [String] { trimmedDraft.isEmpty ? newSteps : newSteps + [trimmedDraft] }

    private static let ideas: [SuggestionChips.Idea] = [
        .init(title: String(localized: "Run a 5K"), symbol: "figure.run", accent: .ember),
        .init(title: String(localized: "Read 12 books"), symbol: "book.closed", accent: .marigold),
        .init(title: String(localized: "Learn Spanish"), symbol: "globe.europe.africa", accent: .lagoon),
        .init(title: String(localized: "Save $1,000"), symbol: "dollarsign", accent: .lime),
        .init(title: String(localized: "Launch my side project"), symbol: "paperplane", accent: .plum),
        .init(title: String(localized: "Get fit"), symbol: "dumbbell", accent: .rose),
    ]

    var body: some View {
        EditorPage(caption: goal == nil ? String(localized: "New goal") : String(localized: "Edit goal"),
                   tone: tone, things: things, happy: !trimmedTitle.isEmpty, hops: hops,
                   save: EditorSave(title: goal == nil ? String(localized: "Create goal") : String(localized: "Save changes"),
                                    missing: trimmedTitle.isEmpty ? String(localized: "Name your goal") : nil,
                                    action: save),
                   onClose: { dismiss() }) {
            EditorTitle(placeholder: String(localized: "What do you want to achieve?"), text: $title,
                        detail: summary, tone: tone, focused: $nameFocused)
        } content: {
            if goal == nil {
                SuggestionChips(ideas: Self.ideas) { idea in
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        title = idea.title
                        symbol = idea.symbol
                        accent = idea.accent
                    }
                    hops += 1
                    Haptics.pop()
                }
                .padding(.bottom, -6)
            }

            EditorCard(title: String(localized: "Deadline"),
                       value: hasDeadline ? deadline.formatted(.dateTime.day().month(.abbreviated).year()) : nil,
                       footer: hasDeadline ? nil : String(localized: "No rush. You can add one later.")) {
                VStack(alignment: .leading, spacing: 12) {
                    FlowChips(choices: DeadlineChoice.allCases, selection: $deadlineChoice, tone: tone) { $0.label }
                        .onChange(of: deadlineChoice) { _, choice in
                            if let months = choice.months,
                               let date = Calendar.current.date(byAdding: .month, value: months, to: Date.now.startOfDay) {
                                deadline = date
                            }
                        }
                    if deadlineChoice == .custom {
                        DatePicker(String(localized: "Date"), selection: $deadline,
                                   in: min(Date.now.startOfDay, goal?.deadline?.startOfDay ?? .now)..., displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .tint(tone.control)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }

            if goal == nil {
                EditorCard(title: String(localized: "Steps"), value: draftSteps.isEmpty ? nil : "\(draftSteps.count)",
                           footer: String(localized: "Your progress follows the steps you finish.")) {
                    steps
                }
            }

            EditorCard(title: String(localized: "Why it matters")) {
                TextField(String(localized: "A note to future you"), text: $notes, axis: .vertical)
                    .font(.allo(size: 17, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Color.ink)
                    .lineLimit(2...6)
            }

            EditorLook(accent: $accent, symbol: $symbol, symbols: SymbolChoices.goalSymbols)
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: deadlineChoice)
        .onChange(of: title) { suggestionFailed = false }
        .onAppear {
            if goal == nil { nameFocused = true }
        }
    }

    /// Its card, and a slip per step (as many as fit beside the owl).
    private var things: [StepThing] {
        let count: Int = goal?.steps.count ?? draftSteps.count
        return [.card("goal-" + symbol, symbol: symbol, tone: tone)] + (0..<min(count, 2)).map { .paper("step\($0)") }
    }

    // MARK: Steps

    private var steps: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(newSteps.enumerated()), id: \.offset) { index, step in
                HStack(spacing: 12) {
                    Text("\(index + 1)")
                        .font(.allo(size: 13, weight: .heavy, relativeTo: .footnote).monospacedDigit())
                        .foregroundStyle(tone.deep)
                        .frame(width: 26, height: 26)
                        .background(tone.fill, in: .circle)
                    Text(step)
                        .font(.allo(size: 16, weight: .heavy, relativeTo: .body))
                        .foregroundStyle(Color.ink)
                    Spacer(minLength: 4)
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { _ = newSteps.remove(at: index) }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(Color.inkSecondary)
                            .frame(width: 30, height: 30)
                            .background(Color.well, in: .circle)
                            .contentShape(Circle().inset(by: -7))
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(String(localized: "Remove \(step)"))
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(Color.inkSecondary)
                    .frame(width: 26, height: 26)
                    .background(Color.well, in: .circle)
                TextField(newSteps.isEmpty ? String(localized: "First step") : String(localized: "Next step"),
                          text: $stepDraft)
                    .font(.allo(size: 16, weight: .semibold, relativeTo: .body))
                    .focused($stepFocused)
                    .submitLabel(.next)
                    .onSubmit(addStep)
                if !trimmedDraft.isEmpty {
                    Button(String(localized: "Add"), action: addStep)
                        .font(.allo(size: 14, weight: .heavy, relativeTo: .footnote))
                        .foregroundStyle(tone.deep)
                        .padding(.horizontal, 14)
                        .frame(height: 32)
                        .background(tone.fill, in: .capsule)
                        .buttonStyle(.pressable)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(minHeight: 34)

            if StepSuggester.isAvailable && !trimmedTitle.isEmpty {
                SuggestStepsButton(title: String(localized: "Suggest steps"), busy: suggesting,
                                   failed: suggestionFailed, action: suggestSteps)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: trimmedDraft.isEmpty)
    }

    /// Asks the on-device model for first steps and adds them.
    private func suggestSteps() {
        guard !suggesting, !trimmedTitle.isEmpty else { return }
        suggesting = true
        suggestionFailed = false
        Haptics.soft(0.5)
        Task {
            let steps = (try? await StepSuggester.suggest(for: trimmedTitle, notes: notes)) ?? []
            suggesting = false
            guard !steps.isEmpty else {
                suggestionFailed = true
                return
            }
            let existing = Set(newSteps.map { $0.lowercased() })
            for (i, step) in steps.enumerated() where !existing.contains(step.lowercased()) {
                try? await Task.sleep(for: .milliseconds(i == 0 ? 0 : 120))
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { newSteps.append(step) }
                Haptics.pop(0.4)
            }
            Sounds.play(.pop)
        }
    }

    private func addStep() {
        guard !trimmedDraft.isEmpty else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { newSteps.append(trimmedDraft) }
        stepDraft = ""
        stepFocused = true
        Haptics.pop()
    }

    private var summary: String {
        var parts: [String] = []
        if hasDeadline {
            let days = Calendar.current.dateComponents([.day], from: Date.now.startOfDay, to: deadline.startOfDay).day ?? 0
            parts.append(days == 1 ? String(localized: "1 day left") : String(localized: "\(days) days left"))
        } else {
            parts.append(String(localized: "No deadline"))
        }
        let count = goal?.steps.count ?? draftSteps.count
        if count > 0 { parts.append(count == 1 ? String(localized: "1 step") : String(localized: "\(count) steps")) }
        return parts.joined(separator: " · ")
    }

    // MARK: Saving

    private func save() {
        guard !trimmedTitle.isEmpty else { return }
        let target: Goal
        if let goal {
            target = goal
        } else {
            target = Goal(title: trimmedTitle)
            context.insert(target)
        }
        target.title = trimmedTitle
        target.symbol = symbol
        target.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        target.deadline = hasDeadline ? deadline.startOfDay : nil
        target.accent = accent

        if goal == nil {
            let start = (target.steps.map(\.order).max() ?? -1) + 1
            for (i, step) in draftSteps.enumerated() {
                target.addStep(Milestone(title: step, order: start + i))
            }
        }
        try? context.save()
        SovaRefresh.changed(context)
        Haptics.success()
        if goal == nil {
            router.show(Toast(message: String(localized: "Goal created. You've got this.")))
        }
        dismiss()
    }
}
