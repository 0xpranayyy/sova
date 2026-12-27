import Foundation
import SwiftData

/// Ticking and unticking. The app, the widgets, the Watch and notifications
/// all go through these two, so a repeating task behaves the same everywhere.
extension TaskItem {
    /// How long a ticked task stays in its place before it tidies itself away.
    static let settleTime: TimeInterval = 1

    /// Ticked a moment ago, so it's still shown where it was.
    var justFinished: Bool {
        guard isDone, let completedAt else { return false }
        return abs(completedAt.timeIntervalSinceNow) < Self.settleTime
    }

    /// A daily task waiting for another day. Today's part is done, so it
    /// doesn't count as something left to do.
    var isNextRound: Bool {
        guard repeatRule == .daily || repeatRule == .weekdays, let dueDate else { return false }
        return dueDate >= Date.now.endOfDay
    }

    /// Ticks the task. A repeating one hands its repeat on to the next
    /// occurrence, which is returned.
    @discardableResult
    func complete() -> TaskItem? {
        guard !isDone else { return nil }
        toggle()
        TaskAlerts.schedule(self)
        return spawnNextOccurrence()
    }

    /// Unticks the task, and takes back the next occurrence ticking created.
    func reopen() {
        guard isDone else { return }
        if repeatRule == .none, let finished = completedAt, let context = modelContext {
            let open = (try? context.fetch(FetchDescriptor<TaskItem>(predicate: #Predicate { !$0.isDone }))) ?? []
            let spawned = open.first { other in
                other !== self && other.repeatRule != .none && other.title == title && other.goal == goal
                    && abs(other.createdAt.timeIntervalSince(finished)) < 3
            }
            if let spawned {
                repeatRaw = spawned.repeatRaw
                TaskAlerts.cancel(spawned)
                context.delete(spawned)
            }
        }
        toggle()
        TaskAlerts.schedule(self)
    }

    private func spawnNextOccurrence() -> TaskItem? {
        let rule = repeatRule
        guard rule != .none, let due = dueDate, let nextDue = rule.next(after: due),
              let context = modelContext else { return nil }
        repeatRaw = RepeatRule.none.rawValue
        // Never two of the same: if that day already has this task, it carries on alone.
        let open = (try? context.fetch(FetchDescriptor<TaskItem>(predicate: #Predicate { !$0.isDone }))) ?? []
        let exists = open.contains { other in
            other !== self && other.title == title && other.goal == goal && other.repeatRule == rule
                && (other.dueDate?.isSameDay(as: nextDue) ?? false)
        }
        guard !exists else { return nil }
        let next = TaskItem(title: title, notes: notes, dueDate: nextDue, hasTime: hasTime,
                            priority: priority, accent: accent, goal: goal)
        next.repeatRaw = rule.rawValue
        next.checklist = checklist.map { ChecklistItem(title: $0.title) }
        context.insert(next)
        TaskAlerts.schedule(next)
        return next
    }
}
