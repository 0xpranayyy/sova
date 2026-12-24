import SwiftUI

/// An SF Symbol on a small rounded square. Neutral by default; lights up
/// with the accent when `active`.
struct IconTile: View {
    let symbol: String
    var accent: Accent = .graphite
    var size: CGFloat = 38
    var filled = false
    var active = false

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.5, weight: .regular))
            .foregroundStyle(filled ? Color.inkInverse : Color.ink)
            .frame(width: size, height: size)
            .background(filled ? Color.night : Color.clear,
                        in: .rect(cornerRadius: size * 0.29, style: .continuous))
            .opacity(active || filled ? 1 : 0.85)
            .accessibilityHidden(true)
    }
}

/// Metadata as plain text, joined with a middle dot.
struct MetaLine: View {
    struct Part {
        var text: String
        var color: Color = .inkTertiary
    }

    var parts: [Part]

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
                if index > 0 { Text("·").foregroundStyle(Color.inkTertiary) }
                Text(part.text).foregroundStyle(part.color)
            }
        }
        .font(.allo(.footnote))
        .lineLimit(1)
    }
}

/// Rows on one card, with hairlines between them.
struct GroupedList<Item: Identifiable, Row: View>: View {
    let items: [Item]
    var inset: CGFloat = 60
    @ViewBuilder var row: (Item) -> Row

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                row(item)
                if index < items.count - 1 {
                    Rectangle().fill(Color.hairline).frame(height: 1).padding(.leading, inset)
                }
            }
        }
        .surface(cornerRadius: 20, padding: 0)
    }
}

struct EmptyState: View {
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            OwlMark(size: 44, blinks: true)
                .padding(.bottom, 8)
            Text(title)
                .font(.allo(.title2, .bold))
                .foregroundStyle(Color.ink)
            Text(message)
                .font(.allo(.subheadline))
                .foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.inkCompact)
                    .padding(.top, 10)
            }
        }
        .surface(cornerRadius: 24, padding: 22)
    }
}
