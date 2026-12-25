import SwiftUI

// The onboarding's shared pieces. Every step is a poster in its own color
// with a sheet over it: the question is on the poster, the answer on the
// sheet, and what you pick pops up between the two, beside the owl.

/// Something standing behind the sheet.
enum StepThing: Identifiable, Equatable {
    case paper(String)
    case card(String, symbol: String, tone: StickerTone)
    case clock(String, Date)

    var id: String {
        switch self {
        case .paper(let id), .card(let id, _, _), .clock(let id, _): id
        }
    }
}

/// One of those, drawn.
struct StepThingView: View {
    let thing: StepThing
    let poster: StickerTone
    var width: CGFloat = 66

    var body: some View {
        switch thing {
        case .paper: Thing(width: width)
        case .card(_, let symbol, let tone): Thing(symbol: symbol, tone: tone.beside(owlOn: poster), width: width)
        case .clock(_, let date): ClockFace(date: date).frame(width: width * 1.2, height: width * 1.2)
        }
    }
}

/// A question step's poster: the headline, a line under it, and room for
/// your picks to stand in.
struct StepHeader: View {
    let headline: String
    let detail: String
    let harmony: Harmony
    /// No room for picks: small screens, or the keyboard is up.
    let compact: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HeadlineLines(text: headline, size: compact ? 36 : 44)
                .foregroundStyle(harmony.ink)
            Text(detail)
                .font(.allo(size: 17, weight: .semibold, relativeTo: .body))
                .foregroundStyle(harmony.mute)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.numericText())
                // Beside the owl when there's no room above it.
                .padding(.trailing, compact ? 128 : 0)
        }
        .padding(.horizontal, 24)
        .padding(.top, compact ? 0 : 8)
        .padding(.bottom, compact ? 20 : 84)
        .frame(maxWidth: 620, alignment: .leading)
        .frame(maxWidth: .infinity)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

/// A headline of set lines, sitting closer together than text lines do.
struct HeadlineLines: View {
    let text: String
    let size: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: size * -0.16) {
            ForEach(Array(text.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                Text(line)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
        }
        .font(.hero(size, weight: .heavy))
        .tracking(size * -0.045)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A big field on white: what you write is the hero.
struct BigField: View {
    let placeholder: String
    @Binding var text: String
    var size: CGFloat = 32
    var contentType: UITextContentType? = nil
    var autofocus = true
    var onSubmit: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(Color.inkTertiary), axis: .vertical)
            .font(.hero(size, weight: .heavy))
            .tracking(-size * 0.04)
            .foregroundStyle(Color.ink)
            .tint(StickerTone.cyan.lip)
            .lineLimit(1...2)
            .textContentType(contentType)
            .textInputAutocapitalization(.sentences)
            .submitLabel(.continue)
            .focused($focused)
            .onChange(of: text) { _, newValue in
                guard newValue.contains("\n") else { return }
                text = newValue.replacingOccurrences(of: "\n", with: "")
                focused = false
                onSubmit()
            }
            .padding(.leading, 20)
            .padding(.trailing, text.isEmpty ? 20 : 56)
            .padding(.vertical, 16)
            .background(Color.surface, in: .rect(cornerRadius: Radius.card, style: .continuous))
            // Tapping anywhere on the card starts typing.
            .contentShape(.rect)
            .onTapGesture { focused = true }
            .overlay(alignment: .trailing) {
                if !text.isEmpty {
                    Button { text = "" } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(Color.ink)
                            .frame(width: 30, height: 30)
                            .background(Color.well, in: .circle)
                            .frame(width: 50, height: 50)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(String(localized: "Clear"))
                    .padding(.trailing, 5)
                }
            }
            .accessibilityLabel(placeholder)
            .task {
                guard autofocus, text.isEmpty else { return }
                try? await Task.sleep(for: .milliseconds(550))
                focused = true
            }
    }
}

/// How far along you are: one bar per question.
struct StepTrack: View {
    let position: Int
    let count: Int
    let harmony: Harmony

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index <= position ? harmony.ink : harmony.ink.opacity(0.2))
                    .frame(height: 8)
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: position)
        .accessibilityElement()
        .accessibilityLabel(String(localized: "Step \(position + 1) of \(count)"))
    }
}

/// Staggered entrance: each piece arrives a beat after the last.
struct Reveal: ViewModifier {
    let index: Int
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 18)
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.86).delay(0.08 + Double(index) * 0.06)) {
                    shown = true
                }
            }
    }
}

extension View {
    func reveal(_ index: Int) -> some View { modifier(Reveal(index: index)) }
}
