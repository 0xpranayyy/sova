import WidgetKit
import SwiftUI
import AppIntents

// The pieces Sova's widgets are made of. Each widget is a little poster: one
// flat color, a big headline, and the owl and your things peeking over an
// edge, with working checks on a sheet beside or below it.
//
// iOS also draws widgets tinted or clear (every opaque shape becomes one flat
// color, so blocks turn into faint washes and the small objects step aside),
// and without their background in StandBy (so text turns light).

extension EnvironmentValues {
    /// True when the widget is drawn in its own colors.
    var widgetIsFullColor: Bool { widgetRenderingMode == .fullColor }
    /// True when the poster's color is really behind the text.
    var widgetHasPoster: Bool { widgetRenderingMode == .fullColor && showsWidgetContainerBackground }
}

/// Text on the poster: its own ink, or the system's when the color is gone.
struct PosterText: View {
    let text: String
    let size: CGFloat
    let harmony: Harmony
    var heavy = true
    @Environment(\.widgetHasPoster) private var hasPoster

    var body: some View {
        // A line each, so they can sit closer than text lines do.
        VStack(alignment: .leading, spacing: size * -0.16) {
            ForEach(Array(text.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                Text(line).lineLimit(1)
            }
        }
            .font(.allo(size: size, weight: heavy ? .heavy : .semibold).monospacedDigit())
            .tracking(heavy ? size * -0.045 : -0.1)
            .foregroundStyle(hasPoster ? (heavy ? harmony.ink : harmony.mute) : Color.primary.opacity(heavy ? 1 : 0.75))
            .minimumScaleFactor(0.7)
    }
}

/// The owl standing behind an edge, with a lighter disc behind it.
struct PeekingOwl: View {
    let size: CGFloat
    let happy: Bool
    let harmony: Harmony
    var disc = true
    @Environment(\.widgetHasPoster) private var hasPoster

    var body: some View {
        Image(happy ? "OwlHappy" : "Owl")
            .resizable()
            .widgetAccentedRenderingMode(.accentedDesaturated)
            .scaledToFit()
            .frame(width: size)
            .background {
                if hasPoster && disc {
                    Circle().fill(harmony.pill).frame(width: size * 1.3, height: size * 1.3).offset(y: size * 0.12)
                }
            }
            .accessibilityHidden(true)
    }
}

/// The next thing to do, standing beside the owl: a slip or a ritual's card.
struct PeekingThing: View {
    let item: AgendaItem?
    let poster: StickerTone
    let width: CGFloat
    @Environment(\.widgetIsFullColor) private var fullColor

    var body: some View {
        if fullColor, let item {
            Group {
                switch item {
                case .task: Thing(width: width)
                case .ritual(let ritual): Thing(symbol: ritual.symbol, tone: ritual.tone.beside(owlOn: poster), width: width)
                }
            }
            .rotationEffect(.degrees(-8))
            .accessibilityHidden(true)
        }
    }
}

/// The page's sheet, in its own color or as a faint wash when tinted.
struct WidgetSheet<S: Shape>: View {
    let shape: S
    var color: Color = .canvas
    @Environment(\.widgetIsFullColor) private var fullColor

    var body: some View {
        shape.fill(fullColor ? color : Color.primary.opacity(0.1))
    }
}

/// The last seven days, today last: a full dot for a day with every ritual
/// kept, a fainter one for some.
struct WeekDots: View {
    let week: [Double?]
    let harmony: Harmony
    /// The day the entry is for; the dots end on it.
    var end: Date = .now
    @Environment(\.widgetHasPoster) private var hasPoster

    var body: some View {
        let ink: Color = hasPoster ? harmony.ink : Color.primary
        let days: [Double?] = week.count == 7 ? week : Array(repeating: nil, count: 7)
        HStack(spacing: 7) {
            ForEach(0..<7, id: \.self) { index in
                let value: Double = days[index] ?? 0
                VStack(spacing: 3) {
                    Circle()
                        .fill(ink.opacity(value >= 1 ? 1 : value > 0 ? 0.5 : 0.18))
                        .frame(width: 11, height: 11)
                    Text(end.startOfDay.adding(days: index - 6).formatted(.dateTime.weekday(.narrow)))
                        .font(.allo(size: 10, weight: index == 6 ? .heavy : .semibold))
                        .foregroundStyle(ink.opacity(index == 6 ? 1 : 0.75))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - The list

/// A round check that fills with the item's color.
struct RoundCheck: View {
    let done: Bool
    let tone: StickerTone
    var size: CGFloat = 24
    @Environment(\.widgetIsFullColor) private var fullColor

    var body: some View {
        ZStack {
            if done {
                Circle().fill(fullColor ? tone.fill : Color.primary.opacity(0.25))
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.46, weight: .black))
                    .foregroundStyle(fullColor ? tone.deep : Color.primary)
            } else {
                Circle().strokeBorder(Color.ink, lineWidth: 2.2)
            }
        }
        .frame(width: size, height: size)
        .widgetAccentable()
    }
}

/// One thing to do, with a check that works right from the Home Screen.
struct AgendaLine: View {
    let item: AgendaItem
    var height: CGFloat = 36
    /// Its own white card, or straight on the sheet.
    var carded = true
    @Environment(\.widgetIsFullColor) private var fullColor

    var body: some View {
        Group {
            switch item {
            case .task(let task): taskLine(task)
            case .ritual(let ritual): ritualLine(ritual)
            }
        }
        .frame(height: height)
        .padding(.leading, carded ? 6 : 0)
        .padding(.trailing, carded ? 12 : 0)
        .background {
            if carded {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(fullColor ? Color.surface : Color.primary.opacity(0.08))
            }
        }
    }

    private func taskLine(_ task: TaskRowItem) -> some View {
        HStack(spacing: 6) {
            Button(intent: ToggleTaskIntent(taskID: task.id)) {
                RoundCheck(done: task.done, tone: task.tone)
                    .frame(width: 34, height: height)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.done ? String(localized: "Mark \(task.title) not done")
                                          : String(localized: "Mark \(task.title) done"))
            title(task.title, done: task.done)
            Spacer(minLength: 2)
            if task.overdue && !task.done {
                note(String(localized: "Late"), color: Color.ember)
            } else if let time = task.time, !task.done {
                note(time.formatted(date: .omitted, time: .shortened), color: Color.inkSecondary)
            }
        }
    }

    private func ritualLine(_ ritual: RitualItem) -> some View {
        HStack(spacing: 6) {
            Button(intent: ToggleRitualIntent(ritual: ritual.entity)) {
                RoundCheck(done: ritual.done, tone: ritual.tone)
                    .frame(width: 34, height: height)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(ritual.done ? String(localized: "Mark \(ritual.title) not done")
                                            : String(localized: "Mark \(ritual.title) done"))
            title(ritual.title, done: ritual.done)
            Spacer(minLength: 2)
            if ritual.target > 1 && !ritual.done {
                note("\(ritual.tally)/\(ritual.target)", color: Color.inkSecondary)
            }
        }
    }

    private func title(_ text: String, done: Bool) -> some View {
        Text(text)
            .font(.allo(size: 15, weight: .heavy))
            .tracking(-0.35)
            .strikethrough(done, color: Color.ink.opacity(0.4))
            .foregroundStyle(Color.ink.opacity(done ? 0.42 : 1))
            .lineLimit(1)
    }

    private func note(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.allo(size: 13, weight: .semibold).monospacedDigit())
            .foregroundStyle(color)
            .lineLimit(1)
            .fixedSize()
    }
}

// MARK: - Rituals

/// A ritual in two halves, like on Today: its symbol on its own color above,
/// its name below. The symbol waits half hidden and stands up once it's done.
struct RitualTile: View {
    let item: RitualItem
    var symbolSize: CGFloat = 30
    var nameSize: CGFloat = 13
    var nameHeight: CGFloat = 34
    @Environment(\.widgetIsFullColor) private var fullColor

    var body: some View {
        let ink: Color = fullColor ? item.tone.deep : Color.primary
        Button(intent: ToggleRitualIntent(ritual: item.entity)) {
            GeometryReader { geo in
                let top: CGFloat = geo.size.height - nameHeight
                ZStack(alignment: .topLeading) {
                    fullColor ? item.tone.fill : Color.primary.opacity(item.done ? 0.28 : 0.1)
                    Image(systemName: item.symbol)
                        .font(.system(size: symbolSize, weight: .bold))
                        .foregroundStyle(ink)
                        .frame(height: symbolSize * 1.2)
                        .padding(.leading, 9)
                        // Tinted widgets can't hide it behind the name.
                        .offset(y: item.done || !fullColor ? max(5, (top - symbolSize * 1.2) / 2) : top - symbolSize * 0.72)
                    check(ink)
                        .padding(7)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    Text(item.title)
                        .font(.allo(size: nameSize, weight: .heavy))
                        .tracking(-0.35)
                        .foregroundStyle(fullColor ? Color.ink : Color.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: nameHeight)
                        .background {
                            if fullColor {
                                RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.surfaceRaised)
                            }
                        }
                        .offset(y: top)
                }
            }
            .clipShape(.rect(cornerRadius: 16, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.done ? String(localized: "Mark \(item.title) not done")
                                      : String(localized: "Mark \(item.title) done"))
    }

    @ViewBuilder
    private func check(_ ink: Color) -> some View {
        if item.target > 1 && !item.done {
            // Counted ones show how far along they are; a tap adds one.
            Text("\(item.tally)/\(item.target)")
                .font(.allo(size: 13, weight: .heavy).monospacedDigit())
                .foregroundStyle(ink)
                .frame(height: 20)
                .widgetAccentable()
        } else {
            tick(ink)
        }
    }

    private func tick(_ ink: Color) -> some View {
        ZStack {
            if item.done {
                Circle().fill(fullColor ? ink : Color.primary.opacity(0.25))
                Image(systemName: "checkmark")
                    .font(.system(size: 9, weight: .black))
                    .foregroundStyle(fullColor ? item.tone.fill : Color.primary)
            } else {
                Circle().strokeBorder(ink, lineWidth: 2)
            }
        }
        .frame(width: 20, height: 20)
        .widgetAccentable()
    }
}
