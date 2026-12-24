import SwiftUI
import StoreKit

// Today, as your day: a poster with the owl and everything still to do, then
// the day's tasks on a timeline (Morning, Afternoon, Evening, Anytime) with a
// Now marker, and finished parts of the day folded away.

/// One thing on today's poster. It slips behind the sheet once it's done.
struct DayThing: Identifiable, Equatable {
    let id: String
    /// nil for a task, which is a slip of paper.
    let symbol: String?
    let tone: StickerTone
    let done: Bool

    /// The first few things of the day, tasks and rituals taking turns.
    static func pick(from entries: [TimelineEntry], limit: Int = 4) -> [DayThing] {
        let open = entries.filter { !$0.isDone } + entries.filter(\.isDone)
        var tasks: [DayThing] = [], rituals: [DayThing] = []
        for entry in open {
            switch entry.source {
            case .task: tasks.append(DayThing(id: entry.id, symbol: nil, tone: .yellow, done: entry.isDone))
            case .routine(let r): rituals.append(DayThing(id: entry.id, symbol: r.symbol, tone: StickerTone(r.accent), done: entry.isDone))
            }
        }
        var picked: [DayThing] = []
        while picked.count < limit, !(tasks.isEmpty && rituals.isEmpty) {
            if !rituals.isEmpty { picked.append(rituals.removeFirst()) }
            if picked.count < limit, !tasks.isEmpty { picked.append(tasks.removeFirst()) }
        }
        // A steady order, so ticking one never shuffles the others.
        return picked.sorted { $0.id < $1.id }
    }
}

/// The top of Today: the date, a greeting, how much is left, and the owl
/// peeking over the sheet with what's left standing beside it. Celebrates
/// when the last thing is ticked.
struct DayHeaderCard: View {
    let greeting: String
    let done: Int
    let total: Int
    let streak: Int
    var things: [DayThing] = []
    var actions: [PosterAction] = []
    /// Off in onboarding, where it's a card rather than the top of the page.
    var fullBleed = true
    /// Called with the owl's place on screen when the whole day is done.
    var onDayComplete: ((CGRect) -> Void)? = nil

    @Environment(\.requestReview) private var requestReview
    @State private var cheers = 0
    @State private var owlFrame: CGRect = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let height: CGFloat = 304

    private var allDone: Bool { total > 0 && done == total }

    private var count: String {
        if total == 0 { return String(localized: "Nothing planned.") }
        if allDone { return String(localized: "All done.") }
        let left = total - done
        return left == 1 ? String(localized: "1 thing to go.") : String(localized: "\(left) things to go.")
    }

    private var detail: String {
        var parts: [String] = []
        if total > 0 { parts.append(String(localized: "\(done) of \(total) done")) }
        if streak > 1 { parts.append(String(localized: "\(streak)-day streak")) }
        return parts.isEmpty ? String(localized: "A clear day") : parts.joined(separator: " · ")
    }

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            poster(part: DayPart.at(timeline.date), date: timeline.date)
        }
        .onChange(of: done) { old, new in
            // The last thing of the day: the owl hops, sparkles burst, and a
            // rolling haptic plays.
            if total > 0, new == total, old < total {
                cheers += 1
                Haptics.celebrate()
                if let onDayComplete {
                    onDayComplete(owlFrame)
                } else if ReviewPrompt.shouldAskAfterCelebration() {
                    Task {
                        try? await Task.sleep(for: .seconds(2.5))
                        requestReview()
                    }
                }
            }
        }
    }

    private func poster(part: DayPart, date: Date) -> some View {
        Poster(harmony: part.harmony,
               caption: date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()),
               headline: [greeting + ".", count], size: 40, detail: detail,
               height: Self.height, actions: actions, hasSheet: fullBleed) { size in
            scene(part: part, size: size)
        }
        .clipShape(.rect(cornerRadius: fullBleed ? 0 : Radius.hero, style: .continuous))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.8), value: part)
    }

    /// Things stand at these places behind the sheet: across, up, and leaning.
    private static let spots: [(x: CGFloat, up: CGFloat, lean: Double)] =
        [(0.14, 74, -8), (0.345, 64, 7), (0.95, 82, 9), (0.5, 48, -4)]

    /// A card never wears the owl's yellow or the sky's own color.
    private static func tone(_ tone: StickerTone, on part: DayPart) -> StickerTone {
        if tone == .yellow { return .lime }
        return tone == part.tone ? .lilac : tone
    }

    private func scene(part: DayPart, size: CGSize) -> some View {
        let edge: CGFloat = size.height - (fullBleed ? Radius.sheet : 0)
        return ZStack {
            DayScene(part: part, edge: edge)
            ForEach(Array(things.prefix(Self.spots.count).enumerated()), id: \.element.id) { index, thing in
                let spot = Self.spots[index]
                let away: Bool = thing.done
                Thing(symbol: thing.symbol, tone: Self.tone(thing.tone, on: part), width: 80)
                    .rotationEffect(.degrees(away ? 0 : spot.lean))
                    .position(x: size.width * spot.x, y: edge - spot.up + 52 + (away ? 96 : 0))
                    .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.75), value: away)
            }
            .accessibilityHidden(true)
            owl(part: part)
                .position(x: size.width * 0.72, y: edge - 12)
        }
    }

    /// The owl peeking over the sheet: sleepy at night, happy when it's done.
    private func owl(part: DayPart) -> some View {
        SceneOwl(size: 150, happy: allDone, celebrate: cheers, sleepy: part.isNight && !allDone)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { owlFrame = $0 }
            .overlay { SparkleBurst(trigger: cheers, radius: CGSize(width: 150, height: 120)) }
    }
}

extension DaySection {
    var tone: StickerTone {
        switch self {
        case .overdue: .orange
        case .morning: .pink
        case .afternoon: .yellow
        case .evening: .lilac
        case .anytime: .cyan
        }
    }

    var symbol: String {
        switch self {
        case .overdue: "exclamationmark.circle.fill"
        case .morning: "sunrise.fill"
        case .afternoon: "sun.max.fill"
        case .evening: "moon.stars.fill"
        case .anytime: "sparkles"
        }
    }
}

/// The time column, rail and dot that every timeline row sits on.
private struct Rail: View {
    var done = false
    var tone: StickerTone? = nil

    var body: some View {
        ZStack(alignment: .top) {
            Rectangle()
                .fill(Color.ink.opacity(0.08))
                .frame(width: 2)
                .padding(.vertical, -8)
            Circle()
                .fill(done ? StickerTone.mint.fill : (tone?.fill ?? Color.ink))
                .frame(width: 12, height: 12)
                .padding(.top, 21)
        }
        .frame(width: 16)
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityHidden(true)
    }
}

/// A part of the day: its symbol, its name and how much of it is done.
struct TimelineSectionHeader: View {
    let section: DaySection
    let done: Int
    let total: Int

    var body: some View {
        HStack(spacing: 8) {
            Color.clear.frame(width: 44 + 8 + 16)
            Image(systemName: section.symbol)
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(section.tone.deep)
                .frame(width: 26, height: 26)
                .background(section.tone.fill, in: .circle)
            Text(section.title)
                .font(.allo(size: 18, weight: .heavy, relativeTo: .headline))
                .tracking(-0.4)
                .foregroundStyle(Color.ink)
            Spacer()
            Text(done == total ? String(localized: "\(done) of \(total) ✓") : String(localized: "\(done) of \(total)"))
                .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote).monospacedDigit())
                .foregroundStyle(done == total ? Color.positive : Color.inkSecondary)
                .contentTransition(.numericText())
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A finished part of the day, folded to one line. Tap to open it again.
struct FoldedSection: View {
    let section: DaySection
    let count: Int
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 8) {
                Color.clear.frame(width: 44 + 8 + 16)
                HStack(spacing: 8) {
                    Image(systemName: section.symbol)
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(section.tone.deep)
                        .frame(width: 24, height: 24)
                        .background(section.tone.fill, in: .circle)
                    Text(section.title)
                        .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                        .foregroundStyle(Color.ink)
                    Text(String(localized: "· all \(count) done"))
                        .font(.allo(size: 14, weight: .bold, relativeTo: .subheadline))
                        .foregroundStyle(Color.inkSecondary)
                    Spacer(minLength: 4)
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.positive)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(Color.inkTertiary)
                }
                .padding(.horizontal, 12)
                .frame(height: 44)
                .background(Color.surface, in: .capsule)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(String(localized: "\(section.title), all \(count) done"))
        .accessibilityHint(String(localized: "Shows them"))
    }
}

/// One task on the timeline: its time, a dot on the rail, and its card.
struct TimelineRow<Card: View>: View {
    let time: Date?
    let done: Bool
    var isNext = false
    @ViewBuilder var card: Card

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .trailing, spacing: 0) {
                if let time {
                    Text(time.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute()))
                        .font(.allo(size: 13, weight: .heavy, relativeTo: .footnote).monospacedDigit())
                    Text(time.formatted(.dateTime.hour(.defaultDigits(amPM: .abbreviated))).filter { $0.isLetter })
                        .font(.allo(size: 9, weight: .heavy, relativeTo: .caption2))
                        .opacity(0.7)
                }
            }
            .foregroundStyle(done ? Color.inkTertiary : (isNext ? Color.ink : Color.inkSecondary))
            .frame(width: 44, alignment: .trailing)
            .padding(.top, 15)
            Rail(done: done, tone: isNext ? .yellow : nil)
            card
                .overlay(alignment: .topTrailing) {
                    if isNext && !done {
                        Text(String(localized: "Next"))
                            .font(.allo(size: 12, weight: .heavy, relativeTo: .caption2))
                            .foregroundStyle(StickerTone.yellow.deep)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(StickerTone.yellow.fill, in: .capsule)
                            .offset(x: -14, y: -9)
                    }
                }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Where you are in the day.
struct NowMarker: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            HStack(spacing: 8) {
                Text(context.date.formatted(date: .omitted, time: .shortened))
                    .font(.allo(size: 11, weight: .heavy, relativeTo: .caption2).monospacedDigit())
                    .foregroundStyle(Color.ember)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(width: 44, alignment: .trailing)
                Circle()
                    .fill(StickerTone.orange.fill)
                    .frame(width: 12, height: 12)
                    .frame(width: 16)
                Text(String(localized: "Now"))
                    .font(.allo(size: 13, weight: .heavy, relativeTo: .caption))
                    .foregroundStyle(Color.navy)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(StickerTone.orange.fill, in: .capsule)
                Capsule().fill(StickerTone.orange.fill)
                    .frame(height: 3)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "Now"))
    }
}
