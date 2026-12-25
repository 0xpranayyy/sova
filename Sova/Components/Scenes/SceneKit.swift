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

/// The owl standing on a poster in any color. On yellow it gets a deeper
/// disc behind it, so it never melts into the background.
struct PosterOwl: View {
    var size: CGFloat = 104
    let tone: StickerTone
    var happy = false
    var celebrate = 0

    var body: some View {
        OwlMark(size: size, happy: happy, celebrate: celebrate)
            .background {
                if tone == .yellow {
                    Circle().fill(tone.lip).frame(width: size * 1.36, height: size * 1.36).offset(y: size * 0.1)
                }
            }
    }
}
