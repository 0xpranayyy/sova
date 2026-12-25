import SwiftUI

/// Today on the wrist: a poster with what's left, the next thing, rituals
/// and tasks. Tap anything to tick it.
struct TodayScreen: View {
    @Environment(WatchStore.self) private var store
    // Coming back to the app redraws the greeting, the color and the date.
    @Environment(\.scenePhase) private var scenePhase

    private var day: WatchDay { store.day }

    var body: some View {
        @Bindable var store = store
        let part = WatchPart.at(.now)
        let current = day.isFromToday
        let _ = scenePhase
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    poster(part, current: current)

                    if !store.hasData {
                        note(String(localized: "Open Sova on your iPhone to get started."))
                    } else if !current {
                        note(String(localized: "Open Sova on your iPhone to load today."))
                    } else if day.total == 0 {
                        note(String(localized: "Nothing planned today. Add a task, or enjoy it."))
                    }

                    if current {
                        if let next = day.next, !day.allDone { UpNextCard(next: next) }
                        if !day.rituals.isEmpty {
                            SectionTitle(text: String(localized: "Rituals"))
                            RitualGrid(rituals: day.rituals)
                        }
                        if !day.tasks.isEmpty {
                            SectionTitle(text: String(localized: "Tasks"))
                            ForEach(day.tasks) { task in
                                TaskRow(task: task) { store.toggleTask(task.id) }
                            }
                        }
                    }

                    AddTaskButton().padding(.top, 4)
                    if store.hasData { footer }
                }
                .padding(.bottom, 8)
            }
            .navigationTitle(part.greeting)
        }
        .fullScreenCover(isPresented: $store.celebrating) {
            DayDoneView(day: day) { store.celebrating = false }
        }
    }

    private func poster(_ part: WatchPart, current: Bool) -> some View {
        let headline: String
        let caption: String
        if !current {
            headline = String(localized: "Hi\nthere.")
            caption = day.name
        } else if day.total == 0 {
            headline = String(localized: "All\nclear.")
            caption = day.name
        } else if day.allDone {
            headline = String(localized: "All\ndone.")
            caption = String(localized: "\(day.done) of \(day.total) done")
        } else {
            headline = String(localized: "\(day.left) to\ngo.")
            caption = String(localized: "\(day.done) of \(day.total) done")
        }
        return WatchPoster(tone: current && day.allDone ? .mint : part.tone, caption: caption, headline: headline,
                           happy: current && day.allDone)
    }

    private var footer: some View {
        VStack(spacing: 1) {
            if day.isFromToday && day.streak > 1 { Text("\(day.streak)-day streak") }
            Text("Updated \(day.date.formatted(date: .omitted, time: .shortened))")
        }
        .font(.sova(12, .semibold, relativeTo: .caption2))
        .foregroundStyle(.white.opacity(0.65))
        .frame(maxWidth: .infinity)
        .padding(.top, 2)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.sova(15, .bold, relativeTo: .footnote))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(WatchPalette.surface, in: .rect(cornerRadius: 18, style: .continuous))
    }
}

/// The top of the page: one flat color for the time of day, what's left in
/// big letters, and the owl peeking over the edge.
private struct WatchPoster: View {
    let tone: WatchTone
    let caption: String
    let headline: String
    let happy: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !caption.isEmpty {
                Text(caption)
                    .font(.sova(13, .semibold, relativeTo: .footnote))
                    .opacity(0.8)
                    .lineLimit(1)
                    .contentTransition(.numericText())
            }
            PosterLines(text: headline, size: 38)
        }
        .foregroundStyle(tone.deep)
        .padding(.horizontal, 13)
        .padding(.top, 9)
        .frame(maxWidth: .infinity, minHeight: 122, alignment: .topLeading)
        .background(alignment: .bottomTrailing) {
            PeekingWatchOwl(tone: tone, happy: happy, size: 100).offset(x: 4, y: 28)
        }
        .background(tone.fill)
        .clipShape(.rect(cornerRadius: 26, style: .continuous))
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

private struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.sova(19, .heavy, relativeTo: .headline))
            .tracking(-0.7)
            .foregroundStyle(.white)
            .padding(.leading, 4)
            .padding(.top, 8)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The one thing to do next, on a yellow card. A tap ticks it.
private struct UpNextCard: View {
    let next: WatchNext
    @Environment(WatchStore.self) private var store

    var body: some View {
        if let ritual = store.day.rituals.first(where: { $0.id == next.id }), ritual.isCounted {
            NavigationLink { RitualDetail(ritualID: ritual.id) } label: { card(badge: "\(ritual.tally)/\(ritual.target)") }
                .buttonStyle(.press)
        } else {
            Button { store.finishNext() } label: { card(badge: nil) }
                .buttonStyle(.press)
        }
    }

    private func card(badge: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(next.time.map { String(localized: "Next, \($0.formatted(date: .omitted, time: .shortened))") }
                     ?? String(localized: "Up next"))
                    .font(.sova(13, .semibold, relativeTo: .footnote))
                    .opacity(0.8)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let badge {
                    Text(badge).font(.sova(14, .heavy, relativeTo: .footnote))
                } else {
                    WatchCheck(done: false, ink: WatchPalette.navy, mark: WatchTone.yellow.fill)
                }
            }
            Text(next.title)
                .font(.sova(20, .heavy, relativeTo: .headline))
                .tracking(-0.7)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .foregroundStyle(WatchPalette.navy)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(WatchTone.yellow.fill, in: .rect(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Today's rituals as two-part cards. Plain ones tick on tap; counted ones
/// (like water) open a page where the Digital Crown counts.
private struct RitualGrid: View {
    let rituals: [WatchRitual]
    @Environment(WatchStore.self) private var store

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
            ForEach(rituals) { ritual in
                if ritual.isCounted {
                    NavigationLink {
                        RitualDetail(ritualID: ritual.id)
                    } label: {
                        RitualTile(ritual: ritual)
                    }
                    .buttonStyle(.press)
                } else {
                    Button { store.tapRitual(ritual.id) } label: {
                        RitualTile(ritual: ritual)
                    }
                    .buttonStyle(.press)
                }
            }
        }
    }
}

/// The symbol hides behind the name until the ritual is done, then stands up.
struct RitualTile: View {
    let ritual: WatchRitual
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let tone = WatchTone(name: ritual.tone)
        VStack(spacing: 0) {
            Color.clear.frame(height: 48)
            Text(ritual.title)
                .font(.sova(14, .heavy, relativeTo: .footnote))
                .tracking(-0.4)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 9)
                .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                .background(WatchPalette.raised, in: .rect(cornerRadius: 14, style: .continuous))
        }
        .background(alignment: .topLeading) {
            Image(systemName: ritual.symbol)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(tone.deep)
                .frame(height: 28)
                .padding(.leading, 10)
                .offset(y: ritual.done ? 10 : 30)
        }
        .overlay(alignment: .topTrailing) {
            Group {
                if ritual.isCounted && !ritual.done {
                    Text("\(ritual.tally)/\(ritual.target)")
                        .font(.sova(14, .heavy, relativeTo: .footnote).monospacedDigit())
                        .foregroundStyle(tone.deep)
                        .contentTransition(.numericText())
                } else {
                    WatchCheck(done: ritual.done, ink: tone.deep, mark: tone.fill)
                }
            }
            .padding(8)
        }
        .background(tone.fill)
        .clipShape(.rect(cornerRadius: 18, style: .continuous))
        .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.65), value: ritual.done)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ritual.isCounted ? Text("\(ritual.title), \(ritual.tally) of \(ritual.target)") : Text(ritual.title))
        .accessibilityAddTraits(ritual.done ? [.isButton, .isSelected] : .isButton)
    }
}

private struct TaskRow: View {
    let task: WatchTask
    let onToggle: () -> Void

    var body: some View {
        let tone = WatchTone(name: task.tone)
        Button(action: onToggle) {
            HStack(spacing: 9) {
                WatchCheck(done: task.done, ink: task.done ? tone.fill : .white, mark: tone.deep, size: 24)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        if !task.marks.isEmpty && !task.done {
                            Text(task.marks).foregroundStyle(WatchPalette.late)
                        }
                        Text(task.title)
                            .strikethrough(task.done)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    .font(.sova(16, .heavy, relativeTo: .body))
                    .tracking(-0.4)
                    .foregroundStyle(.white.opacity(task.done ? 0.55 : 1))
                    if let detail, !task.done {
                        Text(detail)
                            .font(.sova(13, .semibold, relativeTo: .footnote))
                            .foregroundStyle(task.overdue ? WatchPalette.late : .white.opacity(0.68))
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .frame(minHeight: 46)
            .background(WatchPalette.surface, in: .rect(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(task.done ? [.isButton, .isSelected] : .isButton)
    }

    private var detail: String? {
        let time = task.time?.formatted(date: .omitted, time: .shortened)
        guard task.overdue else { return time }
        return time.map { String(localized: "Late, \($0)") } ?? String(localized: "Late")
    }
}

/// Dictate or scribble a task; the iPhone reads the day and time from it.
private struct AddTaskButton: View {
    @Environment(WatchStore.self) private var store

    var body: some View {
        TextFieldLink(prompt: Text("Call Mom tomorrow 6pm")) {
            Label("New task", systemImage: "plus")
                .font(.sova(17, .heavy, relativeTo: .headline))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(WatchPalette.blue, in: .capsule)
        } onSubmit: { text in
            store.addTask(text)
        }
        .buttonStyle(.press)
    }
}
