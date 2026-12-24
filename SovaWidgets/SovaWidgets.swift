import WidgetKit
import SwiftUI

@main
struct SovaWidgetsBundle: WidgetBundle {
    init() { Allo.register() }

    var body: some Widget {
        TodayWidget()
        DayWidget()
        RitualsWidget()
        NewTaskControl()
    }
}

// MARK: - Today (small, medium, Lock Screen)

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SovaToday", provider: DayProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName("Today")
        .description("What's left today, with the owl.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        // The posters run to the edge.
        .contentMarginsDisabled()
    }
}

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DayEntry

    var body: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline:
            Label(entry.allDone ? String(localized: "Whole day done")
                  : entry.total == 0 ? String(localized: "A clear day")
                  : String(localized: "\(entry.done) of \(entry.total) done today"),
                  systemImage: entry.allDone ? "checkmark.seal.fill" : "circle.dashed")
                .containerBackground(for: .widget) { Color.clear }
        case .systemMedium: medium
        default: small
        }
    }

    private var harmony: Harmony { entry.part.harmony }

    // MARK: Small: what's left, and the owl over the edge

    private var small: some View {
        GeometryReader { geo in
            let w: CGFloat = geo.size.width, h: CGFloat = geo.size.height
            ZStack(alignment: .topLeading) {
                PeekingThing(item: entry.allDone ? nil : entry.agenda(1).first, poster: entry.part.tone, width: w * 0.27)
                    .position(x: w * 0.23, y: h * 0.96)
                PeekingOwl(size: w * 0.6, happy: entry.allDone, harmony: harmony)
                    .position(x: w * 0.68, y: h * 0.88)
                VStack(alignment: .leading, spacing: 1) {
                    PosterText(text: entry.progressText, size: 13, harmony: harmony, heavy: false)
                    PosterText(text: entry.shortHeadline, size: w * 0.23, harmony: harmony)
                }
                .padding(.leading, 16)
                .padding(.top, 13)
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .containerBackground(for: .widget) { harmony.bg }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "Today: \(entry.done) of \(entry.total) done"))
    }

    // MARK: Medium: the same poster, with what's next on a sheet beside it

    private var medium: some View {
        GeometryReader { geo in
            let w: CGFloat = geo.size.width, h: CGFloat = geo.size.height
            let side: CGFloat = w * 0.39
            let items = entry.agenda(3)
            ZStack(alignment: .topLeading) {
                PeekingOwl(size: side * 0.72, happy: entry.allDone, harmony: harmony)
                    .position(x: side * 0.56, y: h * 0.9)
                VStack(alignment: .leading, spacing: 1) {
                    PosterText(text: entry.progressText, size: 13, harmony: harmony, heavy: false)
                    PosterText(text: entry.shortHeadline, size: 34, harmony: harmony)
                }
                .padding(.leading, 16)
                .padding(.top, 13)
                .frame(width: side + 8, alignment: .leading)
                VStack(alignment: .leading, spacing: 5) {
                    if items.isEmpty {
                        QuietNote(allDone: entry.allDone)
                    } else {
                        ForEach(items) { AgendaLine(item: $0, height: min(40, (h - 34) / 3)) }
                    }
                }
                .padding(.horizontal, 11)
                .frame(width: w - side, height: h)
                .background {
                    WidgetSheet(shape: UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 28, style: .continuous))
                }
                .offset(x: side)
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .containerBackground(for: .widget) { harmony.bg }
    }

    // MARK: Lock Screen

    private var circular: some View {
        Gauge(value: entry.progress) {
            Image(systemName: "checkmark")
        } currentValueLabel: {
            Text(entry.allDone ? "✓" : "\(entry.done)")
                .font(.allo(size: 16, weight: .heavy))
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
        .containerBackground(for: .widget) { AccessoryWidgetBackground() }
    }

    private var rectangular: some View {
        HStack(spacing: 8) {
            Gauge(value: entry.progress) { EmptyView() }
                .gaugeStyle(.accessoryCircularCapacity)
                .scaleEffect(0.72)
                .frame(width: 40, height: 40)
                .widgetAccentable()
            VStack(alignment: .leading, spacing: 0) {
                Text(entry.allDone ? String(localized: "All done") : String(localized: "Up next"))
                    .font(.allo(size: 12, weight: .semibold))
                    .widgetAccentable()
                Text(entry.allDone ? String(localized: "Enjoy your evening") : (entry.next?.title ?? String(localized: "A clear day")))
                    .font(.allo(size: 15, weight: .heavy))
                    .lineLimit(1)
                Text(lockSubtitle)
                    .font(.allo(size: 12, weight: .semibold).monospacedDigit())
                    .opacity(0.75)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .containerBackground(for: .widget) { Color.clear }
    }

    private var lockSubtitle: String {
        if entry.total == 0 { return String(localized: "Nothing planned") }
        if let time = entry.next?.time, !entry.allDone {
            return time.formatted(date: .omitted, time: .shortened) + " · " + String(localized: "\(entry.done) of \(entry.total)")
        }
        return String(localized: "\(entry.done) of \(entry.total) done")
    }
}

/// What the list says when there's nothing in it.
struct QuietNote: View {
    let allDone: Bool

    var body: some View {
        Text(allDone ? String(localized: "Everything's done. Go enjoy your day.")
                     : String(localized: "Nothing to do. Add a task in Sova."))
            .font(.allo(size: 16, weight: .heavy))
            .tracking(-0.4)
            .foregroundStyle(Color.ink)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 6)
    }
}

// MARK: - My Day (large): the whole day on one widget

struct DayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SovaDay", provider: DayProvider()) { entry in
            DayWidgetView(entry: entry)
        }
        .configurationDisplayName("My Day")
        .description("Your whole day: the owl, your week, what's next and your rituals. Tick things off right here.")
        .supportedFamilies([.systemLarge])
        .contentMarginsDisabled()
    }
}

struct DayWidgetView: View {
    let entry: DayEntry

    var body: some View {
        let harmony = entry.part.harmony
        let rituals = Array(entry.rituals.prefix(4))
        // Rituals have their own row, so the list is tasks alone.
        let items = entry.agenda(3, withRituals: false)
        GeometryReader { geo in
            let w: CGFloat = geo.size.width, h: CGFloat = geo.size.height
            let edge: CGFloat = h * 0.4
            ZStack(alignment: .topLeading) {
                PeekingThing(item: entry.allDone ? nil : entry.agenda(1).first, poster: entry.part.tone, width: 62)
                    .position(x: w * 0.55, y: edge - 14)
                PeekingOwl(size: 122, happy: entry.allDone, harmony: harmony)
                    .position(x: w * 0.8, y: edge - 24)
                VStack(alignment: .leading, spacing: 2) {
                    PosterText(text: entry.date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)),
                               size: 13, harmony: harmony, heavy: false)
                    PosterText(text: entry.greeting + "\n" + entry.headline, size: 29, harmony: harmony)
                    WeekDots(week: entry.week, harmony: harmony, end: entry.date)
                        .padding(.top, 8)
                }
                .padding(.horizontal, 18)
                .padding(.top, 15)
                VStack(spacing: 7) {
                    if items.isEmpty {
                        QuietNote(allDone: entry.allDone).frame(maxHeight: .infinity)
                    } else {
                        ForEach(items) { AgendaLine(item: $0, height: 36) }
                    }
                    if rituals.isEmpty {
                        Spacer(minLength: 0)
                    } else {
                        HStack(spacing: 7) {
                            ForEach(rituals) { RitualTile(item: $0, symbolSize: 24, nameSize: 12, nameHeight: 27) }
                        }
                        .frame(maxHeight: 88)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                    }
                }
                .padding(.horizontal, 13)
                .padding(.top, 14)
                .padding(.bottom, 13)
                .frame(width: w, height: h - edge)
                .background {
                    WidgetSheet(shape: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous))
                }
                .offset(y: edge)
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .containerBackground(for: .widget) { harmony.bg }
    }
}

// MARK: - Rituals (interactive)

struct RitualsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SovaRituals", provider: DayProvider()) { entry in
            RitualsWidgetView(entry: entry)
        }
        .configurationDisplayName("Rituals")
        .description("Tick off today's rituals right from your Home Screen.")
        .supportedFamilies([.systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct RitualsWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DayEntry

    private var isLarge: Bool { family == .systemLarge }

    /// White text on the navy panel rituals have on Today.
    private var harmony: Harmony {
        Harmony(bg: .panel, top: .panel, pill: Harmony.night.pill, soft: .panel, ink: .white, mute: Color.white.opacity(0.8),
                accent: StickerTone.yellow.fill, isDark: true)
    }

    var body: some View {
        let items = Array(entry.rituals.prefix(isLarge ? 9 : 4))
        let allDone: Bool = !items.isEmpty && entry.ritualsDone == entry.rituals.count
        let columns: Int = !isLarge ? max(items.count, 1) : items.count <= 4 ? 2 : 3
        let rows: Int = max(1, (items.count + columns - 1) / columns)
        GeometryReader { geo in
            let w: CGFloat = geo.size.width, h: CGFloat = geo.size.height
            let header: CGFloat = isLarge ? 104 : 58
            ZStack(alignment: .topLeading) {
                PeekingOwl(size: isLarge ? 104 : 66, happy: allDone, harmony: harmony, disc: false)
                    .position(x: w - (isLarge ? 74 : 52), y: header - (isLarge ? 26 : 14))
                VStack(alignment: .leading, spacing: 0) {
                    if isLarge {
                        PosterText(text: entry.streak > 1 ? String(localized: "\(entry.streak)-day streak") : String(localized: "Rituals"),
                                   size: 14, harmony: harmony, heavy: false)
                    }
                    PosterText(text: headline(items: items, allDone: allDone), size: isLarge ? 40 : 27, harmony: harmony)
                }
                .padding(.leading, isLarge ? 20 : 17)
                .padding(.top, isLarge ? 20 : 14)
                .padding(.trailing, isLarge ? 130 : 96)
                if items.isEmpty {
                    PosterText(text: String(localized: "A rest day.\nThe owl approves."), size: 16, harmony: harmony, heavy: false)
                        .padding(.horizontal, 18)
                        .frame(width: w, height: h - header, alignment: .leading)
                        .offset(y: header)
                } else {
                    Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                        ForEach(0..<rows, id: \.self) { row in
                            GridRow {
                                ForEach(0..<columns, id: \.self) { column in
                                    let index: Int = row * columns + column
                                    if index < items.count {
                                        RitualTile(item: items[index], symbolSize: isLarge ? 34 : 28,
                                                   nameSize: isLarge ? 14 : 13, nameHeight: isLarge ? 36 : 31)
                                    } else {
                                        Color.clear
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
                    .frame(width: w, height: h - header)
                    .offset(y: header)
                }
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .containerBackground(for: .widget) { Color.panel }
    }

    private func headline(items: [RitualItem], allDone: Bool) -> String {
        if items.isEmpty { return String(localized: "None today.") }
        if allDone { return String(localized: "All kept.") }
        return String(localized: "\(entry.rituals.count - entry.ritualsDone) left.")
    }
}

// MARK: - Previews

#Preview("Today small", as: .systemSmall) {
    TodayWidget()
} timeline: {
    DayEntry.placeholder
}

#Preview("Today medium", as: .systemMedium) {
    TodayWidget()
} timeline: {
    DayEntry.placeholder
}

#Preview("My Day", as: .systemLarge) {
    DayWidget()
} timeline: {
    DayEntry.placeholder
}

#Preview("Rituals medium", as: .systemMedium) {
    RitualsWidget()
} timeline: {
    DayEntry.placeholder
}

#Preview("Rituals large", as: .systemLarge) {
    RitualsWidget()
} timeline: {
    DayEntry.placeholder
}

#Preview("Lock Screen", as: .accessoryRectangular) {
    TodayWidget()
} timeline: {
    DayEntry.placeholder
}
