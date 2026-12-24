import SwiftUI
import SwiftData
import TipKit

struct RoutinesView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppRouter.self) private var router
    @Query(sort: \Routine.order) private var routines: [Routine]
    @State private var showResting = false

    var body: some View {
        let today = routines.filter { $0.isScheduled(on: .now) }
        let resting = routines.filter { !$0.isScheduled(on: .now) }
        let doneToday = today.filter { $0.isDone(on: .now) }.count
        let now = DayPeriod.now

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    ScreenTitle(title: String(localized: "Rituals"),
                                subtitle: routines.isEmpty ? String(localized: "Little things, every day")
                                    : String(localized: "\(doneToday) of \(today.count) today")) {
                        CircleAction(symbol: "plus", label: String(localized: "New ritual")) { router.sheet = router.newRoutineSheet }
                    }
                    .padding(.top, 4)

                    if routines.isEmpty {
                        EmptyState(title: String(localized: "No rituals yet"),
                                   message: String(localized: "Rituals are things you do on a schedule, like reading or a morning walk."),
                                   actionTitle: String(localized: "Add a ritual")) { router.sheet = router.newRoutineSheet }
                    } else {
                        RitualGarden(routines: routines, done: doneToday, total: today.count)
                        TipView(RitualCountTip())

                        if today.isEmpty {
                            RestDayCard()
                        }

                        ForEach(DayPeriod.allCases) { period in
                            let items = today.filter { $0.period == period }
                            if !items.isEmpty {
                                PeriodBand(period: period, items: items, isNow: period == now) { routine in
                                    router.sheet = .routine(routine)
                                }
                            }
                        }

                        if !resting.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Button {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { showResting.toggle() }
                                    Haptics.soft(0.4)
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "moon.zzz.fill")
                                            .font(.system(size: 13, weight: .heavy))
                                            .foregroundStyle(StickerTone.lilac.deep)
                                            .frame(width: 28, height: 28)
                                            .background(StickerTone.lilac.fill, in: .rect(cornerRadius: 9, style: .continuous))
                                            .rotationEffect(.degrees(-6))
                                        SectionLabel(String(localized: "Resting today"), trailing: "\(resting.count)")
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.heavy))
                                            .foregroundStyle(Color.inkTertiary)
                                            .rotationEffect(.degrees(showResting ? 90 : 0))
                                        Spacer()
                                    }
                                    .contentShape(.rect)
                                }
                                .buttonStyle(.plain)

                                if showResting {
                                    VStack(spacing: 10) {
                                        ForEach(resting) { routine in
                                            RoutineRow(routine: routine) { router.sheet = .routine(routine) }
                                                .saturation(0.6)
                                                .transition(.move(edge: .top).combined(with: .opacity))
                                        }
                                    }
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                }
                .readableColumn()
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .scrollIndicators(.hidden)
            .background { CanvasBackground() }
            .toolbarVisibility(.hidden, for: .navigationBar)
            .refreshable {
                // Pull down for a habit tip from the owl.
                await MainActor.run { Haptics.owl() }
                try? await Task.sleep(for: .milliseconds(450))
                await MainActor.run { router.show(Toast(message: OwlHabitTips.random())) }
            }
        }
    }
}

extension DayPeriod {
    /// The part of the day it is right now.
    static var now: DayPeriod {
        switch Calendar.current.component(.hour, from: .now) {
        case 4..<12: .morning
        case 12..<17: .afternoon
        default: .evening
        }
    }
}

/// Shown when nothing is scheduled today.
private struct RestDayCard: View {
    var body: some View {
        HStack(spacing: 14) {
            OwlMark(size: 54, happy: true, reactsToTap: false)
            VStack(alignment: .leading, spacing: 3) {
                Text(String(localized: "A rest day"))
                    .font(.allo(size: 20, weight: .heavy, relativeTo: .title3))
                    .tracking(-0.4)
                    .foregroundStyle(StickerTone.lilac.deep)
                Text(String(localized: "Nothing scheduled today. Streaks don't break on rest days."))
                    .font(.allo(.subheadline, .semibold))
                    .foregroundStyle(StickerTone.lilac.deep.opacity(0.75))
            }
            Spacer(minLength: 0)
        }
        .block(.lilac, cornerRadius: 28, padding: 18)
    }
}

/// Gentle, honest habit tips, for anyone who pulls to refresh.
enum OwlHabitTips {
    static let all = [
        String(localized: "🦉 Tip: tie a ritual to something you already do, like after your morning coffee."),
        String(localized: "🦉 Tip: make it small enough that you can't say no. Two pages still counts."),
        String(localized: "🦉 Tip: missed a day? Just do the next one. Never miss twice."),
        String(localized: "🦉 Tip: put the book on your pillow, the shoes by the door. Make it easy to start."),
        String(localized: "🦉 Tip: fewer rituals, kept well, beat many kept sometimes."),
    ]

    static func random() -> String { all.randomElement() ?? all[0] }
}
