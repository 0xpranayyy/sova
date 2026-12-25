import SwiftUI

/// A small quiet label in sentence case ("Up next").
struct MonoCaps: View {
    let text: String
    var color: Color = .inkSecondary
    var size: CGFloat = 11

    init(_ text: String, color: Color = .inkSecondary, size: CGFloat = 11) {
        self.text = text
        self.color = color
        self.size = min(max(size, 10), 12)
    }

    var body: some View {
        Text(text)
            .font(.allo(size: size + 2.5, weight: .semibold, relativeTo: .footnote))
            .foregroundStyle(color)
    }
}

/// A section heading in a quiet size.
struct SectionLabel: View {
    let title: String
    var trailing: String? = nil
    var color: Color = .inkSecondary

    init(_ title: String, trailing: String? = nil, color: Color = .inkSecondary) {
        self.title = title
        self.trailing = trailing
        self.color = color
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            MonoCaps(title, color: color)
            Spacer()
            if let trailing {
                MonoCaps(trailing, color: .inkTertiary)
                    .contentTransition(.numericText())
            }
        }
        .padding(.horizontal, 4)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A round button in a top row: navy on the bright posters, white on the deep
/// ones, and whichever reads on the page when `inverted` is left out.
struct CircleAction: View {
    let symbol: String
    let label: String
    var inverted: Bool? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(inverted.map { $0 ? Color.navy : Color.white } ?? Color.inkInverse)
                .frame(width: 44, height: 44)
                .background(inverted.map { $0 ? Color.white : Color.navy } ?? Color.ink, in: .circle)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(label)
    }
}

/// A section title: big, heavy and close-set, with a plain count beside it.
struct SectionCaps: View {
    let title: String
    var count: String? = nil
    var color: Color = .ink

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.hero(24, weight: .heavy))
                .tracking(-0.9)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            if let count {
                Text(count)
                    .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline).monospacedDigit())
                    .foregroundStyle(color.opacity(0.7))
                    .contentTransition(.numericText())
            }
        }
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The owl on the poster saying something: a navy bubble whose tail points
/// up at it.
struct OwlSays: View {
    let line: String

    var body: some View {
        Text(line)
            .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(.opacity)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.panel, in: .rect(cornerRadius: 24, style: .continuous))
            .background(alignment: .topTrailing) {
                BubbleTail().fill(Color.panel).frame(width: 26, height: 20).offset(x: -96, y: -13)
            }
            .accessibilityElement(children: .combine)
    }
}

/// A speech bubble's tail, leaning toward whoever is talking.
private struct BubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - 3, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
