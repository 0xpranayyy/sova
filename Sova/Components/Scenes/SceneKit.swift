import SwiftUI

// Every tab opens on a poster: one flat saturated color from the top of the
// screen, a big headline, the owl, and your own things standing behind the
// rounded sheet that slides over it. Today shows what's left today, Tasks a
// folder per day, Rituals a garden, Goals a mountain, Insights a night sky.

/// The posters' shared measurements and colors.
enum World {
    /// The side inset of a week of columns.
    static let inset: CGFloat = 14

    /// The middle of one of seven columns.
    static func column(_ index: Int, width: CGFloat) -> CGFloat {
        inset + columnWidth(width) * (CGFloat(index) + 0.5)
    }

    static func columnWidth(_ width: CGFloat) -> CGFloat { (width - inset * 2) / 7 }

    static let leaf = Color(hex: 0x12804F)
    static let leafDeep = Color(hex: 0x0B5E39)

    static let tasks = Harmony.coral
    static let rituals = Harmony.green
    static let goals = Harmony.pink
    static let insights = Harmony.violet
}

// MARK: - The poster

/// A round button in a poster's top row.
struct PosterAction: Identifiable {
    let symbol: String
    let label: String
    let run: () -> Void
    var id: String { symbol }
}

/// The top of a tab. `art` is drawn behind the words and is cut off by the
/// sheet, whose straight edge sits `Radius.sheet` above the poster's bottom.
struct Poster<Art: View>: View {
    let harmony: Harmony
    let caption: String
    /// One line each.
    let headline: [String]
    var size: CGFloat = 54
    var detail: String? = nil
    var height: CGFloat = 300
    var actions: [PosterAction] = []
    /// Whether the page's sheet slides over the bottom edge.
    var hasSheet = true
    @ViewBuilder var art: (CGSize) -> Art

    var body: some View {
        ZStack(alignment: .topLeading) {
            harmony.bg
            GeometryReader { geo in art(geo.size) }
                .frame(maxWidth: ReadableLayout.readable)
                .frame(maxWidth: .infinity)
            words
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .frame(maxWidth: ReadableLayout.readable + 32, alignment: .leading)
                .frame(maxWidth: .infinity)
            if hasSheet {
                SheetEdge().frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
        .frame(height: height)
        .clipped()
        // A fixed picture: its text stops growing before it spills.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(caption)
                    .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(harmony.ink)
                    .lineLimit(1)
                    .contentTransition(.numericText())
                Spacer(minLength: 8)
                ForEach(actions) { action in
                    CircleAction(symbol: action.symbol, label: action.label, inverted: harmony.isDark, action: action.run)
                }
            }
            .frame(height: 44)
            VStack(alignment: .leading, spacing: size * -0.16) {
                ForEach(Array(headline.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(.hero(size, weight: .heavy))
                        .tracking(size * -0.045)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                        .contentTransition(.numericText())
                }
            }
            .foregroundStyle(harmony.ink)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail)
                    .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(harmony.mute)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .contentTransition(.numericText())
                    .padding(.top, 2)
            }
        }
    }
}

/// The rounded top of the panel that comes next, drawn over the one above.
struct SheetEdge: View {
    var color: Color = .canvas

    var body: some View {
        UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet, style: .continuous)
            .fill(color)
            // Reaches a hair past the edge, so no seam shows between rows.
            .frame(height: Radius.sheet + 1)
            .offset(y: 1)
            .accessibilityHidden(true)
    }
}

/// Paints the poster's color above the page, under the status bar and in
/// the space a pull-down opens, and never behind the content below.
private struct PosterPage: ViewModifier {
    let color: Color
    @State private var above: CGFloat = 80

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                max(0, -geometry.contentOffset.y.rounded())
            } action: { _, now in
                above = now
            }
            .background {
                ZStack(alignment: .top) {
                    Color.canvas
                    color.frame(height: above > 0 ? above + 1 : 0)
                }
                .ignoresSafeArea()
                .accessibilityHidden(true)
            }
    }
}

extension View {
    /// Put on the List or ScrollView whose first item is a `Poster`.
    func posterPage(_ color: Color) -> some View { modifier(PosterPage(color: color)) }

    /// A full-width List row with no chrome.
    func fullBleedRow() -> some View {
        listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    /// A full-width panel in its own color, with a rounded top of its own and
    /// the page's rounded top sliding over its bottom.
    func panel(_ color: Color) -> some View {
        self
            .padding(.top, 28)
            .padding(.bottom, Radius.sheet + 28)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color, in: UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet,
                                                          style: .continuous))
            .overlay(alignment: .bottom) { SheetEdge() }
    }
}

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

/// A poster's owl, in the logo's own colors.
struct SceneOwl: View {
    var size: CGFloat
    var happy = false
    var celebrate = 0
    var reactsToTap = true
    var sleepy = false

    var body: some View {
        OwlMark(size: size, happy: happy, blinks: !sleepy, celebrate: celebrate, reactsToTap: reactsToTap, sleepy: sleepy)
    }
}
