import SwiftUI
import Observation

enum AppTab: Hashable {
    case today, tasks, goals, routines, insights
    /// The separated "+" button in the tab bar. Selecting it opens the
    /// right creator for the tab you were on, then snaps back.
    case create
}

/// Which sheet is presented. Lives at the root so any screen, and the
/// bottom accessory, can open one.
enum EditorSheet: Identifiable {
    case quickTask
    case newTask(Goal?)
    case newGoal
    case newRoutine
    case task(TaskItem)
    case goal(Goal)
    case routine(Routine)
    case plus(PlusReason)
    case search

    var id: String {
        switch self {
        case .quickTask: "quick-task"
        case .newTask(let goal): "new-task-" + (goal.map { String(ObjectIdentifier($0).hashValue) } ?? "none")
        case .newGoal: "new-goal"
        case .newRoutine: "new-routine"
        case .task(let t): "task-\(ObjectIdentifier(t).hashValue)"
        case .goal(let g): "goal-\(ObjectIdentifier(g).hashValue)"
        case .routine(let r): "routine-\(ObjectIdentifier(r).hashValue)"
        case .plus(let reason): "plus-\(reason.rawValue)"
        case .search: "search"
        }
    }
}

/// A short message with an optional Undo, shown in the bottom accessory.
struct Toast: Identifiable, Equatable {
    let id = UUID()
    let message: String
    let undo: (() -> Void)?

    init(message: String, undo: (() -> Void)? = nil) {
        self.message = message
        self.undo = undo
    }

    static func == (a: Toast, b: Toast) -> Bool { a.id == b.id }
}

@MainActor
@Observable
final class AppRouter {
    var tab: AppTab = .today
    var sheet: EditorSheet?
    /// Text for quick capture to start from, such as a search with no results.
    var captureDraft = ""
    /// Kept current by the tab view, for the free-plan limits.
    var routineCount = 0
    var activeGoalCount = 0
    /// A badge just earned: shows the unlock moment.
    var unlockedBadge: Badge?
    var badgeCollection: (earned: Int, total: Int) = (0, 0)
    /// Badges earned but not looked at yet (the Insights tab badge).
    var newBadges = 0

    var newRoutineSheet: EditorSheet {
        PlusGate.canAddRitual(existing: routineCount) ? .newRoutine : .plus(.rituals)
    }
    var newGoalSheet: EditorSheet {
        PlusGate.canAddGoal(existing: activeGoalCount) ? .newGoal : .plus(.goals)
    }
    private(set) var toast: Toast?

    func createAction(from tab: AppTab) -> EditorSheet {
        switch tab {
        case .goals: newGoalSheet
        case .routines: newRoutineSheet
        default: .quickTask
        }
    }

    var primaryCreateAction: EditorSheet {
        switch tab {
        case .goals: newGoalSheet
        case .routines: newRoutineSheet
        default: .quickTask
        }
    }

    var primaryCreateTitle: String {
        switch tab {
        case .goals: String(localized: "New Goal")
        case .routines: String(localized: "New Routine")
        default: String(localized: "New Task")
        }
    }

    func show(_ toast: Toast) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { self.toast = toast }
        let id = toast.id
        Task { @MainActor in
            // Long lines from the owl stay up long enough to read.
            try? await Task.sleep(for: .seconds(min(max(4, Double(toast.message.count) / 14), 8)))
            if self.toast?.id == id { self.dismissToast() }
        }
    }

    func dismissToast() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { toast = nil }
    }
}
