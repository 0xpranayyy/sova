import SwiftUI
import SwiftData

// Badges are cards to collect: the owl in a costume standing behind a white
// label, on the badge's own color. Until it's earned, the card is grey, the
// owl is a shadow, and a bar shows how close you are.

// MARK: - The card

struct BadgeCard: View {
    let badge: Badge
    var height: CGFloat = 152

    private var label: CGFloat { 54 }

    var body: some View {
        let harmony = Harmony.tone(badge.tone)
        ZStack(alignment: .bottom) {
            badge.earned ? harmony.bg : Color.well
            BadgeOwl(badge: badge)
                .padding(.horizontal, 8)
                .padding(.top, 9)
                // Its feet, and the ground they stand on, are behind the label.
                .padding(.bottom, label - 26)
                .offset(y: -height * 0.75 * badge.lift)
            VStack(alignment: .leading, spacing: 5) {
                Text(badge.title)
                    .font(.allo(size: 14.5, weight: .heavy, relativeTo: .footnote))
                    .tracking(-0.4)
                    .foregroundStyle(badge.earned ? Color.ink : Color.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if badge.earned {
                    Text(String(localized: "Earned"))
                        .font(.allo(size: 12.5, weight: .semibold, relativeTo: .caption))
                        .foregroundStyle(Color.positive)
                } else if badge.progress > 0 {
                    BadgeBar(progress: badge.progress, fill: Color.ink, track: Color.well).frame(height: 7)
                        .padding(.vertical, 4)
                } else {
                    Text(badge.progressText)
                        .font(.allo(size: 12.5, weight: .semibold, relativeTo: .caption))
                        .foregroundStyle(Color.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            .padding(.horizontal, 11)
            .frame(maxWidth: .infinity, minHeight: label, alignment: .leading)
            .background(Color.surface, in: .rect(cornerRadius: 18, style: .continuous))
        }
        .frame(height: height)
        .clipShape(.rect(cornerRadius: 22, style: .continuous))
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(badge.title)
        .accessibilityValue(badge.earned ? String(localized: "Earned")
                                         : String(localized: "Locked, \(badge.progressText). \(badge.howTo)"))
    }
}

/// The owl in its costume, or only its shadow until the badge is earned.
struct BadgeOwl: View {
    let badge: Badge
    /// The shadow's color: page ink on a grey card, navy on a bright one.
    var shade: Color = Color.ink.opacity(0.2)

    var body: some View {
        Image(badge.image)
            .renderingMode(badge.earned ? .original : .template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(shade)
            .accessibilityHidden(true)
    }
}

/// How far along a badge is.
struct BadgeBar: View {
    let progress: Double
    let fill: Color
    let track: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule().fill(fill)
                    .frame(width: progress <= 0 ? 0 : max(geo.size.height, geo.size.width * min(progress, 1)))
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - The collection

/// All the badges on Insights: the one you're closest to, then every card.
/// Tap any of them to see what it's for.
struct BadgeShelf: View {
    let badges: [Badge]
    let streak: Int

    @State private var open: Badge?

    var body: some View {
        let earned = badges.filter(\.earned).count
        VStack(alignment: .leading, spacing: 12) {
            SectionCaps(title: String(localized: "Badges"), count: String(localized: "\(earned) of \(badges.count)"))
            if let next = Badge.next(in: badges) {
                Button { open = next } label: { NextBadgeCard(badge: next) }
                    .buttonStyle(.pressable)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(badges) { badge in
                    Button { open = badge } label: { BadgeCard(badge: badge) }
                        .buttonStyle(.pressable)
                        .accessibilityHint(String(localized: "Shows what it's for"))
                }
            }
        }
        .sheet(item: $open) { badge in
            BadgePage(badge: badge, badges: badges, streak: streak, isNew: false) { open = nil }
                .presentationDetents([.large])
        }
    }
}

/// The badge you're closest to: what to do, and how much is left.
private struct NextBadgeCard: View {
    let badge: Badge

    var body: some View {
        let harmony = Harmony.tone(badge.tone)
        VStack(alignment: .leading, spacing: 3) {
            Text(String(localized: "Almost yours"))
                .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
            Text(badge.title)
                .font(.hero(28, weight: .heavy))
                .tracking(-1.1)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(badge.howTo)
                .font(.allo(size: 15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(harmony.mute)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                BadgeBar(progress: badge.progress, fill: harmony.ink, track: harmony.isDark ? harmony.top : harmony.pill)
                    .frame(height: 10)
                Text(badge.progressText)
                    .font(.allo(size: 14, weight: .heavy, relativeTo: .footnote).monospacedDigit())
                    .fixedSize()
            }
            .padding(.top, 14)
        }
        .foregroundStyle(harmony.ink)
        .padding(20)
        .padding(.trailing, 118)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
        .background(harmony.bg)
        .overlay(alignment: .bottomTrailing) {
            BadgeOwl(badge: badge, shade: harmony.top)
                .frame(width: 124)
                .offset(x: -8, y: 34)
        }
        .clipShape(.rect(cornerRadius: Radius.hero, style: .continuous))
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - One badge, full screen

/// A badge on its own poster. New ones rise from behind the sheet with a
/// celebration; opened later, it says what it's for or how to get it.
struct BadgePage: View {
    let badge: Badge
    let badges: [Badge]
    let streak: Int
    var isNew: Bool
    let onClose: () -> Void

    @State private var up = false
    @State private var cheers = 0
    @State private var sharing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var collected: Int { badges.filter(\.earned).count }

    private var caption: String {
        if isNew { return String(localized: "New badge") }
        return badge.earned ? String(localized: "Your badge") : String(localized: "Not yet")
    }

    var body: some View {
        let harmony = Harmony.tone(badge.tone)
        VStack(spacing: 0) {
            words(harmony)
            owl(harmony)
            sheet
        }
        .background(harmony.bg.ignoresSafeArea())
        .sheet(isPresented: $sharing) {
            BadgeShareSheet(badge: badge, badges: badges, streak: streak)
                .presentationDetents([.large])
        }
        .task { await arrive() }
    }

    private func words(_ harmony: Harmony) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(caption)
                    .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                Spacer()
                CircleAction(symbol: "xmark", label: String(localized: "Close"), inverted: harmony.isDark, action: onClose)
            }
            .frame(minHeight: 44)
            Text(badge.title + ".")
                .font(.hero(56, weight: .heavy))
                .tracking(-2.6)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Text(badge.earned ? badge.story : badge.howTo)
                .font(.allo(size: 18, weight: .semibold, relativeTo: .body))
                .foregroundStyle(harmony.mute)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(harmony.ink)
        .padding(.horizontal, 24)
        .padding(.top, 14)
        .frame(maxWidth: ReadableLayout.readable, alignment: .leading)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    /// The owl, standing behind the sheet in front of a flat disc.
    private func owl(_ harmony: Harmony) -> some View {
        GeometryReader { geo in
            let side: CGFloat = min(geo.size.width * 0.86, geo.size.height * 1.06, 400)
            ZStack {
                Circle().fill(harmony.pill)
                    .frame(width: side * 1.12, height: side * 1.12)
                    .position(x: geo.size.width / 2, y: geo.size.height)
                BadgeOwl(badge: badge, shade: harmony.top)
                    .frame(width: side)
                    // Tucked in up to the feet.
                    .position(x: geo.size.width / 2, y: geo.size.height - side * 0.55 + side * 0.17)
                    .offset(y: up || reduceMotion ? 0 : side * 1.1)
                SparkleBurst(trigger: cheers, radius: CGSize(width: side * 0.62, height: side * 0.6), count: 18)
                    .position(x: geo.size.width / 2, y: geo.size.height - side * 0.4)
            }
        }
        .frame(minHeight: 120, maxHeight: .infinity)
        .clipped()
        .accessibilityHidden(true)
    }

    private var sheet: some View {
        VStack(spacing: 0) {
            if badge.earned {
                HStack(spacing: 6) {
                    ForEach(0..<badges.count, id: \.self) { index in
                        Capsule()
                            .fill(index < collected ? StickerTone.yellow.fill : Color.well)
                            .frame(height: 10)
                    }
                }
                Text(String(localized: "\(collected) of \(badges.count) collected"))
                    .font(.allo(size: 16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Color.inkSecondary)
                    .padding(.top, 10)
            } else if badge.progress > 0 {
                BadgeBar(progress: badge.progress, fill: Color.ink, track: Color.well)
                    .frame(height: 14)
                Text(badge.progressText)
                    .font(.allo(size: 18, weight: .heavy, relativeTo: .headline).monospacedDigit())
                    .foregroundStyle(Color.ink)
                    .padding(.top, 12)
            }
            buttons.padding(.top, badge.earned || badge.progress > 0 ? 22 : 0)
        }
        .padding(.horizontal, 24)
        .padding(.top, 28)
        .padding(.bottom, 10)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet, style: .continuous)
                .fill(Color.canvas)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if isNew {
            Button(action: onClose) { Text("Add to my badges") }
                .buttonStyle(.big(.indigo))
            Button { sharing = true } label: {
                Text("Share")
                    .font(.allo(size: 17, weight: .heavy, relativeTo: .headline))
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .contentShape(.rect)
            }
            .buttonStyle(.pressable)
        } else if badge.earned {
            Button { sharing = true } label: { Text("Share badge") }
                .buttonStyle(.big(.indigo))
                .padding(.bottom, 10)
        } else {
            Button(action: onClose) { Text("Got it") }
                .buttonStyle(.big(.indigo))
                .padding(.bottom, 10)
        }
    }

    private func arrive() async {
        guard !up else { return }
        try? await Task.sleep(for: .milliseconds(isNew ? 300 : 120))
        withAnimation(.spring(response: 0.55, dampingFraction: isNew ? 0.62 : 0.8)) { up = true }
        guard isNew else { return }
        try? await Task.sleep(for: .milliseconds(260))
        cheers += 1
        Haptics.celebrate()
        Sounds.play(.pop)
    }
}

/// The moment a badge is earned, over the whole app.
struct BadgeUnlockView: View {
    let badge: Badge
    let onDone: () -> Void

    @Query private var tasks: [TaskItem]
    @Query private var routines: [Routine]
    @Query private var goals: [Goal]

    var body: some View {
        let index = ActivityIndex(tasks: tasks, routines: routines, days: 7)
        BadgePage(badge: badge,
                  badges: Badge.all(index: index, routines: routines, goals: goals, weekKept: Badge.weekKept(routines)),
                  streak: routines.map(\.streak).max() ?? 0, isNew: true, onClose: onDone)
    }
}

// MARK: - Noticing

/// On Today, until you've looked: a new badge, with its owl peeking in.
struct NewBadgeBanner: View {
    let badge: Badge
    let onOpen: () -> Void

    var body: some View {
        let harmony = Harmony.tone(badge.tone)
        Button(action: onOpen) {
            HStack(spacing: 12) {
                BadgeOwl(badge: badge)
                    .frame(width: 74)
                    .offset(y: 16)
                    .frame(width: 74, height: 78, alignment: .bottom)
                VStack(alignment: .leading, spacing: 0) {
                    Text(String(localized: "New badge"))
                        .font(.allo(size: 14, weight: .semibold, relativeTo: .footnote))
                    Text(badge.title)
                        .font(.hero(23, weight: .heavy))
                        .tracking(-0.9)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .foregroundStyle(harmony.ink)
                Spacer(minLength: 4)
                Text("Open")
                    .font(.allo(size: 15, weight: .heavy, relativeTo: .subheadline))
                    .foregroundStyle(harmony.isDark ? Color.navy : Color.white)
                    .padding(.horizontal, 16)
                    .frame(height: 40)
                    .background(harmony.isDark ? Color.white : Color.navy, in: .capsule)
            }
            .padding(.leading, 14)
            .padding(.trailing, 16)
            .background(harmony.bg)
            .clipShape(.rect(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
    }
}

/// Watches your progress from anywhere in the app. The moment a badge is
/// earned, it plays the unlock and marks it new for the Insights tab.
struct BadgeWatcher: ViewModifier {
    @Environment(AppRouter.self) private var router
    @Query private var tasks: [TaskItem]
    @Query private var routines: [Routine]
    @Query private var goals: [Goal]

    /// Changes whenever anything a badge counts changes.
    private var signature: String {
        let done = tasks.filter(\.isDone).count
        let checks = routines.reduce(0) { $0 + $1.completions.count }
        let goalsDone = goals.filter { $0.progress >= 1 }.count
        return "\(done)-\(checks)-\(goalsDone)"
    }

    func body(content: Content) -> some View {
        content
            .task(id: signature) {
                try? await Task.sleep(for: .milliseconds(900))
                guard !Task.isCancelled else { return }
                check()
            }
            .onAppear { router.newBadges = BadgeBook.unseen.count }
    }

    private func check() {
        let index = ActivityIndex(tasks: tasks, routines: routines, days: 7)
        let badges = Badge.all(index: index, routines: routines, goals: goals, weekKept: Badge.weekKept(routines))
        let fresh = BadgeBook.sync(Set(badges.filter(\.earned).map(\.id)))
        router.newBadges = BadgeBook.unseen.count
        guard let first = badges.first(where: { fresh.contains($0.id) }) else { return }
        router.unlockedBadge = first
    }
}
