import SwiftUI
import SwiftData

/// The top of Today, drawn without a List or a tab bar so the welcome wave
/// can carry the onboarding screen into it. It does nothing on its own: the
/// wave keeps hidden copies of it mounted, and the real Today takes over as
/// soon as the wave has landed.
///
/// The wave's stage spans the whole screen and passes no safe area down, so
/// this lays itself out with the screen's own width and safe area.
struct TodayIntroView: View {
    @Environment(WaveDirector.self) private var waves
    @Query(sort: \Routine.order) private var routines: [Routine]
    @AppStorage("userName") private var userName = ""

    var body: some View {
        let todays = routines.filter { $0.isScheduled(on: .now) }
        GeometryReader { geo in
            let width = geo.size.width
            // Same column as the real Today, so the swap is invisible on iPad too.
            let side = 16 + ReadableLayout.margin(for: width)
            let inner = max(0, width - 2 * side)
            VStack(alignment: .leading, spacing: 0) {
                DayHeaderCard(greeting: TodayView.greeting(for: userName), done: 0, total: todays.count, streak: 0,
                              things: DayThing.pick(from: TimelineEntry.build(tasks: [], routines: routines)), actions: [
                                  PosterAction(symbol: "magnifyingglass", label: "") {},
                                  PosterAction(symbol: "plus", label: "") {},
                                  PosterAction(symbol: "gearshape.fill", label: "") {},
                              ])
                    .frame(width: width)

                if !todays.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        SectionCaps(title: String(localized: "Rituals"), count: String(localized: "\(todays.count) left"), color: .white)
                            .frame(width: inner)
                        HStack(spacing: 10) {
                            ForEach(todays.prefix(4)) { ritual in RitualCard(routine: ritual) {} }
                        }
                    }
                    .padding(.leading, side)
                    .frame(width: width, alignment: .leading)
                    .panel(Color.panel)
                    .padding(.top, 20)
                }
            }
            .padding(.top, waves.insets.top)
            .frame(width: width, height: geo.size.height, alignment: .topLeading)
            .background(alignment: .top) { DayPart.current.harmony.bg.frame(height: waves.insets.top + 40) }
            .clipped()
        }
        .background(Color.canvas)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
