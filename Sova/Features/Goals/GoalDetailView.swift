import SwiftUI
import SwiftData

/// One goal on a poster in its own color: how far along it is in huge
/// letters, the trail with a stop per step, and the owl waiting behind the
/// sheet. Below, the steps to tick off, linked tasks, and why it matters.
struct GoalDetailView: View {
    @Bindable var goal: Goal
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var newMilestone = ""
    @State private var confirmDelete = false
    @State private var cheers = 0
    @FocusState private var addFieldFocused: Bool
    /// The slider is being dragged: nothing counts as finished yet.
    @State private var sliding = false
    @State private var wasFinished = false

    private var tone: StickerTone { StickerTone(goal.accent) }
    private var finished: Bool { goal.progress >= 1 }
    private var nextStep: Milestone? { goal.sortedMilestones.first { !$0.isDone } }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                poster
                VStack(alignment: .leading, spacing: 30) {
                    if let line = owlLine { OwlSays(line: line) }
                    if goal.steps.isEmpty { manualProgress }
                    steps
                    tasks
                    if !goal.notes.isEmpty { why }
                    if finished && !goal.isArchived { archiveButton }
                }
                .readableColumn()
                .padding(.horizontal, 16)
                .padding(.top, owlLine == nil ? 2 : 6)
                .padding(.bottom, 40)
            }
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .posterPage(Harmony.tone(tone).bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Edit Goal", systemImage: "pencil") { router.sheet = .goal(goal) }
                    Button(goal.isArchived ? "Unarchive" : "Archive",
                           systemImage: goal.isArchived ? "tray.and.arrow.up" : "archivebox") {
                        goal.isArchived.toggle()
                    }
                    Divider()
                    Button("Delete Goal", systemImage: "trash", role: .destructive) { confirmDelete = true }
                } label: {
                    Label("More", systemImage: "ellipsis")
                }
            }
        }
        .confirmationDialog("Delete “\(goal.title)”?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete Goal", role: .destructive) {
                dismiss()
                context.delete(goal)
            }
        } message: {
            Text("Its steps are deleted too. Linked tasks are kept.")
        }
        .onAppear { wasFinished = finished }
        .onChange(of: finished) { if !sliding { settle() } }
        .onDisappear { SovaRefresh.changed(context) }
    }

    /// Celebrates once when the whole goal gets done.
    private func settle() {
        if finished && !wasFinished {
            cheers += 1
            Haptics.celebrate()
        }
        wasFinished = finished
    }

    // MARK: The poster

    private var poster: some View {
        let harmony = Harmony.tone(tone)
        return VStack(alignment: .leading, spacing: 0) {
            Text(facts)
                .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(harmony.mute)
                .contentTransition(.numericText())
            Text(goal.title)
                .font(.hero(40, weight: .heavy))
                .tracking(-1.8)
                .lineLimit(4)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            StepTrail(progress: goal.progress, done: goal.completedMilestones, total: goal.steps.count, harmony: harmony)
                .padding(.top, 14)
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(Int((goal.progress * 100).rounded()), format: .number)
                    .font(.hero(84, weight: .heavy))
                    .tracking(-4)
                    .contentTransition(.numericText(value: goal.progress))
                Text("%").font(.hero(40, weight: .heavy))
            }
            .lineLimit(1)
            .padding(.top, 4)
            // The trail above already says it.
            .accessibilityHidden(true)
        }
        .foregroundStyle(harmony.ink)
        .padding(.horizontal, 20)
        .padding(.bottom, Radius.sheet + 6)
        .frame(maxWidth: ReadableLayout.readable + 32, alignment: .leading)
        .overlay(alignment: .bottomTrailing) { crowd }
        .frame(maxWidth: .infinity)
        .background(harmony.bg)
        .overlay(alignment: .bottom) { SheetEdge() }
        .clipped()
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .animation(.spring(response: 0.5, dampingFraction: 0.75), value: goal.progress)
    }

    /// The goal's card and the owl, standing behind the sheet. The card turns
    /// into a trophy at the end.
    private var crowd: some View {
        HStack(alignment: .bottom, spacing: -8) {
            Thing(symbol: finished ? "trophy.fill" : goal.symbol,
                  tone: (finished ? StickerTone.pink : .lime).beside(owlOn: tone), width: 62)
                .rotationEffect(.degrees(-7))
                .id(finished)
                .transition(.offset(y: 100))
            PosterOwl(size: 108, tone: tone, happy: finished, celebrate: cheers)
                .overlay { SparkleBurst(trigger: cheers, radius: CGSize(width: 150, height: 120), count: 16) }
                .offset(y: 30)
        }
        .padding(.trailing, 14)
        .offset(y: 22 - Radius.sheet)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var facts: String {
        var parts = [goal.deadlineText ?? String(localized: "No deadline")]
        if !goal.steps.isEmpty {
            parts.append(goal.steps.count == 1 ? String(localized: "\(goal.completedMilestones) of 1 step")
                                               : String(localized: "\(goal.completedMilestones) of \(goal.steps.count) steps"))
        }
        return parts.joined(separator: " · ")
    }

    /// What the owl has to say, if anything.
    private var owlLine: String? {
        if finished { return String(localized: "You did it. All the way to the top!") }
        return goal.isBehindPace ? paceHint : nil
    }

    /// What to do about a goal that's behind: the next step, or a nudge.
    private var paceHint: String {
        if let step = nextStep {
            return String(localized: "Time's moving faster than progress. Try “\(step.title)” this week.")
        }
        if goal.steps.isEmpty {
            return String(localized: "Time's moving faster than progress. Add a few small steps to get going.")
        }
        return String(localized: "Time's moving faster than progress.")
    }

    // MARK: Progress by hand

    private var manualProgress: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionCaps(title: String(localized: "Progress"))
            Slider(value: $goal.manualProgress, in: 0...1, step: 0.01) {
                Text("Progress")
            } onEditingChanged: { editing in
                sliding = editing
                if !editing { settle() }
            }
            .tint(tone.control)
            .surface(cornerRadius: Radius.card, padding: 16)
            EditorNote(String(localized: "Slide it yourself, or add steps and it fills on its own."))
        }
    }

    // MARK: Steps

    private var steps: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionCaps(title: String(localized: "Steps"),
                        count: goal.steps.isEmpty ? nil : String(localized: "\(goal.completedMilestones) of \(goal.steps.count)"))
            VStack(spacing: 8) {
                ForEach(Array(goal.sortedMilestones.enumerated()), id: \.element.id) { index, step in
                    StepRow(step: step, number: index + 1, tone: tone, isNext: step === nextStep) { toggle(step) }
                        .contextMenu {
                            Button("Delete", systemImage: "trash", role: .destructive) { delete(step) }
                        }
                        .accessibilityAction(named: Text("Delete")) { delete(step) }
                }
                addRow
            }
        }
    }

    private var addRow: some View {
        let empty = newMilestone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return HStack(spacing: 12) {
            Image(systemName: "plus")
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(Color.inkSecondary)
                .frame(width: 34, height: 34)
                .background(Color.well, in: .circle)
                .accessibilityHidden(true)
            TextField("", text: $newMilestone,
                      prompt: Text(goal.steps.isEmpty ? String(localized: "Add the first step") : String(localized: "Add a step"))
                          .foregroundStyle(Color.inkSecondary))
                .font(.allo(size: 17, weight: .heavy, relativeTo: .body))
                .tracking(-0.3)
                .foregroundStyle(Color.ink)
                .focused($addFieldFocused)
                .submitLabel(.done)
                .onSubmit(addMilestone)
                .accessibilityLabel(Text("Add a step"))
            if !empty {
                Button(action: addMilestone) {
                    Text("Add")
                        .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                        .foregroundStyle(StickerTone.indigo.deep)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 40)
                        .background(StickerTone.indigo.fill, in: .capsule)
                }
                .buttonStyle(.pressable)
                .transition(.opacity)
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, 10)
        .padding(.vertical, 8)
        .frame(minHeight: 58)
        .cardBackground()
        .contentShape(.rect)
        .onTapGesture { addFieldFocused = true }
        .animation(.smooth(duration: 0.2), value: empty)
    }

    private func toggle(_ step: Milestone) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { step.isDone.toggle() }
        if step.isDone { Haptics.success(); Sounds.play(.check) } else { Sounds.play(.uncheck) }
    }

    private func delete(_ step: Milestone) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            goal.milestones?.removeAll { $0 == step }
            context.delete(step)
        }
    }

    // MARK: Tasks and the rest

    private var tasks: some View {
        let linked = goal.linkedTasks.sorted { a, b in
            a.isDone != b.isDone ? !a.isDone : TaskItem.ordering(a, b)
        }
        let open = linked.filter { !$0.isDone }.count
        return VStack(alignment: .leading, spacing: 10) {
            SectionCaps(title: String(localized: "Tasks"), count: linked.isEmpty ? nil : String(localized: "\(open) open"))
            VStack(spacing: 8) {
                ForEach(linked) { task in
                    TaskRow(task: task, showGoal: false) { router.sheet = .task(task) }
                        .cardBackground()
                }
            }
            Button {
                router.sheet = .newTask(goal)
            } label: {
                Label("Add a task", systemImage: "plus")
            }
            .buttonStyle(.inkCompact)
        }
    }

    private var why: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Why it matters")
                .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                .opacity(0.8)
                .accessibilityAddTraits(.isHeader)
            Text(goal.notes)
                .font(.hero(22, weight: .heavy))
                .tracking(-0.7)
                .fixedSize(horizontal: false, vertical: true)
        }
        .block(tone == .yellow ? .lilac : .yellow, cornerRadius: Radius.hero)
    }

    private var archiveButton: some View {
        Button {
            withAnimation(.smooth(duration: 0.25)) { goal.isArchived = true }
            Haptics.pop(0.5, sound: true)
            dismiss()
        } label: {
            Text("Move to archive")
        }
        .buttonStyle(.big(.indigo))
    }

    private func addMilestone() {
        let title = newMilestone.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        let next = (goal.steps.map(\.order).max() ?? -1) + 1
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            goal.addStep(Milestone(title: title, order: next))
        }
        newMilestone = ""
        addFieldFocused = true
        Haptics.pop(0.5, sound: true)
    }
}

/// A step as its own card. The next one is in the goal's color; a tap
/// anywhere ticks it.
private struct StepRow: View {
    let step: Milestone
    let number: Int
    let tone: StickerTone
    let isNext: Bool
    let onToggle: () -> Void

    private var ink: Color { isNext ? tone.deep : .ink }

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                ZStack {
                    if step.isDone {
                        Circle().fill(tone.fill)
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .black))
                            .foregroundStyle(tone.deep)
                            .transition(.scale.combined(with: .opacity))
                    } else {
                        Circle().strokeBorder(ink.opacity(isNext ? 1 : 0.3), lineWidth: 2.5)
                        Text("\(number)")
                            .font(.allo(size: 15, weight: .heavy, relativeTo: .footnote).monospacedDigit())
                            .minimumScaleFactor(0.6)
                    }
                }
                .frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 0) {
                    if isNext {
                        Text("Next")
                            .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
                            .opacity(0.8)
                    }
                    Text(step.title)
                        .font(.allo(size: isNext ? 19 : 17, weight: .heavy, relativeTo: .body))
                        .tracking(-0.4)
                        .strikethrough(step.isDone)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .opacity(step.isDone ? 0.55 : 1)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(minHeight: 58)
            .background(isNext ? tone.fill : Color.surface, in: .rect(cornerRadius: Radius.card, style: .continuous))
            .contentShape(.rect(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(step.title)
        .accessibilityValue(step.isDone ? String(localized: "Done") : isNext ? String(localized: "Next") : "")
        .accessibilityAddTraits(step.isDone ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { onToggle() }
    }
}
