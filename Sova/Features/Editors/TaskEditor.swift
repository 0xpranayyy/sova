import SwiftUI
import SwiftData

/// Make or edit a task. What you type is the poster's headline; the slip, a
/// clock and its goal stand behind the sheet as you choose them. Typing
/// "tomorrow 6pm !!" offers to fill it all in.
struct TaskEditor: View {
    let task: TaskItem?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router
    @Query(filter: #Predicate<Goal> { !$0.isArchived }, sort: \Goal.createdAt) private var goals: [Goal]

    @State private var title: String
    @State private var notes: String
    @State private var day: DayChoice
    @State private var date: Date
    @State private var time: TimeChoice
    @State private var clock: Date
    @State private var priority: Priority
    @State private var accent: Accent
    @State private var goal: Goal?
    @State private var repeatRule: RepeatRule
    @State private var checklist: [ChecklistItem]
    @State private var checklistDraft = ""
    @State private var confirmDelete = false
    @State private var hops = 0
    @State private var breakingDown = false
    @State private var breakdownFailed = false
    @FocusState private var nameFocused: Bool
    @FocusState private var stepFocused: Bool

    enum DayChoice: Hashable, CaseIterable {
        case today, tomorrow, weekend, nextWeek, custom, none

        var label: String {
            switch self {
            case .today: String(localized: "Today")
            case .tomorrow: String(localized: "Tomorrow")
            case .weekend: String(localized: "This weekend")
            case .nextWeek: String(localized: "Next week")
            case .custom: String(localized: "Pick a date")
            case .none: String(localized: "Someday")
            }
        }

        /// The day this choice means, from today.
        var day: Date? {
            let cal = Calendar.current
            let today = Date.now.startOfDay
            switch self {
            case .today: return today
            case .tomorrow: return today.adding(days: 1)
            case .weekend:
                if cal.isDateInWeekend(today) { return today }
                return cal.nextDate(after: today, matching: DateComponents(weekday: 7), matchingPolicy: .nextTime)
            case .nextWeek:
                return cal.nextDate(after: today, matching: DateComponents(weekday: 2), matchingPolicy: .nextTime)
            case .custom, .none: return nil
            }
        }
    }

    enum TimeChoice: Hashable, CaseIterable {
        case none, morning, noon, evening, night, custom

        var label: String {
            switch self {
            case .none: String(localized: "Anytime")
            case .morning: String(localized: "9 AM")
            case .noon: String(localized: "Noon")
            case .evening: String(localized: "6 PM")
            case .night: String(localized: "9 PM")
            case .custom: String(localized: "Other time")
            }
        }

        var hour: Int? {
            switch self {
            case .morning: 9
            case .noon: 12
            case .evening: 18
            case .night: 21
            default: nil
            }
        }

        static func matching(_ date: Date) -> TimeChoice {
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            guard c.minute == 0 else { return .custom }
            return [.morning, .noon, .evening, .night].first { $0.hour == c.hour } ?? .custom
        }
    }

    init(task: TaskItem?, defaultGoal: Goal? = nil) {
        self.task = task
        _title = State(initialValue: task?.title ?? "")
        _notes = State(initialValue: task?.notes ?? "")
        let due = task?.dueDate
        let initialDay: DayChoice = if task == nil {
            .today
        } else if let due {
            Calendar.current.isDateInToday(due) ? .today : Calendar.current.isDateInTomorrow(due) ? .tomorrow : .custom
        } else {
            .none
        }
        _day = State(initialValue: initialDay)
        _date = State(initialValue: due?.startOfDay ?? Date.now.startOfDay)
        _time = State(initialValue: (task?.hasTime ?? false) ? TimeChoice.matching(due ?? .now) : .none)
        _clock = State(initialValue: (task?.hasTime ?? false) ? (due ?? .now)
                       : Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: .now) ?? .now)
        _priority = State(initialValue: task?.priority ?? .low)
        _accent = State(initialValue: task?.accent ?? defaultGoal?.accent ?? .ember)
        _goal = State(initialValue: task?.goal ?? defaultGoal)
        _repeatRule = State(initialValue: task?.repeatRule ?? .none)
        _checklist = State(initialValue: task?.checklist ?? [])
    }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var tone: StickerTone { StickerTone(accent) }

    /// The day picked, or nil for someday.
    private var chosenDay: Date? {
        switch day {
        case .none: nil
        case .custom: date.startOfDay
        default: day.day ?? date.startOfDay
        }
    }

    /// The full due date, with the time if one was picked.
    private var chosenDue: Date? {
        guard let base = chosenDay else { return nil }
        let cal = Calendar.current
        if let hour = time.hour {
            return cal.date(bySettingHour: hour, minute: 0, second: 0, of: base)
        }
        if time == .custom {
            let c = cal.dateComponents([.hour, .minute], from: clock)
            return cal.date(bySettingHour: c.hour ?? 18, minute: c.minute ?? 0, second: 0, of: base)
        }
        return base
    }

    private var hasTime: Bool { chosenDay != nil && time != .none }

    /// What typing "tomorrow 6pm !!" understood, if anything, for a new task.
    /// Parsed once per edit of the title, not on every render.
    @State private var parsed: ParsedTask? = nil

    private func parse() -> ParsedTask? {
        guard task == nil, !trimmedTitle.isEmpty else { return nil }
        let result = QuickParse.parse(title, goals: goals.map(\.title))
        guard result.dateRange != nil || result.priorityRange != nil || result.repeatRange != nil
                || result.goalRange != nil,
              !result.title.isEmpty else { return nil }
        return result
    }

    var body: some View {
        EditorPage(caption: task == nil ? String(localized: "New task") : String(localized: "Edit task"),
                   tone: tone, things: things, happy: !trimmedTitle.isEmpty, hops: hops,
                   save: EditorSave(title: task == nil ? String(localized: "Add task") : String(localized: "Save changes"),
                                    missing: trimmedTitle.isEmpty ? String(localized: "Write what needs doing") : nil,
                                    action: save),
                   onClose: { dismiss() }) {
            EditorTitle(placeholder: String(localized: "What needs doing?"), text: $title, detail: summary,
                        tone: tone, focused: $nameFocused)
        } content: {
            if let parsed { understood(parsed) }

            EditorCard(title: String(localized: "When"), value: whenText,
                       footer: day == .none ? String(localized: "It'll wait on Today until you get to it.") : nil) {
                when
            }

            if day != .none {
                EditorCard(title: String(localized: "Repeat")) {
                    FlowChips(choices: RepeatRule.allCases, selection: $repeatRule, tone: tone) { $0.label }
                }
                .transition(.opacity)
            }

            EditorCard(title: String(localized: "Priority")) {
                ChoiceTiles(options: [
                    .init(value: .low, title: String(localized: "Low"), symbol: "leaf.fill", tone: .mint),
                    .init(value: .medium, title: String(localized: "Medium"), symbol: "exclamationmark.2", tone: .yellow),
                    .init(value: .high, title: String(localized: "High"), symbol: "exclamationmark.3", tone: .pink),
                ], selection: $priority)
            }

            EditorCard(title: String(localized: "Steps"),
                       value: checklist.isEmpty ? nil : String(localized: "\(checklist.filter(\.done).count) of \(checklist.count) done")) {
                checklistEditor
            }

            EditorCard(title: String(localized: "Note")) {
                TextField(String(localized: "Anything to remember"), text: $notes, axis: .vertical)
                    .font(.allo(size: 17, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Color.ink)
                    .lineLimit(2...6)
            }

            if !goals.isEmpty {
                EditorCard(title: String(localized: "Goal"),
                           footer: goal == nil ? nil : String(localized: "Finishing it counts toward the goal.")) {
                    goalChips
                }
            }

            EditorCard(title: String(localized: "Color")) {
                TonePicker(selection: $accent)
            }

            if task != nil {
                EditorDeleteButton(title: String(localized: "Delete task")) { confirmDelete = true }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: day)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: time)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: parsed)
        .confirmationDialog(String(localized: "Delete this task?"), isPresented: $confirmDelete,
                            titleVisibility: .visible) {
            Button(String(localized: "Delete Task"), role: .destructive, action: delete)
        }
        .onChange(of: day) { _, choice in
            if let picked = choice.day { date = picked }
            if choice == .none { repeatRule = .none }
        }
        .onAppear { if task == nil { nameFocused = true } }
        .onChange(of: title, initial: true) {
            parsed = parse()
            breakdownFailed = false
        }
    }

    // MARK: The poster

    private var things: [StepThing] {
        [.paper("task")]
            + (hasTime ? [.clock("time", chosenDue ?? clock)] : [])
            + (goal.map { [.card("goal", symbol: $0.symbol, tone: StickerTone($0.accent))] } ?? [])
    }

    private var summary: String {
        var parts: [String] = [chosenDue?.relativeDayText(includingTime: hasTime) ?? String(localized: "Someday")]
        if repeatRule != .none && day != .none { parts.append(repeatRule.label) }
        if priority != .low { parts.append(priority == .high ? String(localized: "High priority") : String(localized: "Medium priority")) }
        if let goal { parts.append(goal.title) }
        return parts.joined(separator: " · ")
    }

    // MARK: When

    private var when: some View {
        VStack(alignment: .leading, spacing: 14) {
            FlowChips(choices: DayChoice.allCases, selection: $day, tone: tone) { $0.label }
            if day == .custom {
                // An overdue task keeps its own day in range, so
                // opening it never moves the date by itself.
                DatePicker(String(localized: "Date"), selection: $date,
                           in: min(Date.now.startOfDay, task?.dueDate?.startOfDay ?? .now)..., displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .tint(tone.control)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if day != .none {
                Text("What time?")
                    .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Color.inkSecondary)
                    .padding(.top, 4)
                    .padding(.leading, 2)
                FlowChips(choices: TimeChoice.allCases, selection: $time, tone: tone) { $0.label }
                if time == .custom {
                    DatePicker(String(localized: "Time"), selection: $clock, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .frame(height: 150)
                        .clipped()
                        .transition(.opacity)
                }
            }
        }
    }

    // MARK: Steps

    private var checklistEditor: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let task, task.keepsSlipping, checklist.isEmpty {
                slippingNudge(task)
            }
            ForEach($checklist) { $item in
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { item.done.toggle() }
                        Sounds.play(item.done ? .check : .uncheck)
                        Haptics.pop(0.5)
                    } label: {
                        Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(item.done ? tone.onPage : Color.inkTertiary)
                            .contentTransition(.symbolEffect(.replace))
                            .contentShape(Circle().inset(by: -11))
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(item.done ? String(localized: "Mark step not done") : String(localized: "Mark step done"))
                    TextField(String(localized: "Step"), text: $item.title)
                        .font(.allo(size: 16, weight: .semibold, relativeTo: .body))
                        .strikethrough(item.done, color: Color.inkTertiary)
                        .foregroundStyle(item.done ? Color.inkTertiary : Color.ink)
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            checklist.removeAll { $0.id == item.id }
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(Color.inkTertiary)
                            .frame(width: 26, height: 26)
                            .background(Color.well, in: .circle)
                            .contentShape(Circle().inset(by: -9))
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(String(localized: "Remove step"))
                }
                .frame(minHeight: 36)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            HStack(spacing: 12) {
                Image(systemName: "plus.circle")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Color.inkTertiary)
                TextField(checklist.isEmpty ? String(localized: "Add a step") : String(localized: "Next step"),
                          text: $checklistDraft)
                    .font(.allo(size: 16, weight: .semibold, relativeTo: .body))
                    .focused($stepFocused)
                    .submitLabel(.next)
                    .onSubmit(addChecklistItem)
            }
            .frame(minHeight: 36)

            if StepSuggester.isAvailable && !trimmedTitle.isEmpty && checklist.count < 3 {
                SuggestStepsButton(title: String(localized: "Break it down"), busy: breakingDown,
                                   failed: breakdownFailed, action: breakItDown)
                .transition(.scale.combined(with: .opacity))
            }
        }
    }

    /// A gentle word when a task keeps getting pushed back.
    private func slippingNudge(_ task: TaskItem) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "arrow.uturn.right")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(StickerTone.orange.deep)
                .frame(width: 28, height: 28)
                .background(StickerTone.orange.fill, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text("Moved \(task.deferCount) times")
                    .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                    .foregroundStyle(Color.ink)
                Text(StepSuggester.isAvailable
                     ? String(localized: "Big tasks hide. Break it into small steps and start with the first.")
                     : String(localized: "Big tasks hide. Add the first small step below."))
                    .font(.allo(size: 13, weight: .medium, relativeTo: .footnote))
                    .foregroundStyle(Color.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.bottom, 8)
        .accessibilityElement(children: .combine)
    }

    /// Asks the on-device model for small steps and adds them to the checklist.
    private func breakItDown() {
        guard !breakingDown, !trimmedTitle.isEmpty else { return }
        breakingDown = true
        breakdownFailed = false
        Haptics.soft(0.5)
        Task {
            let steps = (try? await StepSuggester.suggest(for: trimmedTitle, notes: notes)) ?? []
            breakingDown = false
            guard !steps.isEmpty else {
                stepFocused = true
                breakdownFailed = true
                return
            }
            let existing = Set(checklist.map { $0.title.lowercased() })
            for (i, step) in steps.enumerated() where !existing.contains(step.lowercased()) {
                try? await Task.sleep(for: .milliseconds(i == 0 ? 0 : 120))
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { checklist.append(ChecklistItem(title: step)) }
                Haptics.pop(0.4)
            }
            Sounds.play(.pop)
        }
    }

    private func addChecklistItem() {
        let title = checklistDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { checklist.append(ChecklistItem(title: title)) }
        checklistDraft = ""
        stepFocused = true
        Haptics.pop(0.4)
    }

    private var whenText: String? {
        guard let due = chosenDue else { return nil }
        return due.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
            + (hasTime ? ", " + due.formatted(date: .omitted, time: .shortened) : "")
    }

    // MARK: Understood from the title

    private func understood(_ parsed: ParsedTask) -> some View {
        var parts: [String] = []
        if let date = parsed.dueDate { parts.append(date.relativeDayText(includingTime: parsed.hasTime)) }
        if parsed.repeatRule != .none { parts.append(parsed.repeatRule.label) }
        if parsed.priority != .low { parts.append(parsed.priority == .high ? String(localized: "High priority") : String(localized: "Medium priority")) }
        if let i = parsed.goalIndex, goals.indices.contains(i) { parts.append(goals[i].title) }
        return Button { apply(parsed) } label: {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 15, weight: .bold))
                VStack(alignment: .leading, spacing: 1) {
                    Text(String(localized: "Use “\(parsed.title)”"))
                        .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                        .lineLimit(1)
                    Text(parts.joined(separator: " · "))
                        .font(.allo(size: 13, weight: .bold, relativeTo: .footnote))
                        .opacity(0.75)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Image(systemName: "arrow.turn.down.left")
                    .font(.system(size: 13, weight: .heavy))
            }
            .foregroundStyle(StickerTone.indigo.deep)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(StickerTone.indigo.fill, in: .rect(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.pressable)
        .transition(.move(edge: .top).combined(with: .opacity))
        .accessibilityHint(String(localized: "Fills in the date, time and priority from what you typed"))
    }

    private func apply(_ parsed: ParsedTask) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            title = parsed.title
            if let due = parsed.dueDate {
                date = due.startOfDay
                if Calendar.current.isDateInToday(due) { day = .today }
                else if Calendar.current.isDateInTomorrow(due) { day = .tomorrow }
                else { day = .custom }
                if parsed.hasTime {
                    time = TimeChoice.matching(due)
                    clock = due
                }
            }
            if parsed.priority != .low { priority = parsed.priority }
            if parsed.repeatRule != .none { repeatRule = parsed.repeatRule }
            if let i = parsed.goalIndex, goals.indices.contains(i) { goal = goals[i] }
        }
        hops += 1
        Haptics.pop()
    }

    // MARK: Goal

    private var goalChips: some View {
        FlowLayout(spacing: 8) {
            goalChip(nil)
            ForEach(goals) { goalChip($0) }
        }
        .sovaFeedback(.selection, trigger: goal?.persistentModelID)
    }

    private func goalChip(_ option: Goal?) -> some View {
        ChoiceChip(title: option?.title ?? String(localized: "None"), symbol: option?.symbol,
                   isOn: goal?.persistentModelID == option?.persistentModelID,
                   tone: option.map { StickerTone($0.accent) } ?? .indigo) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                goal = option
                if let option { accent = option.accent }
            }
        }
    }

    // MARK: Saving

    private func save() {
        guard !trimmedTitle.isEmpty else { return }
        let isNew = task == nil
        let target: TaskItem
        if let task {
            target = task
        } else {
            target = TaskItem(title: trimmedTitle)
            context.insert(target)
        }
        target.title = trimmedTitle
        target.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        target.hasTime = hasTime
        target.dueDate = chosenDue
        target.priority = priority
        target.accent = accent
        target.goal = goal
        target.repeatRule = chosenDay == nil ? .none : repeatRule
        var steps = checklist.filter { !$0.title.trimmingCharacters(in: .whitespaces).isEmpty }
        let draft = checklistDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if !draft.isEmpty { steps.append(ChecklistItem(title: draft)) }
        target.checklist = steps
        TaskAlerts.schedule(target)
        SovaRefresh.changed(context)
        Haptics.success()
        if target.hasTime { Task { await TaskAlerts.requestPermissionIfNeeded() } }
        if isNew {
            let when = chosenDue.map { $0.relativeDayText(includingTime: hasTime) } ?? String(localized: "someday")
            let laterOn = chosenDue.map { $0 >= Date.now.endOfDay } ?? false
            router.show(Toast(message: laterOn ? String(localized: "Added for \(when). It's in Tasks.")
                                               : String(localized: "Added for \(when)")))
        }
        dismiss()
    }

    private func delete() {
        guard let task else { return }
        TaskAlerts.cancel(task)
        context.delete(task)
        SovaRefresh.changed(context)
        dismiss()
    }
}
