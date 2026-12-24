import SwiftUI

/// One part of the day as a soft band in that hour's light, with that part's
/// rituals as tiles inside.
struct PeriodBand: View {
    let period: DayPeriod
    let items: [Routine]
    var isNow = false
    let onOpen: (Routine) -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let harmony: Harmony = period.harmony(dark: scheme == .dark)
        let done: Int = items.filter { $0.isDone(on: .now) }.count
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: period.symbol).font(.system(size: 11, weight: .heavy))
                MonoCaps(period.name, color: harmony.ink)
                if isNow {
                    Text(String(localized: "now"))
                        .font(.allo(size: 11, weight: .heavy, relativeTo: .caption2))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(harmony.isDark ? harmony.soft : Color.white, in: .capsule)
                }
                Spacer()
                if done == items.count {
                    Label(String(localized: "All kept"), systemImage: "checkmark.seal.fill")
                        .font(.allo(size: 12, weight: .heavy, relativeTo: .caption))
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Text("\(done) / \(items.count)")
                        .font(.mono(12, weight: .heavy))
                        .contentTransition(.numericText())
                }
            }
            .foregroundStyle(harmony.ink)
            .padding(.horizontal, 4)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, routine in
                    RitualCard(routine: routine, tilt: index.isMultiple(of: 2) ? -1.5 : 1.5, width: nil) {
                        onOpen(routine)
                    }
                }
            }
        }
        .padding(14)
        .background(harmony.isDark ? harmony.top : harmony.pill, in: .rect(cornerRadius: Radius.hero, style: .continuous))
        .animation(.spring(response: 0.4, dampingFraction: 0.75), value: done)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(period.name)
    }
}
