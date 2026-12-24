import SwiftUI

/// Everything for today is done: the owl comes up from behind the sheet to
/// say so.
struct DayDoneView: View {
    let day: WatchDay
    let onClose: () -> Void
    @State private var up = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 1) {
                PosterLines(text: String(localized: "All done."), size: 34)
                    .foregroundStyle(.white)
                Text(summary)
                    .font(.sova(14, .semibold, relativeTo: .footnote))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            Color.clear
                .overlay(alignment: .top) {
                    LiveWatchOwl(happy: true)
                        .frame(width: 124, height: 124)
                        .offset(y: up || reduceMotion ? 6 : 120)
                }
                .clipped()

            Button(action: onClose) {
                Text("Nice!")
                    .font(.sova(17, .heavy, relativeTo: .headline))
                    .foregroundStyle(WatchPalette.navy)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(.white, in: .capsule)
            }
            .buttonStyle(.press)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(WatchPalette.navy, in: UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26, style: .continuous))
        }
        .background(WatchPalette.violet)
        .background { WatchPalette.violet.ignoresSafeArea(edges: .top) }
        .background { WatchPalette.navy.ignoresSafeArea() }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.62).delay(0.2)) { up = true }
        }
    }

    private var summary: String {
        var parts: [String] = []
        let tasks = day.tasks.filter(\.done).count
        let rituals = day.rituals.filter(\.done).count
        if tasks > 0 { parts.append(tasks == 1 ? String(localized: "1 task") : String(localized: "\(tasks) tasks")) }
        if rituals > 0 { parts.append(rituals == 1 ? String(localized: "1 ritual") : String(localized: "\(rituals) rituals")) }
        if day.streak > 1 { parts.append(String(localized: "\(day.streak)-day streak")) }
        return parts.joined(separator: " · ")
    }
}
