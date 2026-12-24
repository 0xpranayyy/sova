import SwiftUI

/// A goal as a folder in its own color: its symbol and, while there are steps
/// left, a slip of paper stand behind the front, which carries how far along
/// it is, a trail with a stop per step, and the next step to tick off.
struct GoalCard: View {
    let goal: Goal

    @State private var cheers = 0

    private var tone: StickerTone { StickerTone(goal.accent) }
    private var nextStep: Milestone? { goal.sortedMilestones.first(where: { !$0.isDone }) }

    var body: some View {
        let harmony = Harmony.tone(tone)
        front(harmony)
            .background(alignment: .topLeading) { back(harmony).offset(y: -Self.rise) }
            .padding(.top, Self.rise)
            .overlay { SparkleBurst(trigger: cheers, radius: CGSize(width: 150, height: 110)) }
            .accessibilityElement(children: .combine)
    }

    /// How far things stand above the front.
    private static let rise: CGFloat = 62

    private func back(_ harmony: Harmony) -> some View {
        ZStack(alignment: .topLeading) {
            FolderBack().fill(harmony.top).padding(.top, 22)
            if nextStep != nil {
                Thing(width: 82).rotationEffect(.degrees(7)).offset(x: 92, y: 6)
            }
            Thing(symbol: goal.symbol, tone: tone == .yellow ? .cyan : .yellow, width: 82)
                .rotationEffect(.degrees(-7))
                .offset(x: 24, y: 4)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: Self.rise + 60)
        .accessibilityHidden(true)
    }

    private func front(_ harmony: Harmony) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(goal.title)
                        .font(.hero(26, weight: .heavy))
                        .tracking(-1)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(label)
                        .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(harmony.mute)
                }
                Spacer(minLength: 4)
                percent(harmony)
            }
            .foregroundStyle(harmony.ink)

            StepTrail(progress: goal.progress, done: goal.completedMilestones, total: goal.steps.count, harmony: harmony)
                .padding(.top, 18)

            if let step = nextStep {
                nextRow(step).padding(.top, 16)
            }

            if goal.isBehindPace {
                Text("\(String(localized: "Behind pace")): \(paceTip)")
                    .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(harmony.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 12)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(harmony.bg, in: .rect(cornerRadius: Radius.hero, style: .continuous))
    }

    private func percent(_ harmony: Harmony) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(Int((goal.progress * 100).rounded()), format: .number)
                .font(.hero(44, weight: .heavy))
                .tracking(-2.2)
                .contentTransition(.numericText(value: goal.progress))
            Text("%").font(.hero(22, weight: .heavy))
        }
        .lineLimit(1)
        .fixedSize()
        .padding(.top, -8)
    }

    private func nextRow(_ step: Milestone) -> some View {
        HStack(spacing: 4) {
            CheckButton(isOn: false, color: Color.navy, round: true, size: 28, emphasized: true, label: step.title) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { step.isDone = true }
                SovaRefresh.changed(goal.modelContext)
                Haptics.pop(0.6, sound: true)
                if goal.progress >= 1 {
                    cheers += 1
                    Haptics.celebrate()
                }
            }
            Text(step.title)
                .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                .tracking(-0.3)
                .foregroundStyle(Color.navy)
                .lineLimit(2)
                .contentTransition(.opacity)
            Spacer(minLength: 0)
        }
        .padding(.leading, 4)
        .padding(.trailing, 14)
        .padding(.vertical, 7)
        .background(Color.white, in: .rect(cornerRadius: 20, style: .continuous))
        .accessibilityLabel(String(localized: "Next step: \(step.title)"))
    }

    /// The owl's short tip for a goal that's behind.
    private var paceTip: String {
        if let step = nextStep { return String(localized: "try “\(step.title)” today") }
        return goal.steps.isEmpty ? String(localized: "add a few small steps") : String(localized: "one push today")
    }

    private var label: String {
        var parts: [String] = []
        if let deadline = goal.deadlineText { parts.append(deadline) }
        if !goal.steps.isEmpty {
            parts.append(String(localized: "\(goal.completedMilestones) of \(goal.steps.count) steps"))
        }
        return parts.isEmpty ? String(localized: "No deadline") : parts.joined(separator: " · ")
    }
}

/// The way to a goal: a line that fills, a stop for each step, and the flag.
/// Long goals drop the stops, so the line stays readable.
struct StepTrail: View {
    let progress: Double
    let done: Int
    let total: Int
    let harmony: Harmony

    var body: some View {
        let filled: Color = harmony.ink
        let empty: Color = harmony.isDark ? harmony.pill : harmony.top
        GeometryReader { geo in
            let end = geo.size.width - 13
            let middle = geo.size.height / 2
            ZStack(alignment: .leading) {
                Capsule().fill(empty).frame(width: end, height: 8)
                Capsule().fill(filled)
                    .frame(width: progress <= 0 ? 0 : max(8, end * min(progress, 1)), height: 8)
                if total > 1 && total <= 10 {
                    ForEach(1..<total, id: \.self) { step in
                        Circle()
                            .fill(step <= done ? filled : harmony.bg)
                            .overlay(Circle().strokeBorder(step <= done ? filled : empty, lineWidth: 3.5))
                            .frame(width: 16, height: 16)
                            .position(x: end * CGFloat(step) / CGFloat(total), y: middle)
                    }
                }
                Image(systemName: "flag.fill")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(harmony.bg)
                    .frame(width: 26, height: 26)
                    .background(progress >= 1 ? filled : empty, in: .circle)
                    .position(x: end, y: middle)
            }
        }
        .frame(height: 26)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: progress)
        .accessibilityElement()
        .accessibilityLabel(String(localized: "Progress"))
        .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }
}

/// The back of a folder: a tab on the left, then a step down.
struct FolderBack: Shape {
    func path(in rect: CGRect) -> Path {
        let r: CGFloat = 26, tab = rect.width * 0.52, drop: CGFloat = 20
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.maxY))
        path.addLine(to: CGPoint(x: 0, y: rect.minY + r))
        path.addQuadCurve(to: CGPoint(x: r, y: rect.minY), control: CGPoint(x: 0, y: rect.minY))
        path.addLine(to: CGPoint(x: tab, y: rect.minY))
        path.addCurve(to: CGPoint(x: tab + 34, y: rect.minY + drop),
                      control1: CGPoint(x: tab + 18, y: rect.minY), control2: CGPoint(x: tab + 16, y: rect.minY + drop))
        path.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY + drop))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + drop + r), control: CGPoint(x: rect.maxX, y: rect.minY + drop))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// "Behind pace": time is running ahead of progress on this goal.
struct BehindPacePill: View {
    let ink: Color

    var body: some View {
        Text("\(Image(systemName: "tortoise.fill")) \(String(localized: "Behind pace"))")
            .font(.allo(size: 12, weight: .heavy, relativeTo: .caption))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(ink.opacity(0.14), in: .capsule)
            .lineLimit(1)
            .accessibilityLabel(String(localized: "Behind pace for the deadline"))
    }
}

