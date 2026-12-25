import SwiftUI

// Flat objects and shapes the app's posters and the widgets both draw.

// MARK: - Things

extension StickerTone {
    /// This color, or one that stands out where it wouldn't: never the owl's
    /// yellow, and never the poster's own color.
    func beside(owlOn poster: StickerTone) -> StickerTone {
        if self == .yellow { return poster == .lime ? .cyan : .lime }
        guard self == poster else { return self }
        return poster == .lilac ? .cyan : .lilac
    }
}

/// A flat little object that stands behind a panel: a task is a torn slip
/// of paper, a ritual or a goal a card with its own symbol.
struct Thing: View {
    /// The symbol on a card; nil is a slip of paper.
    var symbol: String? = nil
    var tone: StickerTone = .yellow
    var width: CGFloat = 78

    var body: some View {
        if let symbol {
            VStack(spacing: width * 0.12) {
                Image(systemName: symbol)
                    .font(.system(size: width * 0.42, weight: .bold))
                    .foregroundStyle(tone.deep)
                    .frame(height: width * 0.5)
                Capsule().fill(tone == .indigo ? Color.white : Color.white.opacity(0.9))
                    .frame(width: width * 0.56, height: width * 0.08)
            }
            .padding(.top, width * 0.16)
            .frame(width: width, height: width * 1.3, alignment: .top)
            .background(tone == .indigo ? StickerTone.lilac.lip : tone.fill,
                        in: .rect(cornerRadius: width * 0.2, style: .continuous))
        } else {
            Canvas { context, size in Self.slip(in: context, size: size) }
                .frame(width: width, height: width * 1.3)
        }
    }

    /// A white slip with a torn top, a title and a few lines.
    static func slip(in context: GraphicsContext, size: CGSize) {
        let w = size.width, h = size.height, tooth = w / 14
        var paper = Path()
        paper.move(to: CGPoint(x: 0, y: h))
        paper.addLine(to: CGPoint(x: 0, y: tooth))
        for step in 1...14 {
            paper.addLine(to: CGPoint(x: CGFloat(step) * tooth, y: step.isMultiple(of: 2) ? tooth : 0))
        }
        paper.addLine(to: CGPoint(x: w, y: h))
        paper.closeSubpath()
        context.fill(paper, with: .color(.white))

        func line(_ from: CGFloat, _ to: CGFloat, y: CGFloat, _ weight: CGFloat, _ color: Color) {
            var path = Path()
            path.move(to: CGPoint(x: w * from, y: h * y))
            path.addLine(to: CGPoint(x: w * to, y: h * y))
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: w * weight, lineCap: .round))
        }
        line(0.18, 0.62, y: 0.21, 0.085, .navy)
        for y in [0.37, 0.48, 0.59] { line(0.18, 0.58, y: y, 0.045, Color(hex: 0xB4C6DE)) }
        for y in [0.37, 0.48, 0.59] { line(0.72, 0.82, y: y, 0.045, Color(hex: 0xB4C6DE)) }
        line(0.18, 0.46, y: 0.75, 0.075, StickerTone.orange.fill)
    }
}

// MARK: - Drawing

extension GraphicsContext {
    func disc(_ center: CGPoint, _ radius: CGFloat, _ color: Color) {
        fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                    width: radius * 2, height: radius * 2)), with: .color(color))
    }

    func cloud(_ center: CGPoint, scale: CGFloat = 1, _ color: Color = .white) {
        var path = Path()
        path.addEllipse(in: CGRect(x: center.x - 34 * scale, y: center.y - 12 * scale, width: 68 * scale, height: 24 * scale))
        path.addEllipse(in: CGRect(x: center.x - 26 * scale, y: center.y - 23 * scale, width: 28 * scale, height: 28 * scale))
        path.addEllipse(in: CGRect(x: center.x - 9 * scale, y: center.y - 32 * scale, width: 36 * scale, height: 36 * scale))
        fill(path, with: .color(color))
    }

    /// Sova's four-point sparkle.
    func sparkle(_ center: CGPoint, _ r: CGFloat, _ color: Color) {
        let k = r * 0.28
        var path = Path()
        path.move(to: CGPoint(x: center.x, y: center.y - r))
        path.addCurve(to: CGPoint(x: center.x + r, y: center.y),
                      control1: CGPoint(x: center.x + k * 0.4, y: center.y - k), control2: CGPoint(x: center.x + k, y: center.y - k * 0.4))
        path.addCurve(to: CGPoint(x: center.x, y: center.y + r),
                      control1: CGPoint(x: center.x + k, y: center.y + k * 0.4), control2: CGPoint(x: center.x + k * 0.4, y: center.y + k))
        path.addCurve(to: CGPoint(x: center.x - r, y: center.y),
                      control1: CGPoint(x: center.x - k * 0.4, y: center.y + k), control2: CGPoint(x: center.x - k, y: center.y + k * 0.4))
        path.addCurve(to: CGPoint(x: center.x, y: center.y - r),
                      control1: CGPoint(x: center.x - k, y: center.y - k * 0.4), control2: CGPoint(x: center.x - k * 0.4, y: center.y - k))
        path.closeSubpath()
        fill(path, with: .color(color))
    }

    /// A pointed leaf that grows from `root` toward `angle` (radians).
    func leaf(_ root: CGPoint, length: CGFloat, angle: Double, _ color: Color) {
        let dx = CGFloat(cos(angle)), dy = CGFloat(sin(angle))
        let tip = CGPoint(x: root.x + dx * length, y: root.y + dy * length)
        let middle = CGPoint(x: root.x + dx * length * 0.45, y: root.y + dy * length * 0.45)
        let bulge = length * 0.5
        var path = Path()
        path.move(to: root)
        path.addQuadCurve(to: tip, control: CGPoint(x: middle.x - dy * bulge, y: middle.y + dx * bulge))
        path.addQuadCurve(to: root, control: CGPoint(x: middle.x + dy * bulge, y: middle.y - dx * bulge))
        path.closeSubpath()
        fill(path, with: .color(color))
    }
}
