import SwiftUI

// What's on the sheet for each step. The headline is on the poster above it.

/// A question's content: scrolls if it has to, in a comfortable column.
private struct StepPage<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) { content }
                .readableColumn(572)
                .padding(.horizontal, 20)
                .padding(.top, 26)
                .padding(.bottom, 20)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }
}

/// The words under a big owl, on the welcome and the last step.
struct StepWords: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.allo(size: 20, weight: .semibold, relativeTo: .title3))
            .tracking(-0.3)
            .foregroundStyle(Color.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 1. How it works

/// One of each thing Sova keeps, working: tick the task, watch the rest.
struct PillarsStep: View {
    @Binding var taskDone: Bool
    @State private var streakDays = 0
    @State private var goalProgress = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        StepPage {
            VStack(spacing: 10) {
                taskCard.reveal(0)
                ritualCard.reveal(1)
                goalCard.reveal(2)
            }
        }
        .task { await play() }
    }

    private func label(_ kind: String, _ detail: String) -> some View {
        HStack(spacing: 8) {
            Text(kind).font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
            Text(detail).font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline)).opacity(0.75)
        }
    }

    private var taskCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            label(String(localized: "Tasks"), String(localized: "Do them once"))
                .foregroundStyle(Color.ink)
            HStack(spacing: 4) {
                CheckButton(isOn: taskDone, round: true, size: 30, emphasized: true,
                            label: String(localized: "Send the proposal")) { tick() }
                    .padding(.leading, -7)
                Text("Send the proposal")
                    .font(.hero(23, weight: .heavy))
                    .tracking(-0.8)
                    .strikethrough(taskDone)
                    .foregroundStyle(taskDone ? Color.inkTertiary : Color.ink)
                Spacer(minLength: 0)
            }
        }
        .padding(18)
        .background(Color.surface, in: .rect(cornerRadius: Radius.card, style: .continuous))
        .contentShape(.rect)
        .onTapGesture { tick() }
    }

    private func tick() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { taskDone.toggle() }
    }

    private var ritualCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            label(String(localized: "Rituals"), String(localized: "Keep them going"))
            HStack(alignment: .firstTextBaseline) {
                Text("Morning pages")
                    .font(.hero(23, weight: .heavy))
                    .tracking(-0.8)
                Spacer()
                Text(streakDays == 1 ? String(localized: "1 day") : String(localized: "\(streakDays) days"))
                    .font(.hero(23, weight: .heavy).monospacedDigit())
                    .tracking(-0.8)
                    .contentTransition(.numericText())
            }
            HStack(spacing: 5) {
                ForEach(0..<7, id: \.self) { day in
                    Capsule()
                        .fill(day < streakDays ? Color.navy : Harmony.sky.pill)
                        .frame(height: 12)
                }
            }
            .padding(.top, 6)
        }
        .foregroundStyle(Color.navy)
        .padding(18)
        .background(Harmony.sky.bg, in: .rect(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            label(String(localized: "Goals"), String(localized: "Get there in steps"))
            HStack(alignment: .firstTextBaseline) {
                Text("Run a half marathon")
                    .font(.hero(23, weight: .heavy))
                    .tracking(-0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer()
                Text(goalProgress, format: .percent.precision(.fractionLength(0)))
                    .font(.hero(23, weight: .heavy).monospacedDigit())
                    .tracking(-0.8)
                    .contentTransition(.numericText(value: goalProgress))
            }
            StepTrail(progress: goalProgress, done: Int(goalProgress * 4), total: 4, harmony: .pink)
        }
        .foregroundStyle(Color.navy)
        .padding(18)
        .background(Harmony.pink.bg, in: .rect(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func play() async {
        if reduceMotion { streakDays = 5; goalProgress = 0.5; return }
        try? await Task.sleep(for: .milliseconds(600))
        withAnimation(.spring(response: 1.1, dampingFraction: 0.9)) { goalProgress = 0.5 }
        for day in 1...5 {
            try? await Task.sleep(for: .milliseconds(140))
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { streakDays = day }
        }
    }
}

// MARK: - 2. Name

/// Your name, and your own Today greeting you as you type.
struct NameStep: View {
    @Binding var name: String
    var onSubmit: () -> Void

    var body: some View {
        StepPage {
            BigField(placeholder: String(localized: "Your name"), text: $name,
                     contentType: .givenName, onSubmit: onSubmit)
                .reveal(0)
            DayHeaderCard(greeting: TodayView.greeting(for: name.trimmingCharacters(in: .whitespaces)),
                          done: 3, total: 8, streak: 0, things: Self.things, fullBleed: false)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .padding(.top, 14)
                .reveal(1)
        }
    }

    private static let things = [
        DayThing(id: "1", symbol: nil, tone: .yellow, done: false),
        DayThing(id: "2", symbol: "figure.walk", tone: .orange, done: false),
    ]
}

// MARK: - 3. Rituals

struct RitualsStep: View {
    @Binding var selection: Set<String>
    /// Counts taps past the limit; the line under the headline explains it.
    @Binding var refused: Int

    private var atLimit: Bool { selection.count >= PlusGate.starterRituals }

    var body: some View {
        StepPage {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(RitualOption.all) { ritual in
                    let selected: Bool = selection.contains(ritual.id)
                    RitualTile(ritual: ritual, selected: selected) { toggle(ritual) }
                        .opacity(atLimit && !selected ? 0.5 : 1)
                }
            }
            .modifier(Shake(trigger: refused))
            .reveal(0)
        }
        .sovaFeedback(.selection, trigger: selection)
    }

    private func toggle(_ ritual: RitualOption) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) {
            if selection.contains(ritual.id) {
                selection.remove(ritual.id)
            } else if atLimit {
                refused += 1
                Haptics.warning()
            } else {
                selection.insert(ritual.id)
            }
        }
    }
}

/// A little side-to-side shake when `trigger` changes.
private struct Shake: ViewModifier {
    let trigger: Int

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: Double(0), trigger: trigger) { view, x in
            view.offset(x: CGFloat(x))
        } keyframes: { _ in
            KeyframeTrack {
                SpringKeyframe(Double(-8), duration: 0.07)
                SpringKeyframe(Double(7), duration: 0.07)
                SpringKeyframe(Double(-4), duration: 0.07)
                SpringKeyframe(Double(0), duration: 0.2)
            }
        }
    }
}

/// A ritual as the card it will be on Today: grey with its symbol half
/// hidden until it's picked, then in full color with the symbol up.
private struct RitualTile: View {
    let ritual: RitualOption
    let selected: Bool
    let action: () -> Void

    var body: some View {
        let tone = StickerTone(ritual.accent)
        Button(action: action) {
            ZStack(alignment: .bottom) {
                selected ? tone.fill : Color.well
                Image(systemName: ritual.symbol)
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(selected ? tone.deep : Color.inkTertiary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.leading, 14)
                    .padding(.top, selected ? 16 : 36)
                Checkbox(isOn: selected, color: selected ? tone.deep : Color.ink, round: true, size: 28,
                         checkColor: tone.fill)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(12)
                VStack(alignment: .leading, spacing: 1) {
                    Text(ritual.title)
                        .font(.allo(size: 16, weight: .heavy, relativeTo: .headline))
                        .tracking(-0.4)
                        .foregroundStyle(Color.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(ritual.period.name)
                        .font(.allo(size: 13.5, weight: .semibold, relativeTo: .footnote))
                        .foregroundStyle(Color.inkSecondary)
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                .background(Color.surface, in: .rect(cornerRadius: 20, style: .continuous))
            }
            .frame(height: 124)
            .clipShape(.rect(cornerRadius: 22, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ritual.title)
        .accessibilityValue(ritual.period.name)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - 4. Goal

struct GoalStep: View {
    @Binding var title: String
    var onSubmit: () -> Void

    var body: some View {
        StepPage {
            BigField(placeholder: String(localized: "My goal is to…"), text: $title, size: 26,
                     autofocus: false, onSubmit: onSubmit)
                .reveal(0)
            Text("Or pick one")
                .font(.hero(22, weight: .heavy))
                .tracking(-0.8)
                .foregroundStyle(Color.ink)
                .padding(.top, 24)
                .padding(.leading, 4)
                .reveal(1)
            VStack(spacing: 8) {
                ForEach(GoalSuggestion.all) { row($0) }
            }
            .padding(.top, 10)
            .reveal(2)
        }
        .sovaFeedback(.selection, trigger: GoalSuggestion.all.first { $0.title == title }?.id)
    }

    private func row(_ suggestion: GoalSuggestion) -> some View {
        let selected: Bool = title == suggestion.title
        let tone: StickerTone = suggestion.tone
        return Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                title = selected ? "" : suggestion.title
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: suggestion.symbol)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(tone.deep)
                    .frame(width: 42, height: 42)
                    .background(tone.fill, in: .rect(cornerRadius: 14, style: .continuous))
                Text(suggestion.title)
                    .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                    .tracking(-0.4)
                    .foregroundStyle(selected ? tone.deep : Color.ink)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                Checkbox(isOn: selected, color: selected ? tone.deep : Color.ink, round: true, size: 26,
                         checkColor: tone.fill)
            }
            .padding(.leading, 9)
            .padding(.trailing, 16)
            .frame(minHeight: 60)
            .background(selected ? tone.fill : Color.surface, in: .rect(cornerRadius: 22, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(suggestion.title)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - 5. Reminders

struct RhythmStep: View {
    var name: String
    @Binding var morningOn: Bool
    @Binding var morning: Date
    @Binding var eveningOn: Bool
    @Binding var evening: Date

    @State private var dropped = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        StepPage {
            VStack(spacing: 10) {
                reminder(title: String(localized: "Morning plan"), symbol: "sun.max.fill",
                         tone: .yellow, isOn: $morningOn, time: $morning)
                reminder(title: String(localized: "Evening check-in"), symbol: "moon.fill",
                         tone: .lilac, isOn: $eveningOn, time: $evening)
            }
            .reveal(0)
            Text("What you'll see")
                .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Color.inkSecondary)
                .padding(.top, 24)
                .padding(.leading, 4)
                .reveal(1)
            NotificationPreview(name: name)
                .padding(.top, 8)
                .offset(y: dropped || reduceMotion ? 0 : -24)
                .opacity(dropped ? 1 : 0)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { dropped = true }
        }
        .sovaFeedback(.impact(weight: .light), trigger: dropped)
    }

    private func reminder(title: String, symbol: String, tone: StickerTone,
                          isOn: Binding<Bool>, time: Binding<Date>) -> some View {
        VStack(spacing: 0) {
            Toggle(isOn: isOn.animation(.spring(response: 0.4, dampingFraction: 0.85))) {
                HStack(spacing: 12) {
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(isOn.wrappedValue ? tone.deep : Color.inkTertiary)
                        .frame(width: 42, height: 42)
                        .background(isOn.wrappedValue ? tone.fill : Color.well, in: .rect(cornerRadius: 14, style: .continuous))
                    Text(title)
                        .font(.allo(size: 18, weight: .heavy, relativeTo: .headline))
                        .tracking(-0.4)
                        .foregroundStyle(Color.ink)
                }
            }
            .tint(StickerTone.mint.fill)
            if isOn.wrappedValue {
                DatePicker(selection: time, displayedComponents: .hourAndMinute) {
                    Text("Time")
                        .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Color.inkSecondary)
                }
                .padding(.leading, 54)
                .padding(.top, 8)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(Color.surface, in: .rect(cornerRadius: Radius.card, style: .continuous))
    }
}

/// What the morning notification will look like.
private struct NotificationPreview: View {
    var name: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            OwlMark(size: 28, blinks: false, reactsToTap: false)
                .frame(width: 42, height: 42)
                .background(Color.owlEye, in: .rect(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(name.isEmpty ? String(localized: "Good morning") : String(localized: "Good morning, \(name)"))
                        .font(.system(.subheadline, weight: .semibold))
                        .foregroundStyle(Color.ink)
                    Spacer()
                    Text("now").font(.caption).foregroundStyle(Color.inkSecondary)
                }
                Text("Call Mom · 6 PM\nSend the proposal\nRitual: Morning pages")
                    .font(.subheadline)
                    .foregroundStyle(Color.ink.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .background(Color.surface, in: .rect(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "Example notification: Good morning, with your top three for the day."))
    }
}

// MARK: - 6. Finish

/// What you've set up, as three blocks.
struct FinishStep: View {
    var ritualCount: Int
    var goalTitle: String
    var remindersOn: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                block(String(localized: "Rituals"), ritualCount == 0 ? String(localized: "Later") : "\(ritualCount)", .orange)
                block(String(localized: "Goal"), goalTitle.isEmpty ? String(localized: "Later") : String(localized: "Set"), .pink)
                block(String(localized: "Nudges"), remindersOn ? String(localized: "On") : String(localized: "Off"), .yellow)
            }
            Text("You can change any of this later.")
                .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Color.inkSecondary)
                .padding(.leading, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func block(_ label: String, _ value: String, _ tone: StickerTone) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
            Text(value)
                .font(.hero(30, weight: .heavy))
                .tracking(-1.2)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .foregroundStyle(tone.deep)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tone.fill, in: .rect(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
