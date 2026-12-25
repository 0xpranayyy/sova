import SwiftUI

/// The sky behind Today's owl: a pale sun coming up at dawn, clouds by day, a
/// low sun at dusk, and the moon with sparkles at night. Flat shapes only.
struct DayScene: View {
    let part: DayPart
    /// Where the sheet's edge cuts the picture.
    let edge: CGFloat

    var body: some View {
        Canvas { context, size in draw(in: context, size) }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func draw(in context: GraphicsContext, _ size: CGSize) {
        let w = size.width
        switch part {
        case .dawn:
            context.disc(CGPoint(x: w * 0.72, y: edge - 14), 122, .white)
        case .morning, .afternoon:
            context.cloud(CGPoint(x: w * 0.93, y: edge - 128), scale: 0.95)
            context.cloud(CGPoint(x: w * 0.44, y: edge - 62), scale: 0.7)
        case .evening:
            context.disc(CGPoint(x: w * 0.72, y: edge - 14), 122, part.harmony.pill)
        case .night:
            // A crescent: the moon, with a circle of sky bitten out of it.
            context.disc(CGPoint(x: w * 0.44, y: edge - 74), 24, .white)
            context.disc(CGPoint(x: w * 0.47, y: edge - 82), 21, part.harmony.bg)
            context.sparkle(CGPoint(x: w * 0.93, y: edge - 122), 11, StickerTone.yellow.fill)
            context.sparkle(CGPoint(x: w * 0.66, y: edge - 118), 7, .white)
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
