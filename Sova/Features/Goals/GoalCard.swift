import SwiftUI

/// A goal as a soft card in its own color: its icon, how far along it is, a
/// trail with a stop per step and the flag at the end, and the next step
/// ready to tick off.
struct GoalCard: View {
    let goal: Goal

    @State private var cheers = 0
    @Environment(\.colorScheme) private var scheme

    private var tone: StickerTone { StickerTone(goal.accent) }
    private var nextStep: Milestone? { goal.sortedMilestones.first(where: { !$0.isDone }) }

    var body: some View {
        let harmony = Harmony.tone(tone, dark: scheme == .dark)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: goal.symbol)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(tone.deep)
                    .frame(width: 46, height: 46)
                    .background(tone.fill, in: .rect(cornerRadius: 16, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(goal.title)
                        .font(.allo(size: 21, weight: .heavy, relativeTo: .title3))
                        .tracking(-0.6)
                        .foregroundStyle(harmony.ink)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(label)
                        .font(.allo(size: 13, weight: .heavy, relativeTo: .footnote))
                        .foregroundStyle((goal.daysLeft ?? 1) < 0 ? Color.alertInk : harmony.mute)
                }
                .padding(.top, 2)
                Spacer(minLength: 4)
                percent(harmony)
            }

            StepTrail(progress: goal.progress, done: goal.completedMilestones, total: goal.steps.count,
                      tone: tone, harmony: harmony)
                .padding(.top, 18)

            if let step = nextStep {
                nextRow(step, harmony: harmony).padding(.top, 16)
            }

            if goal.isBehindPace {
                Text("🐢 \(String(localized: "Behind pace")) · \(paceTip)")
                    .font(.allo(size: 13, weight: .heavy, relativeTo: .footnote))
                    .foregroundStyle(harmony.mute)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 12)
                    .padding(.horizontal, 4)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(harmony.bg, in: .rect(cornerRadius: Radius.hero, style: .continuous))
        .overlay { SparkleBurst(trigger: cheers, radius: CGSize(width: 150, height: 110)) }
        .accessibilityElement(children: .combine)
    }

    private func percent(_ harmony: Harmony) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(Int((goal.progress * 100).rounded()), format: .number)
                .font(.hero(36, weight: .heavy))
                .tracking(-1.6)
                .contentTransition(.numericText(value: goal.progress))
            Text("%").font(.hero(18, weight: .heavy)).foregroundStyle(harmony.mute)
        }
        .foregroundStyle(harmony.ink)
        .lineLimit(1)
        .fixedSize()
    }

    private func nextRow(_ step: Milestone, harmony: Harmony) -> some View {
        HStack(spacing: 4) {
            CheckButton(isOn: false, color: harmony.ink, round: true, size: 26, emphasized: true,
                        label: step.title) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { step.isDone = true }
                SovaRefresh.changed(goal.modelContext)
                Haptics.pop(0.6, sound: true)
                if goal.progress >= 1 {
                    cheers += 1
                    Haptics.celebrate()
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(String(localized: "Next step"))
                    .font(.allo(size: 11, weight: .heavy, relativeTo: .caption2))
                    .foregroundStyle(harmony.mute)
                Text(step.title)
                    .font(.allo(size: 16, weight: .heavy, relativeTo: .subheadline))
                    .tracking(-0.2)
                    .foregroundStyle(harmony.ink)
                    .lineLimit(2)
                    .contentTransition(.opacity)
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, 4)
        .padding(.trailing, 14)
        .padding(.vertical, 8)
        .background(harmony.isDark ? harmony.pill : Color.white.opacity(0.75),
                    in: .rect(cornerRadius: 20, style: .continuous))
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
    let tone: StickerTone
    let harmony: Harmony

    var body: some View {
        let filled: Color = harmony.isDark || tone == .indigo ? (tone == .indigo ? StickerTone.lilac.lip : tone.fill) : tone.lip
        GeometryReader { geo in
            let end = geo.size.width - 13
            let middle = geo.size.height / 2
            ZStack(alignment: .leading) {
                Capsule().fill(harmony.top).frame(width: end, height: 8)
                Capsule().fill(filled)
                    .frame(width: progress <= 0 ? 0 : max(8, end * min(progress, 1)), height: 8)
                if total > 1 && total <= 10 {
                    ForEach(1..<total, id: \.self) { step in
                        Circle()
                            .fill(step <= done ? filled : harmony.bg)
                            .overlay(Circle().strokeBorder(step <= done ? filled : harmony.top, lineWidth: 3))
                            .frame(width: 16, height: 16)
                            .position(x: end * CGFloat(step) / CGFloat(total), y: middle)
                    }
                }
                Image(systemName: "flag.fill")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(progress >= 1 ? tone.deep : harmony.mute)
                    .frame(width: 26, height: 26)
                    .background(progress >= 1 ? tone.fill : harmony.top, in: .circle)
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

/// "Behind pace": time is running ahead of progress on this goal.
struct BehindPacePill: View {
    let ink: Color

    var body: some View {
        Text("\(Image(systemName: "tortoise.fill")) \(String(localized: "Behind pace"))")
            .font(.allo(size: 12, weight: .heavy, relativeTo: .caption))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(ink.opacity(0.14), in: .capsule)
            .rotationEffect(.degrees(-3))
            .lineLimit(1)
            .accessibilityLabel(String(localized: "Behind pace for the deadline"))
    }
}

