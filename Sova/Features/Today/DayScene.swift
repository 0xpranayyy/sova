import SwiftUI

/// The little flat scene behind Today's hero: two soft hills in the card's
/// own tints, and the sky for the part of the day. A rising sun at dawn,
/// a full sun in the morning, a cloud and a high sun in the afternoon, a
/// setting sun in the evening, and the moon with sparkles at night.
/// Sparkles stay on the right, away from the text.
struct DayScene: View {
    let part: DayPart
    let harmony: Harmony

    private static let yellow = StickerTone.yellow.fill

    var body: some View {
        Canvas { context, size in
            drawSky(in: context, size)
            context.hills(size, harmony)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawSky(in context: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height
        switch part {
        case .dawn:
            context.disc(CGPoint(x: w * 0.67, y: h - 52), 64, Self.yellow.opacity(0.25))
            context.disc(CGPoint(x: w * 0.67, y: h - 52), 50, Self.yellow)
        case .morning:
            context.disc(CGPoint(x: w * 0.64, y: h * 0.42), 64, Color.white.opacity(0.28))
            context.disc(CGPoint(x: w * 0.64, y: h * 0.42), 40, Self.yellow)
            context.sparkle(CGPoint(x: w * 0.88, y: 40), 13, .white)
        case .afternoon:
            context.disc(CGPoint(x: w * 0.85, y: 46), 26, Self.yellow)
            context.cloud(CGPoint(x: w * 0.67, y: 80))
        case .evening:
            context.disc(CGPoint(x: w * 0.69, y: h - 70), 58, StickerTone.orange.fill.opacity(0.3))
            context.disc(CGPoint(x: w * 0.69, y: h - 70), 44, Self.yellow)
            context.sparkle(CGPoint(x: w * 0.9, y: 36), 11, .white)
        case .night:
            // A crescent: the moon, with a circle of sky bitten out of it.
            context.disc(CGPoint(x: w * 0.74, y: 64), 34, Self.yellow)
            context.disc(CGPoint(x: w * 0.79, y: 54), 30, harmony.bg)
            context.sparkle(CGPoint(x: w * 0.61, y: 34), 12, Self.yellow)
            context.sparkle(CGPoint(x: w * 0.92, y: 116), 9, .white)
            context.sparkle(CGPoint(x: w * 0.65, y: 108), 7, StickerTone.pink.fill)
            context.sparkle(CGPoint(x: w * 0.94, y: 28), 7, StickerTone.mint.fill)
        }
    }
}

/// "3 of 8 done" as eight rounded segments.
struct SegmentBar: View {
    let done: Int
    let total: Int
    let fill: Color
    let empty: Color

    var body: some View {
        let count: Int = max(min(total, 12), 1)
        let lit: Int = total <= 12 ? done : Int((Double(done) / Double(max(total, 1)) * 12).rounded())
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index < lit ? fill : empty)
                    .frame(height: 8)
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.75), value: lit)
    }
}

/// The streak as a small white sticker: "🔥 12".
struct StreakSticker: View {
    let streak: Int

    var body: some View {
        Text("🔥 \(streak)")
            .font(.allo(size: 13, weight: .heavy, relativeTo: .footnote).monospacedDigit())
            .foregroundStyle(StickerTone.indigo.fill)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Color.white, in: .capsule)
            .rotationEffect(.degrees(-5))
            .shadow(color: Color(hex: 0x120840).opacity(0.18), radius: 4, y: 2)
            .contentTransition(.numericText())
    }
}
