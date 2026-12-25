import SwiftUI

/// One part of the day: its name, how much is kept, and its rituals as cards.
struct PeriodBand: View {
    let period: DayPeriod
    let items: [Routine]
    var isNow = false
    let onOpen: (Routine) -> Void

    var body: some View {
        let done: Int = items.filter { $0.isDone(on: .now) }.count
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                Text(period.name)
                    .font(.hero(24, weight: .heavy))
                    .tracking(-0.9)
                    .accessibilityAddTraits(.isHeader)
                if isNow {
                    Text(String(localized: "Now"))
                        .font(.allo(size: 13, weight: .heavy, relativeTo: .caption))
                        .foregroundStyle(Color.navy)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(StickerTone.yellow.fill, in: .capsule)
                }
                Spacer()
                Text(done == items.count ? String(localized: "All kept") : String(localized: "\(done) of \(items.count)"))
                    .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline).monospacedDigit())
                    .foregroundStyle(done == items.count ? Color.positive : Color.inkSecondary)
                    .contentTransition(.numericText())
            }
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 4)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(items) { routine in
                    RitualCard(routine: routine, width: nil) { onOpen(routine) }
                }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.75), value: done)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(period.name)
    }
}
