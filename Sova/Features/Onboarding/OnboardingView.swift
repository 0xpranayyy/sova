import SwiftUI
import SwiftData

enum OnboardingStep: Int, CaseIterable, Comparable {
    case hello, pillars, name, rituals, goal, rhythm, finish

    static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }

    var next: OnboardingStep? { OnboardingStep(rawValue: rawValue + 1) }
    var previous: OnboardingStep? { OnboardingStep(rawValue: rawValue - 1) }

    /// The steps that show in the progress indicator.
    static let indicated: [OnboardingStep] = [.pillars, .name, .rituals, .goal, .rhythm]

    /// The first and last step belong to the owl; the rest ask something.
    var isScene: Bool { self == .hello || self == .finish }

    /// The poster's color. The last one is Today's, right now.
    var tone: StickerTone {
        switch self {
        case .hello: .cyan
        case .pillars: .mint
        case .name: .lilac
        case .rituals: .orange
        case .goal: .pink
        case .rhythm: .indigo
        case .finish: DayPart.current.tone
        }
    }
}

struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @AppStorage("theme") private var themeRaw = SovaTheme.ember.rawValue
    @AppStorage("userName") private var userName = ""
    @AppStorage("morningReminderOn") private var savedMorningOn = false
    @AppStorage("morningReminderMinutes") private var savedMorningMinutes = 8 * 60
    @AppStorage("eveningReminderOn") private var savedEveningOn = false
    @AppStorage("eveningReminderMinutes") private var savedEveningMinutes = 21 * 60

    @State private var step: OnboardingStep = .hello
    @State private var name = ""
    @State private var rituals: Set<String> = []
    @State private var goalTitle = ""
    @State private var morningOn = true
    @State private var morning = Reminders.time(hour: 8)
    @State private var eveningOn = true
    @State private var evening = Reminders.time(hour: 21)
    @State private var remindersGranted = false
    @State private var isRequesting = false
    @State private var look = CGSize(width: 0, height: 0.4)
    /// Where the main button sits on screen: the welcome wave rises from it.
    @State private var launchFrame: CGRect = .zero
    /// The practice task on the first question.
    @State private var practiceDone = false
    /// Taps on a ritual past the limit.
    @State private var refused = 0
    /// Bumped for each good answer: the owl hops.
    @State private var hops = 0
    /// Which way the last step change went, so steps slide the right way.
    @State private var forward = true
    @Environment(WaveDirector.self) private var waves

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var harmony: Harmony { .tone(step.tone) }
    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedGoal: String { goalTitle.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var chosenRituals: [RitualOption] { RitualOption.all.filter { rituals.contains($0.id) } }
    /// The little owl in the top bar smiles once you've answered.
    private var owlHappy: Bool {
        switch step {
        case .pillars: practiceDone
        case .name: !trimmedName.isEmpty
        case .rituals: !rituals.isEmpty
        case .goal: !trimmedGoal.isEmpty
        case .rhythm: morningOn || eveningOn
        default: false
        }
    }

    var body: some View {
        GeometryReader { geo in
            // Small screens, and any screen with the keyboard up.
            let compact: Bool = step == .name || geo.size.height < 640
            VStack(spacing: 0) {
                topBar
                ZStack(alignment: .bottom) { poster(compact: compact) }
                sheet
            }
            .background(harmony.bg.ignoresSafeArea())
            .animation(.spring(response: 0.45, dampingFraction: 0.9), value: compact)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard step == .hello else { return }
                        let dx = (value.location.x - geo.size.width / 2) / (geo.size.width / 2)
                        let dy = (value.location.y - geo.size.height * 0.5) / (geo.size.height / 2)
                        look = CGSize(width: max(-1, min(1, dx)), height: max(-1, min(1, dy)))
                    }
                    .onEnded { value in
                        look = .zero
                        // Swipe right to go back, like a navigation stack.
                        if step > .hello, step < .finish,
                           value.translation.width > 90, abs(value.translation.height) < 70 {
                            back()
                        }
                    }
            )
        }
        .tint(Color.ink)
        .sovaFeedback(.selection, trigger: step)
        // Replaying the welcome keeps the name you already gave.
        .onAppear { if name.isEmpty { name = userName } }
        .onChange(of: owlHappy) { _, happy in if happy { hops += 1 } }
    }

    // MARK: The poster

    private var topBar: some View {
        let indicated = OnboardingStep.indicated
        return HStack(spacing: 14) {
            if let position = indicated.firstIndex(of: step) {
                CircleAction(symbol: "chevron.left", label: String(localized: "Back"), inverted: harmony.isDark, action: back)
                    .transition(.opacity)
                StepTrack(position: position, count: indicated.count, harmony: harmony)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: 620)
        .frame(height: step.isScene ? 12 : 56)
    }

    private var slide: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                           removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity))
    }

    @ViewBuilder
    private func poster(compact: Bool) -> some View {
        if step.isScene {
            scene
                .id(step)
                .transition(slide)
        } else {
            StepHeader(headline: headline, detail: detail, harmony: harmony, compact: compact)
                .id(step)
                .transition(slide)
                .overlay(alignment: .bottom) { crowd(compact: compact) }
        }
    }

    /// Your picks and the owl, standing behind the sheet.
    private func crowd(compact: Bool) -> some View {
        HStack(alignment: .bottom, spacing: -6) {
            if !compact {
                ForEach(Array(things.enumerated()), id: \.element.id) { index, thing in
                    StepThingView(thing: thing, poster: step.tone)
                        .rotationEffect(.degrees(index.isMultiple(of: 2) ? -7 : 6))
                        .transition(.offset(y: 90))
                }
            }
            Spacer(minLength: 0)
            OwlMark(size: 104, happy: owlHappy, celebrate: hops)
                .offset(y: 32)
        }
        .padding(.leading, 26)
        .padding(.trailing, 10)
        .frame(maxWidth: 620)
        .offset(y: 26)
        .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.68), value: things)
        .accessibilityHidden(true)
    }

    private var things: [StepThing] {
        switch step {
        case .pillars:
            // The task slips away once it's ticked.
            (practiceDone ? [] : [.paper("task")])
                + [.card("ritual", symbol: "pencil.and.scribble", tone: .cyan), .card("goal", symbol: "flag.fill", tone: .pink)]
        case .rituals:
            chosenRituals.map { .card($0.id, symbol: $0.symbol, tone: StickerTone($0.accent)) }
        case .goal:
            trimmedGoal.isEmpty ? [] : [goalThing]
        case .rhythm:
            (morningOn ? [.clock("morning", morning)] : []) + (eveningOn ? [.clock("evening", evening)] : [])
        case .hello, .name, .finish:
            []
        }
    }

    private var goalThing: StepThing {
        let picked = GoalSuggestion.all.first { $0.title == trimmedGoal }
        return .card("goal", symbol: picked?.symbol ?? "flag.fill", tone: picked?.tone ?? .cyan)
    }

    private var headline: String {
        switch step {
        case .pillars: String(localized: "Three kinds\nof things.")
        case .name: String(localized: "What should\nI call you?")
        case .rituals: String(localized: "Pick your\nrituals.")
        case .goal: String(localized: "One goal for\nthis season.")
        case .rhythm: String(localized: "A little nudge,\ntwice a day.")
        case .hello: String(localized: "Hi, I'm\nSova.")
        case .finish: trimmedName.isEmpty ? String(localized: "You're\nall set.")
                                          : String(localized: "All set,\n\(trimmedName).")
        }
    }

    private var detail: String {
        switch step {
        case .pillars: String(localized: "Try it: tick off the task.")
        case .name: String(localized: "Only for your greeting. It stays on this device.")
        case .rituals:
            if rituals.isEmpty { String(localized: "Up to \(PlusGate.starterRituals) to start with.") }
            else if rituals.count < PlusGate.starterRituals { String(localized: "\(rituals.count) of \(PlusGate.starterRituals) picked.") }
            else { String(localized: "That's plenty to start. Tap one to swap it.") }
        case .goal: String(localized: "You get 90 days. No rush.")
        case .rhythm: String(localized: "Your top three, every morning.")
        case .hello, .finish: ""
        }
    }

    /// The first and last step: a huge owl with your things around it.
    private var scene: some View {
        let isHello: Bool = step == .hello
        return VStack(alignment: .leading, spacing: 0) {
            Text(headline)
                .font(.hero(64, weight: .heavy))
                .tracking(-3)
                .lineSpacing(-10)
                .lineLimit(2)
                .minimumScaleFactor(0.5)
                .foregroundStyle(harmony.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            GeometryReader { geo in
                let w: CGFloat = geo.size.width, h: CGFloat = geo.size.height
                let owl: CGFloat = min(w * 0.62, h * 0.95, 300)
                let around: [StepThing] = isHello ? Self.welcome : finishThings
                ZStack {
                    DayScene(part: isHello ? .morning : DayPart.current, edge: h + 20)
                    ForEach(Array(around.prefix(4).enumerated()), id: \.element.id) { index, thing in
                        let spot = Self.spots[index]
                        StepThingView(thing: thing, poster: step.tone, width: owl * 0.4)
                            .rotationEffect(.degrees(spot.lean))
                            .position(x: w / 2 + owl * spot.x, y: h - owl * spot.up)
                    }
                    OwlMark(size: owl, look: isHello ? look : .zero, happy: !isHello, celebrate: hops)
                        // In up to its cheeks.
                        .position(x: w / 2, y: h - owl * 0.26)
                    SparkleBurst(trigger: isHello ? 0 : hops, radius: CGSize(width: owl * 0.8, height: owl * 0.6), count: 16)
                        .position(x: w / 2, y: h - owl * 0.4)
                }
            }
            .frame(minHeight: 120)
            .accessibilityElement()
            .accessibilityLabel(String(localized: "Sova the owl"))
        }
        .frame(maxWidth: 620, maxHeight: .infinity, alignment: .leading)
        .frame(maxWidth: .infinity)
        .task {
            guard step == .finish else { return }
            try? await Task.sleep(for: .milliseconds(500))
            hops += 1
            Haptics.celebrate()
        }
    }

    /// Where things stand around the big owl, in owl widths.
    private static let spots: [(x: CGFloat, up: CGFloat, lean: Double)] =
        [(-0.6, 0.26, -10), (0.6, 0.28, 10), (-0.46, 0.68, -14), (0.46, 0.7, 14)]

    private static let welcome: [StepThing] = [
        .paper("task"), .card("ritual", symbol: "figure.walk", tone: .orange),
        .card("goal", symbol: "flag.fill", tone: .pink), .paper("list"),
    ]

    private var finishThings: [StepThing] {
        let picks: [StepThing] = chosenRituals.map { .card($0.id, symbol: $0.symbol, tone: StickerTone($0.accent)) }
            + (trimmedGoal.isEmpty ? [] : [goalThing])
        return picks.isEmpty ? [.paper("task"), .paper("list")] : picks
    }

    // MARK: The sheet

    private var sheet: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                stepView
                    .id(step)
                    .transition(slide)
            }
            bottomBar
        }
        .frame(maxWidth: .infinity)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet, style: .continuous)
                .fill(Color.canvas)
                .ignoresSafeArea(edges: .bottom)
        }
        .clipShape(SheetClip())
    }

    @ViewBuilder
    private var stepView: some View {
        switch step {
        case .hello:
            StepWords(text: String(localized: "I'll help you plan your day, keep your rituals and reach your goals."))
                .modifier(ScenePage())
        case .pillars: PillarsStep(taskDone: $practiceDone)
        case .name: NameStep(name: $name, onSubmit: primaryAction)
        case .rituals: RitualsStep(selection: $rituals, refused: $refused)
        case .goal: GoalStep(title: $goalTitle, onSubmit: primaryAction)
        case .rhythm: RhythmStep(name: trimmedName, morningOn: $morningOn, morning: $morning,
                                 eveningOn: $eveningOn, evening: $evening)
        case .finish:
            FinishStep(ritualCount: rituals.count, goalTitle: trimmedGoal, remindersOn: remindersGranted)
                .modifier(ScenePage())
        }
    }

    private var primaryTitle: String {
        switch step {
        case .hello: String(localized: "Get started")
        case .name: trimmedName.isEmpty ? String(localized: "Skip for now") : String(localized: "Continue")
        case .rituals: rituals.isEmpty ? String(localized: "Skip for now")
                                       : String(localized: "Continue with \(rituals.count)")
        case .finish: String(localized: "Open Sova")
        case .goal: trimmedGoal.isEmpty ? String(localized: "Skip for now") : String(localized: "Set this goal")
        case .rhythm: (morningOn || eveningOn) ? String(localized: "Turn on reminders") : String(localized: "Continue")
        default: String(localized: "Continue")
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 4) {
            Button(action: primaryAction) {
                HStack(spacing: 8) {
                    Text(primaryTitle)
                        .contentTransition(.numericText())
                        .animation(.smooth(duration: 0.3), value: primaryTitle)
                        .opacity(isRequesting ? 0 : 1)
                    if isRequesting { ProgressView().tint(StickerTone.indigo.deep) }
                    if !isRequesting && (step == .hello || step == .finish) {
                        Image(systemName: "arrow.right").font(.system(size: 17, weight: .heavy))
                    }
                }
            }
            .buttonStyle(.big(.indigo))
            .disabled(isRequesting)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { launchFrame = $0 }

            if step == .rhythm && (morningOn || eveningOn) {
                Button("Not now") {
                    morningOn = false
                    eveningOn = false
                    advance()
                }
                .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                .foregroundStyle(Color.ink)
                .frame(maxWidth: .infinity, minHeight: 46)
                .contentShape(.rect)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .frame(maxWidth: 612)
        .animation(.smooth(duration: 0.35), value: step)
    }

    // MARK: Flow

    private func primaryAction() {
        guard step == .rhythm, morningOn || eveningOn else { return advance() }
        isRequesting = true
        let morningTime = morningOn ? morning : nil
        let eveningTime = eveningOn ? evening : nil
        Task {
            let granted = await Reminders.enable(morning: morningTime, evening: eveningTime)
            remindersGranted = granted
            savedMorningOn = granted && morningOn
            savedEveningOn = granted && eveningOn
            savedMorningMinutes = minutes(of: morning)
            savedEveningMinutes = minutes(of: evening)
            isRequesting = false
            advance()
        }
    }

    private func minutes(of date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    private func advance() {
        if step == .name { userName = trimmedName }
        guard let next = step.next else { return finish() }
        forward = true
        withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) { step = next }
    }

    private func back() {
        guard let previous = step.previous else { return }
        forward = false
        withAnimation(.spring(response: 0.5, dampingFraction: 0.88)) { step = previous }
    }

    private func finish() {
        userName = trimmedName
        StarterContent.install(rituals: chosenRituals, goalTitle: trimmedGoal, theme: SovaTheme(rawValue: themeRaw) ?? .ember, in: context)
        // A wave in Sova's colors rises from the button and lands on Today.
        // The real Today is switched in underneath straight away; the wave
        // is only a cover over it that clears itself.
        let started = waves.play(.welcome, from: launchFrame)
        if started {
            var instant = Transaction()
            instant.disablesAnimations = true
            withTransaction(instant) { hasOnboarded = true }
            return
        }
        withAnimation(.smooth(duration: 0.7)) { hasOnboarded = true }
    }
}

/// The welcome and the last step: no scrolling, just the words.
private struct ScenePage: ViewModifier {
    func body(content: Content) -> some View {
        content
            .readableColumn(572)
            .padding(.horizontal, 22)
            .padding(.top, 28)
            .padding(.bottom, 14)
    }
}

/// Keeps scrolling content inside the sheet's rounded top, but lets the
/// sheet itself run on under the home indicator.
private struct SheetClip: Shape {
    func path(in rect: CGRect) -> Path {
        UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet, style: .continuous)
            .path(in: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height + 400))
    }
}

#Preview {
    OnboardingView()
        .environment(WaveDirector())
        .modelContainer(for: [TaskItem.self, Goal.self, Milestone.self, Routine.self], inMemory: true)
}
