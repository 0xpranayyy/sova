import SwiftUI

/// One plan on the paywall: its name, the price in big letters and a short
/// line. The picked plan is yellow, the others white.
struct PlanCard: View {
    let title: String
    let detail: String
    let price: String
    let per: String
    /// Short extras after the name, like "7 days free".
    var notes: [String] = []
    /// Alone in its row, with room for a bigger price.
    var wide = false
    let selected: Bool
    let action: () -> Void

    private var ink: Color { selected ? .navy : .ink }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                        .tracking(-0.4)
                        .padding(.trailing, 4)
                    ForEach(notes, id: \.self, content: note)
                    Spacer(minLength: 0)
                    check
                }
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(price)
                        .font(.hero(wide ? 40 : 28, weight: .heavy).monospacedDigit())
                        .tracking(wide ? -1.8 : -1.2)
                    Text(per)
                        .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                        .opacity(0.75)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                Text(detail)
                    .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                    .opacity(0.75)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .foregroundStyle(ink)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(selected ? StickerTone.yellow.fill : Color.surface,
                        in: .rect(cornerRadius: Radius.card, style: .continuous))
            .contentShape(.rect(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.allo(size: 13, weight: .heavy, relativeTo: .footnote))
            .foregroundStyle(selected ? Color.white : Color.navy)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(selected ? Color.navy : StickerTone.mint.fill, in: .capsule)
    }

    private var check: some View {
        ZStack {
            if selected {
                Circle().fill(Color.navy)
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(StickerTone.yellow.fill)
            } else {
                Circle().strokeBorder(Color.ink.opacity(0.25), lineWidth: 2.5)
            }
        }
        .frame(width: 24, height: 24)
    }

    /// A grey stand-in while the App Store answers.
    static func placeholder(wide: Bool) -> some View {
        PlanCard(title: "Yearly", detail: "Loading the price", price: "$00.00", per: "a year",
                 wide: wide, selected: false) {}
            .redacted(reason: .placeholder)
            .disabled(true)
    }
}
