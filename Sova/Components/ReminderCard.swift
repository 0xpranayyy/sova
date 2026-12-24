import SwiftUI

/// A reminder as its own card: a switch, and the time once it's on.
struct ReminderCard: View {
    let title: String
    let symbol: String
    let tone: StickerTone
    @Binding var isOn: Bool
    @Binding var time: Date

    var body: some View {
        VStack(spacing: 0) {
            Toggle(isOn: $isOn.animation(.spring(response: 0.4, dampingFraction: 0.85))) {
                HStack(spacing: 12) {
                    CardIcon(symbol: symbol, tone: tone, active: isOn)
                    Text(title)
                        .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                        .tracking(-0.4)
                        .foregroundStyle(Color.ink)
                }
            }
            .tint(StickerTone.mint.fill)
            if isOn {
                DatePicker(selection: $time, displayedComponents: .hourAndMinute) {
                    Text("Time")
                        .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Color.inkSecondary)
                }
                .padding(.leading, 54)
                .padding(.top, 8)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .cardBackground()
    }
}

/// The colored square a row or card leads with; grey while it's off.
struct CardIcon: View {
    let symbol: String
    let tone: StickerTone
    var active = true

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(active ? tone.deep : Color.inkTertiary)
            .frame(width: 42, height: 42)
            .background(active ? tone.fill : Color.well, in: .rect(cornerRadius: 14, style: .continuous))
            .accessibilityHidden(true)
    }
}
