import SwiftUI
import SwiftData

/// Make or edit a ritual. Its name is the poster's headline, and its icon and
/// reminder stand behind the sheet as you pick them.
struct RoutineEditor: View {
    let routine: Routine?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router
    @Query(sort: \Routine.order) private var routines: [Routine]

    @State private var title: String
    @State private var symbol: String
    @State private var accent: Accent
    @State private var period: DayPeriod
    @State private var weekdays: [Int]
    @State private var target: Int
    @State private var reminderOn: Bool
    @State private var reminderTime: Date
    @State private var shareImage: Image?
    @State private var confirmDelete = false
    @State private var hops = 0
    @FocusState private var nameFocused: Bool

    init(routine: Routine?) {
        self.routine = routine
        _title = State(initialValue: routine?.title ?? "")
        _symbol = State(initialValue: routine?.symbol ?? "sun.max")
        _accent = State(initialValue: routine?.accent ?? .tide)
        _period = State(initialValue: routine?.period ?? .morning)
        _weekdays = State(initialValue: routine?.weekdays ?? Array(1...7))
        _target = State(initialValue: routine?.target ?? 1)
        let minutes = routine?.reminderMinutes ?? -1
        _reminderOn = State(initialValue: minutes >= 0)
        _reminderTime = State(initialValue: Reminders.time(hour: minutes >= 0 ? minutes / 60 : 8,
                                                           minute: minutes >= 0 ? minutes % 60 : 0))
    }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var tone: StickerTone { StickerTone(accent) }
    private var canSave: Bool { !trimmedTitle.isEmpty && !weekdays.isEmpty }

    private static let ideas: [SuggestionChips.Idea] = [
        .init(title: String(localized: "Drink water"), symbol: "drop", accent: .tide),
        .init(title: String(localized: "Morning walk"), symbol: "figure.walk", accent: .ember),
        .init(title: String(localized: "Read 10 pages"), symbol: "book.closed", accent: .marigold),
        .init(title: String(localized: "Stretch"), symbol: "figure.flexibility", accent: .plum),
        .init(title: String(localized: "Journal"), symbol: "pencil.and.scribble", accent: .rose),
        .init(title: String(localized: "Meditate"), symbol: "wind", accent: .lagoon),
        .init(title: String(localized: "Screens off"), symbol: "moon", accent: .ink),
        .init(title: String(localized: "Workout"), symbol: "dumbbell", accent: .lime),
    ]

    var body: some View {
        EditorPage(caption: routine == nil ? String(localized: "New ritual") : String(localized: "Edit ritual"),
                   tone: tone, things: things, happy: canSave, hops: hops,
                   save: EditorSave(title: routine == nil ? String(localized: "Add ritual") : String(localized: "Save changes"),
                                    missing: trimmedTitle.isEmpty ? String(localized: "Give it a name")
                                             : weekdays.isEmpty ? String(localized: "Pick at least one day") : nil,
                                    action: save),
                   onClose: { dismiss() }) {
            EditorTitle(placeholder: String(localized: "Name your ritual"), text: $title,
                        detail: period.name + " · " + (weekdays.isEmpty ? String(localized: "No days yet") : Weekdays.summary(for: weekdays)),
                        tone: tone, focused: $nameFocused)
        } content: {
            if routine == nil {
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

            if let routine { stats(for: routine) }

            EditorCard(title: String(localized: "When")) {
                ChoiceTiles(options: DayPeriod.allCases.map {
                    .init(value: $0, title: $0.name, symbol: $0.symbol, tone: Self.sky($0))
                }, selection: $period)
            }

            EditorCard(title: String(localized: "Days"),
                       value: weekdays.isEmpty ? String(localized: "Pick at least one") : Weekdays.summary(for: weekdays)) {
                ToneWeekdays(selection: $weekdays, tone: tone)
            }

            EditorCard(title: String(localized: "How often"),
                       value: target == 1 ? String(localized: "One tap") : String(localized: "\(target) taps a day"),
                       footer: target == 1 ? nil : String(localized: "Good for glasses of water or sets.")) {
                FlowChips(choices: [1, 2, 3, 4, 5, 6, 8, 10], selection: $target, tone: tone) { n in
                    n == 1 ? String(localized: "Once") : "\(n)×"
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                EditorHeading(title: String(localized: "Reminder"))
                ReminderCard(title: String(localized: "Remind me"), symbol: "bell.fill", tone: .yellow,
                             isOn: $reminderOn, time: $reminderTime)
                if let usual = routine?.usualMinutes, usual != reminderMinutes {
                    suggestedTime(usual)
                }
                if reminderOn {
                    EditorNote(String(localized: "Only on its days, with a Done button right on the notification."))
                }
            }

            EditorLook(accent: $accent, symbol: $symbol, symbols: SymbolChoices.routineSymbols)

            if routine != nil {
                EditorDeleteButton(title: String(localized: "Delete ritual")) { confirmDelete = true }
            }
        }
        .confirmationDialog(String(localized: "Delete this ritual and its history?"), isPresented: $confirmDelete,
                            titleVisibility: .visible) {
            Button(String(localized: "Delete Ritual"), role: .destructive, action: delete)
        }
        .onAppear {
            if routine == nil { nameFocused = true }
        }
    }

    private var things: [StepThing] {
        [.card("ritual-" + symbol, symbol: symbol, tone: tone)] + (reminderOn ? [.clock("time", reminderTime)] : [])
    }

    private static func sky(_ period: DayPeriod) -> StickerTone {
        switch period {
        case .morning: .orange
        case .afternoon: .yellow
        case .evening: .lilac
        case .anytime: .mint
        }
    }

    // MARK: How it's going

    private func stats(for routine: Routine) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                stat(value: "\(routine.streak)", label: String(localized: "Day streak"), tone: tone == .pink ? .cyan : .pink)
                stat(value: routine.consistency(days: 30).formatted(.percent.precision(.fractionLength(0))),
                     label: String(localized: "Last 30 days"), tone: tone == .mint ? .cyan : .mint)
            }
            if let shareImage, routine.streak > 0 {
                ShareLink(item: shareImage,
                          preview: SharePreview(String(localized: "My \(routine.title) streak"), image: shareImage)) {
                    Text("Share my streak")
                        .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(Color.surface, in: .capsule)
                }
                .buttonStyle(.pressable)
            }
        }
        .task {
            // Draw the share card once, off the main render.
            let renderer = ImageRenderer(content: StreakCard(title: routine.title, symbol: routine.symbol,
                                                             tone: StickerTone(routine.accent), streak: routine.streak))
            renderer.scale = 3
            if let image = renderer.uiImage { shareImage = Image(uiImage: image) }
        }
    }

    private func stat(value: String, label: String, tone: StickerTone) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
            Text(value)
                .font(.hero(40, weight: .heavy))
                .tracking(-1.8)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .block(tone, cornerRadius: Radius.card, padding: 16)
        .accessibilityElement(children: .combine)
    }

    // MARK: Saving

    /// "Suggested 7:40 AM": when you usually do it, one tap to use it.
    private func suggestedTime(_ minutes: Int) -> some View {
        let time = Reminders.time(hour: minutes / 60, minute: minutes % 60)
        return Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                reminderOn = true
                reminderTime = time
            }
            Haptics.pop(0.5)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles").font(.system(size: 13, weight: .heavy))
                VStack(alignment: .leading, spacing: 0) {
                    Text(String(localized: "Suggested \(time.formatted(date: .omitted, time: .shortened))"))
                        .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                    Text(String(localized: "When you usually do it"))
                        .font(.allo(size: 12, weight: .bold, relativeTo: .caption))
                        .opacity(0.75)
                }
                Spacer(minLength: 4)
                Text(String(localized: "Use"))
                    .font(.allo(size: 14, weight: .heavy, relativeTo: .footnote))
            }
            .foregroundStyle(StickerTone.indigo.deep)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(StickerTone.indigo.fill, in: .rect(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.pressable)
        .transition(.scale.combined(with: .opacity))
    }

    private var reminderMinutes: Int {
        guard reminderOn else { return -1 }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        return (parts.hour ?? 8) * 60 + (parts.minute ?? 0)
    }

    private func save() {
        guard canSave else { return }
        if let routine {
            routine.title = trimmedTitle
            routine.symbol = symbol
            routine.accent = accent
            routine.period = period
            routine.weekdays = weekdays.sorted()
            routine.target = target
            routine.reminderMinutes = reminderMinutes
            RitualReminders.schedule(routine)
        } else {
            let new = Routine(title: trimmedTitle, symbol: symbol, accent: accent, period: period,
                              weekdays: weekdays.sorted(),
                              order: (routines.map(\.order).max() ?? -1) + 1)
            new.target = target
            new.reminderMinutes = reminderMinutes
            context.insert(new)
            RitualReminders.schedule(new)
        }
        if reminderOn { Task { await TaskAlerts.requestPermissionIfNeeded() } }
        try? context.save()
        SovaRefresh.changed(context)
        Haptics.success()
        if routine == nil {
            router.show(Toast(message: String(localized: "Added \(trimmedTitle) to your rituals")))
        }
        dismiss()
    }

    private func delete() {
        guard let routine else { return }
        RitualReminders.cancel(routine)
        context.delete(routine)
        try? context.save()
        SovaRefresh.changed(context)
        dismiss()
    }
}

/// A ritual's streak as a poster to share: the count, and its card and the
/// owl standing behind the sheet.
struct StreakCard: View {
    let title: String
    let symbol: String
    let tone: StickerTone
    let streak: Int

    var body: some View {
        let harmony = Harmony.tone(tone)
        ZStack(alignment: .bottom) {
            harmony.bg
            HStack(alignment: .bottom, spacing: 0) {
                Thing(symbol: symbol, tone: tone.beside(owlOn: tone), width: 118)
                    .rotationEffect(.degrees(-8))
                Spacer()
                PosterOwl(size: 190, tone: tone, happy: true).offset(y: 34)
            }
            .padding(.horizontal, 34)
            .offset(y: -56)
            VStack(alignment: .leading, spacing: -6) {
                Text(streak == 1 ? String(localized: "1 day of") : String(localized: "\(streak) days of"))
                Text(title + ".").lineLimit(2)
            }
            .font(.hero(56, weight: .heavy))
            .tracking(-2.6)
            .minimumScaleFactor(0.5)
            .foregroundStyle(harmony.ink)
            .padding(30)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            HStack(spacing: 10) {
                SovaTile(size: 34)
                Text("Kept with Sova")
                    .font(.allo(size: 19, weight: .heavy))
                    .tracking(-0.4)
                    .foregroundStyle(Color.navy)
                Spacer()
            }
            .padding(.horizontal, 26)
            .frame(height: 82)
            .background(Color(hex: 0xE6F3FE), in: UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous))
        }
        .frame(width: 400, height: 500)
        .clipped()
        .dynamicTypeSize(.large)
    }
}
