import SwiftUI

/// A counted ritual, like 8 glasses of water: a block in its color that
/// fills up. Turn the Digital Crown or tap +1 to log one more.
struct RitualDetail: View {
    let ritualID: String
    @Environment(WatchStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var crown: Double = 0

    private var ritual: WatchRitual? { store.day.rituals.first { $0.id == ritualID } }

    var body: some View {
        if let ritual {
            VStack(spacing: 6) {
                block(ritual)
                Button {
                    store.tapRitual(ritual.id)
                    crown = Double(ritual.done ? 0 : ritual.tally + 1)
                } label: {
                    Text(ritual.done ? String(localized: "Start over") : "+1")
                        .font(.sova(18, .heavy, relativeTo: .headline))
                        .foregroundStyle(ritual.done ? .white : WatchPalette.navy)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(ritual.done ? WatchPalette.surface : .white, in: .capsule)
                }
                .buttonStyle(.press)
                .accessibilityLabel(ritual.done ? Text("Start over") : Text("Add one"))
            }
            .navigationTitle(ritual.title)
            .focusable()
            .digitalCrownRotation($crown, from: 0, through: Double(ritual.target), by: 1,
                                  sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
            .onAppear { crown = Double(ritual.tally) }
            .onChange(of: crown) { _, value in
                // Turning forward logs one more each notch; turning back does
                // nothing (only the iPhone takes taps away).
                let wanted = Int(value.rounded())
                guard let current = self.ritual, !current.done, wanted > current.tally else {
                    if let current = self.ritual { crown = Double(current.tally) }
                    return
                }
                store.tapRitual(current.id)
            }
        } else {
            Text("This ritual isn't on today anymore.")
                .font(.sova(15, .bold))
                .multilineTextAlignment(.center)
        }
    }

    private func block(_ ritual: WatchRitual) -> some View {
        let tone = WatchTone(name: ritual.tone)
        let level = min(1, Double(ritual.tally) / Double(max(ritual.target, 1)))
        return ZStack(alignment: .topLeading) {
            tone.lighter
            GeometryReader { geo in
                tone.fill
                    .frame(height: geo.size.height * level)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            VStack(alignment: .leading, spacing: -4) {
                Text("\(ritual.tally)")
                    .font(.sova(60, .heavy, relativeTo: .largeTitle).monospacedDigit())
                    .tracking(-2.7)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                Text(ritual.done ? String(localized: "All \(ritual.target). Done!") : String(localized: "of \(ritual.target)"))
                    .font(.sova(16, .heavy, relativeTo: .headline))
            }
            .foregroundStyle(tone.deep)
            .padding(.leading, 14)
            .padding(.top, 4)
        }
        .overlay(alignment: .topTrailing) {
            Image(systemName: ritual.symbol)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(tone.deep)
                .padding(12)
        }
        .overlay(alignment: .bottomTrailing) {
            PeekingWatchOwl(tone: tone, happy: ritual.done, size: 84).offset(x: 2, y: 34)
        }
        .clipShape(.rect(cornerRadius: 26, style: .continuous))
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.75), value: ritual.tally)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(ritual.title): \(ritual.tally) of \(ritual.target)"))
    }
}
