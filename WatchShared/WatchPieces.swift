import SwiftUI

// The Watch's small shared pieces, in the iPhone's poster style.

/// A headline of set lines, sitting closer together than text lines do.
struct PosterLines: View {
    let text: String
    let size: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: size * -0.16) {
            ForEach(Array(text.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                Text(line)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
            }
        }
        .font(.sova(size, .heavy, relativeTo: .largeTitle).monospacedDigit())
        .tracking(size * -0.045)
    }
}

/// The owl on a disc, to stand half behind the edge of a colored block.
struct PeekingWatchOwl: View {
    let tone: WatchTone
    var happy = false
    /// The drawing's box; the owl itself is about 70% of it wide.
    var size: CGFloat

    var body: some View {
        LiveWatchOwl(happy: happy)
            .frame(width: size, height: size)
            .background {
                // Deeper on yellow, so the owl never melts into it.
                Circle()
                    .fill(tone == .yellow ? Color(watchHex: 0xE29A00) : tone.lighter)
                    .frame(width: size * 0.98, height: size * 0.98)
                    .offset(y: size * 0.04)
            }
            .accessibilityHidden(true)
    }
}

/// A round check: a ring, then a filled disc with a tick.
struct WatchCheck: View {
    let done: Bool
    let ink: Color
    /// The tick's color on the filled disc.
    let mark: Color
    var size: CGFloat = 20

    var body: some View {
        ZStack {
            if done {
                Circle().fill(ink)
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.48, weight: .black))
                    .foregroundStyle(mark)
            } else {
                Circle().strokeBorder(ink, lineWidth: 2)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// A small press for anything tappable.
struct WatchPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.65), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == WatchPressStyle {
    static var press: WatchPressStyle { WatchPressStyle() }
}
