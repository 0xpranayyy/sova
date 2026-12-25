import SwiftUI

/// Where the ring wave lands when the whole day is done: a violet poster,
/// the owl standing tall behind the sheet, and the day's numbers on it.
///
/// The wave keeps hidden copies of this view mounted, so it plays no sound,
/// no haptic and no entrance of its own; the wave is the entrance.
struct DayCompleteView: View {
    let summary: DaySummary
    var onClose: () -> Void

    @AppStorage("userName") private var userName = ""
    @Environment(WaveDirector.self) private var waves

    private let harmony = Harmony.violet

    private var farewell: String {
        let name = userName.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? String(localized: "See you tomorrow.") : String(localized: "See you tomorrow, \(name).")
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                HeadlineLines(text: String(localized: "All\ndone."), size: 92)
                    .foregroundStyle(harmony.ink)
                Text(farewell)
                    .font(.allo(size: 19, weight: .semibold, relativeTo: .title3))
                    .foregroundStyle(harmony.mute)
                    .lineLimit(2)
            }
            .padding(.horizontal, 24)
            // The wave's stage passes no safe area down.
            .padding(.top, max(waves.insets.top, 20) + 18)
            .frame(maxWidth: 560, alignment: .leading)
            owl
            sheet
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(harmony.bg)
        .ignoresSafeArea()
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    /// The owl in front of a flat disc, with what you finished on both sides.
    private var owl: some View {
        GeometryReader { geo in
            let width = geo.size.width, height = geo.size.height
            let side: CGFloat = min(width * 0.48, height * 0.84, 250)
            let card = side * 0.42
            ZStack {
                Circle().fill(harmony.pill)
                    .frame(width: side * 1.7, height: side * 1.7)
                    .position(x: width / 2, y: height)
                if summary.tasks > 0 {
                    Thing(width: card)
                        .rotationEffect(.degrees(-9))
                        .position(x: width / 2 - side * 0.74, y: height - card * 0.42)
                }
                if summary.rituals > 0 {
                    Thing(symbol: "checkmark", tone: .mint, width: card)
                        .rotationEffect(.degrees(8))
                        .position(x: width / 2 + side * 0.74, y: height - card * 0.42)
                }
                OwlMark(size: side, happy: true, reactsToTap: false)
                    .position(x: width / 2, y: height - side * 0.4)
            }
        }
        .frame(minHeight: 110, maxHeight: .infinity)
        .clipped()
        .accessibilityHidden(true)
    }

    private var sheet: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                if summary.tasks > 0 {
                    stat(summary.tasks, summary.tasks == 1 ? String(localized: "task done") : String(localized: "tasks done"), .yellow)
                }
                if summary.rituals > 0 {
                    stat(summary.rituals, summary.rituals == 1 ? String(localized: "ritual kept") : String(localized: "rituals kept"), .mint)
                }
                if summary.streak > 1 {
                    stat(summary.streak, String(localized: "days in a row"), .pink)
                }
            }
            Button(action: onClose) { Text("Nice!") }
                .buttonStyle(.big(.indigo))
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, max(waves.insets.bottom, 16) + 4)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background(Color.canvas, in: UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet,
                                                           style: .continuous))
    }

    private func stat(_ number: Int, _ label: String, _ tone: StickerTone) -> some View {
        VStack(alignment: .leading, spacing: -2) {
            Text(number, format: .number)
                .font(.hero(46, weight: .heavy))
                .tracking(-2)
            Text(label)
                .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                .tracking(-0.3)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .foregroundStyle(tone.deep)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tone.fill, in: .rect(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    DayCompleteView(summary: DaySummary(tasks: 4, rituals: 3, streak: 6)) {}
        .environment(WaveDirector())
}
