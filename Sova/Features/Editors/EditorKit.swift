import SwiftUI

// The task, ritual and goal editors share one page: a poster in the color
// being chosen, with the name written straight onto it as the headline, and
// a sheet of white cards below. Every choice shows up on the poster at once.

/// An editor's page. `things` stand behind the sheet beside the owl.
struct EditorPage<Title: View, Content: View>: View {
    let caption: String
    let tone: StickerTone
    let things: [StepThing]
    /// Smiles once there's something to save.
    let happy: Bool
    /// Change this to make the owl hop.
    var hops = 0
    let save: EditorSave
    let onClose: () -> Void
    @ViewBuilder var title: Title
    @ViewBuilder var content: Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let harmony = Harmony.tone(tone)
        ScrollView {
            VStack(spacing: 0) {
                poster(harmony)
                VStack(alignment: .leading, spacing: 26) { content }
                    .readableColumn()
                    .padding(.horizontal, 16)
                    .padding(.top, 2)
                    .padding(.bottom, 24)
            }
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .posterPage(harmony.bg)
        .safeAreaInset(edge: .top, spacing: 0) { bar(harmony) }
        .safeAreaInset(edge: .bottom, spacing: 0) { EditorSaveBar(save: save) }
        .animation(.smooth(duration: 0.35), value: tone)
        .tint(Color.ink)
    }

    /// Stays put while the page scrolls, so closing is always one tap.
    private func bar(_ harmony: Harmony) -> some View {
        HStack {
            Text(caption)
                .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(harmony.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            CircleAction(symbol: "xmark", label: String(localized: "Close"), inverted: harmony.isDark, action: onClose)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 4)
        .frame(maxWidth: ReadableLayout.readable + 32)
        .frame(maxWidth: .infinity)
        .background(harmony.bg.ignoresSafeArea(edges: .top))
    }

    private func poster(_ harmony: Harmony) -> some View {
        title
            .padding(.horizontal, 20)
            .padding(.top, 2)
            .padding(.bottom, 88 + Radius.sheet)
            .frame(maxWidth: ReadableLayout.readable + 32, alignment: .leading)
            .overlay(alignment: .bottom) { crowd }
            .frame(maxWidth: .infinity)
            .background(harmony.bg)
            .overlay(alignment: .bottom) { SheetEdge() }
            .clipped()
    }

    private var crowd: some View {
        HStack(alignment: .bottom, spacing: -6) {
            ForEach(Array(things.enumerated()), id: \.element.id) { index, thing in
                StepThingView(thing: thing, poster: tone)
                    .rotationEffect(.degrees(index.isMultiple(of: 2) ? -7 : 6))
                    .transition(.offset(y: 100))
            }
            Spacer(minLength: 0)
            PosterOwl(tone: tone, happy: happy, celebrate: hops)
                .offset(y: 32)
        }
        .padding(.leading, 26)
        .padding(.trailing, 14)
        .offset(y: 26 - Radius.sheet)
        .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.68), value: things)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The name as the poster's headline: you type right onto it.
struct EditorTitle: View {
    let placeholder: String
    @Binding var text: String
    /// The choices so far, in a line under the name.
    let detail: String
    let tone: StickerTone
    var focused: FocusState<Bool>.Binding

    var body: some View {
        let harmony = Harmony.tone(tone)
        VStack(alignment: .leading, spacing: 4) {
            TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(harmony.ink.opacity(0.55)), axis: .vertical)
                .font(.hero(38, weight: .heavy))
                .tracking(-1.7)
                .foregroundStyle(harmony.ink)
                .tint(harmony.ink)
                .lineLimit(1...3)
                .textInputAutocapitalization(.sentences)
                .submitLabel(.done)
                .focused(focused)
                .accessibilityLabel(placeholder)
                .onChange(of: text) { _, newValue in
                    // Return finishes the name instead of breaking the line.
                    guard newValue.contains("\n") else { return }
                    text = newValue.replacingOccurrences(of: "\n", with: "")
                    focused.wrappedValue = false
                }
            Text(detail)
                .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(harmony.mute)
                .lineLimit(2)
                .contentTransition(.numericText())
                .animation(.smooth(duration: 0.25), value: detail)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

// MARK: - Cards

/// A group of choices: a heading with what's picked beside it, and a card.
struct EditorCard<Content: View>: View {
    let title: String
    /// What's chosen, in words.
    var value: String? = nil
    var footer: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            EditorHeading(title: title, value: value)
            content
                .surface(cornerRadius: Radius.card, padding: 14)
            if let footer { EditorNote(footer) }
        }
    }
}

struct EditorHeading: View {
    let title: String
    var value: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title)
                .font(.hero(21, weight: .heavy))
                .tracking(-0.8)
                .foregroundStyle(Color.ink)
                .layoutPriority(1)
            Spacer(minLength: 0)
            if let value {
                Text(value)
                    .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Color.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .contentTransition(.opacity)
            }
        }
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A quiet line under a card.
struct EditorNote: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
            .foregroundStyle(Color.inkSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
            .contentTransition(.opacity)
    }
}

// MARK: - Choices

/// One choice as a capsule: the item's color when it's the one.
struct ChoiceChip: View {
    let title: String
    var symbol: String? = nil
    let isOn: Bool
    let tone: StickerTone
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let symbol { Image(systemName: symbol).font(.system(size: 13, weight: .bold)) }
                Text(title)
                    .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                    .tracking(-0.2)
                    .lineLimit(1)
            }
            .foregroundStyle(isOn ? tone.deep : Color.ink)
            .padding(.horizontal, 15)
            .frame(minHeight: 42)
            .background(isOn ? tone.fill : Color.well, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Choices that wrap onto new lines.
struct FlowChips<Choice: Hashable>: View {
    let choices: [Choice]
    @Binding var selection: Choice
    let tone: StickerTone
    let label: (Choice) -> String

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(choices, id: \.self) { choice in
                ChoiceChip(title: label(choice), isOn: selection == choice, tone: tone) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { selection = choice }
                }
            }
        }
        .sovaFeedback(.selection, trigger: selection)
    }
}

/// A few choices side by side, each a tile in its own color.
struct ChoiceTiles<Choice: Hashable>: View {
    struct Option {
        let value: Choice
        let title: String
        let symbol: String
        let tone: StickerTone
    }

    let options: [Option]
    @Binding var selection: Choice

    var body: some View {
        HStack(spacing: 8) {
            ForEach(options, id: \.value) { option in
                let on: Bool = selection == option.value
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selection = option.value }
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: option.symbol)
                            .font(.system(size: 20, weight: .bold))
                            .frame(height: 24)
                        Text(option.title)
                            .font(.allo(size: 13.5, weight: .heavy, relativeTo: .caption))
                            .tracking(-0.2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(on ? option.tone.deep : Color.inkSecondary)
                    .padding(.horizontal, 4)
                    .frame(maxWidth: .infinity, minHeight: 76)
                    .background(on ? option.tone.fill : Color.well, in: .rect(cornerRadius: Radius.chip, style: .continuous))
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(option.title)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sovaFeedback(.selection, trigger: selection)
    }
}

/// The colors, as the accents they're stored as.
enum ToneChoice {
    static let accents: [Accent] = [.marigold, .ember, .rose, .plum, .tide, .lagoon, .lime, .ink]
}

/// Color cards in a row; the chosen one stands taller.
struct TonePicker: View {
    @Binding var selection: Accent
    var choices: [Accent] = ToneChoice.accents

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(choices) { accent in
                let tone = StickerTone(accent)
                let on: Bool = StickerTone(selection) == tone
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.65)) { selection = accent }
                } label: {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(tone.fill)
                        .overlay {
                            if on {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 15, weight: .black))
                                    .foregroundStyle(tone.deep)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .frame(height: on ? 58 : 44)
                        .frame(maxWidth: .infinity)
                        .contentShape(.rect)
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(accent.name)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .frame(height: 58, alignment: .bottom)
        .sovaFeedback(.selection, trigger: selection)
    }
}

/// Seven days in the chosen color, with quick presets.
struct ToneWeekdays: View {
    @Binding var selection: [Int]
    let tone: StickerTone

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                ForEach(Weekdays.ordered, id: \.self) { day in
                    let on: Bool = selection.contains(day)
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            if on { selection.removeAll { $0 == day } } else { selection.append(day) }
                        }
                    } label: {
                        Text(Weekdays.letter(day))
                            .font(.allo(size: 16, weight: .heavy, relativeTo: .subheadline))
                            .foregroundStyle(on ? tone.deep : Color.inkSecondary)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(on ? tone.fill : Color.well, in: .rect(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(Calendar.current.weekdaySymbols[day - 1])
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            FlowLayout(spacing: 8) {
                preset(String(localized: "Every day"), days: Array(1...7))
                preset(String(localized: "Weekdays"), days: [2, 3, 4, 5, 6])
                preset(String(localized: "Weekends"), days: [1, 7])
            }
        }
        .sovaFeedback(.selection, trigger: selection)
    }

    private func preset(_ title: String, days: [Int]) -> some View {
        ChoiceChip(title: title, isOn: Set(selection) == Set(days), tone: .indigo) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { selection = days }
        }
    }
}

/// A grid of icons; the chosen one sits in the chosen color.
struct ToneSymbolGrid: View {
    @Binding var selection: String
    let tone: StickerTone
    let symbols: [String]

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
            ForEach(symbols, id: \.self) { symbol in
                let on: Bool = selection == symbol
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selection = symbol }
                } label: {
                    Image(systemName: symbol)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(on ? tone.deep : Color.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(on ? tone.fill : Color.well, in: .rect(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(symbol.replacingOccurrences(of: ".", with: " "))
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sovaFeedback(.selection, trigger: selection)
    }
}

/// Color and icon together: how it looks.
struct EditorLook: View {
    @Binding var accent: Accent
    @Binding var symbol: String
    let symbols: [String]

    var body: some View {
        EditorCard(title: String(localized: "Color and icon")) {
            VStack(spacing: 16) {
                TonePicker(selection: $accent)
                ToneSymbolGrid(selection: $symbol, tone: StickerTone(accent), symbols: symbols)
            }
        }
    }
}

/// A row of tappable ideas for an empty name.
struct SuggestionChips: View {
    struct Idea: Identifiable {
        let title: String
        let symbol: String
        let accent: Accent
        var id: String { title }
    }

    let ideas: [Idea]
    let onPick: (Idea) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(ideas) { idea in
                    ChoiceChip(title: idea.title, symbol: idea.symbol, isOn: true, tone: StickerTone(idea.accent)) { onPick(idea) }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .padding(.horizontal, -16)
    }
}

// MARK: - Buttons

/// Asks the on-device model for steps. Says so right here when it can't.
struct SuggestStepsButton: View {
    let title: String
    let busy: Bool
    let failed: Bool
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: action) {
                HStack(spacing: 8) {
                    if busy {
                        ProgressView().tint(StickerTone.indigo.deep)
                    } else {
                        Image(systemName: "sparkles").font(.system(size: 14, weight: .heavy))
                    }
                    Text(busy ? String(localized: "Thinking…") : title)
                        .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                }
                .foregroundStyle(StickerTone.indigo.deep)
                .padding(.horizontal, 16)
                .frame(minHeight: 42)
                .background(StickerTone.indigo.fill, in: .capsule)
            }
            .buttonStyle(.pressable)
            .disabled(busy)
            .accessibilityHint(String(localized: "Uses Apple Intelligence on your iPhone"))
            if failed && !busy {
                Text("Couldn't think of steps right now. Add the first one yourself, or try a clearer name.")
                    .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
                    .foregroundStyle(Color.alertInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
        }
        .padding(.top, 6)
        .animation(.smooth(duration: 0.25), value: failed)
    }
}

struct EditorDeleteButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(role: .destructive, action: action) {
            Text(title)
                .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                .foregroundStyle(Color.ember)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(Color.surface, in: .capsule)
        }
        .buttonStyle(.pressable)
    }
}

/// What the docked button does, and what it says until it can.
struct EditorSave {
    let title: String
    /// Why it can't be saved yet, or nil when it can.
    let missing: String?
    let action: () -> Void
}

/// The main button, docked above the keyboard and the home indicator.
struct EditorSaveBar: View {
    let save: EditorSave

    var body: some View {
        Button(action: save.action) {
            Text(save.missing ?? save.title)
                .contentTransition(.opacity)
        }
        .buttonStyle(.big(.indigo))
        .disabled(save.missing != nil)
        .readableColumn()
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Color.canvas.ignoresSafeArea())
        .animation(.smooth(duration: 0.25), value: save.missing)
    }
}

/// The close button for a sheet's toolbar.
struct EditorCloseButton: ToolbarContent {
    let action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .close, action: action)
        }
    }
}

extension StickerTone {
    /// For system date pickers on a card, where the fill can be too pale.
    var control: Color { self == .indigo ? StickerTone.cyan.lip : lip }
}
