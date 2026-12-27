import Foundation
import SwiftData
import UserNotifications
import WidgetKit

/// A notification at a task's time (or a few minutes before, per Settings).
enum TaskAlerts {
    private static var center: UNUserNotificationCenter { .current() }

    static func schedule(_ task: TaskItem) {
        center.removePendingNotificationRequests(withIdentifiers: [task.alertID])
        guard !task.isDone, task.hasTime, let due = task.dueDate else { return clearDelivered(task) }
        let offset = SovaSettings.alertOffset
        let fire = due.addingTimeInterval(-Double(offset) * 60)
        // Already announced and still open: leave what's on the Lock Screen.
        guard fire > .now else { return }
        clearDelivered(task)

        let content = UNMutableNotificationContent()
        content.title = task.title
        let time = due.formatted(date: .omitted, time: .shortened)
        content.body = offset == 0
            ? String(localized: "It's \(time). Time for this one!")
            : String(localized: "Coming up at \(time).")
        content.sound = .default
        content.threadIdentifier = "sova.tasks"
        content.categoryIdentifier = NotificationActions.taskCategory
        content.userInfo = ["taskID": task.alertID]
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        center.add(UNNotificationRequest(identifier: task.alertID, content: content, trigger: trigger))
    }

    /// The same alert again in a while, without moving the task.
    static func snooze(_ task: TaskItem, minutes: Int) {
        cancel(task)
        let content = UNMutableNotificationContent()
        content.title = task.title
        content.body = String(localized: "Snoozed reminder. Ready now?")
        content.sound = .default
        content.threadIdentifier = "sova.tasks"
        content.categoryIdentifier = NotificationActions.taskCategory
        content.userInfo = ["taskID": task.alertID]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: Double(minutes) * 60, repeats: false)
        center.add(UNNotificationRequest(identifier: task.alertID, content: content, trigger: trigger))
    }

    static func cancel(_ task: TaskItem) {
        center.removePendingNotificationRequests(withIdentifiers: [task.alertID])
        clearDelivered(task)
    }

    /// Takes an alert that already arrived off the Lock Screen.
    private static func clearDelivered(_ task: TaskItem) {
        center.removeDeliveredNotifications(withIdentifiers: [task.alertID])
    }

    /// Asks once, the first time someone gives a task a time.
    static func requestPermissionIfNeeded() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    /// Rebuilds pending alerts for the next upcoming timed tasks. iOS keeps
    /// at most 64 pending notifications, so only the soonest are scheduled.
    static func resync(in context: ModelContext) async {
        let pending = await center.pendingNotificationRequests()
        // Snoozed alerts (a time-interval trigger) stay, but only while their
        // task is still open; everything else is rebuilt below.
        let open = Set(((try? context.fetch(FetchDescriptor<TaskItem>(predicate: #Predicate { !$0.isDone }))) ?? []).map(\.alertID))
        let ours = pending.filter { $0.identifier.hasPrefix("sova.task.") }
        let snoozed = Set(ours.filter { $0.trigger is UNTimeIntervalNotificationTrigger && open.contains($0.identifier) }
            .map(\.identifier))
        center.removePendingNotificationRequests(withIdentifiers: ours.map(\.identifier).filter { !snoozed.contains($0) })
        let now = Date.now
        let descriptor = FetchDescriptor<TaskItem>(predicate: #Predicate<TaskItem> { !$0.isDone && $0.hasTime })
        let tasks = ((try? context.fetch(descriptor)) ?? [])
            .filter { ($0.dueDate ?? .distantPast) > now }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
        // Rituals and the morning and evening check-ins keep a share of
        // iOS's 64 pending notifications.
        for task in tasks.prefix(64 - RitualReminders.budget - 12) where !snoozed.contains(task.alertID) { schedule(task) }
    }
}

/// After anything changes: refresh widgets and the overdue badge.
enum SovaRefresh {
    /// Writes any pending changes to disk first, so the widgets and Siri,
    /// which read the store from their own process, see them.
    static func changed(_ context: ModelContext?) {
        if let context, context.hasChanges { try? context.save() }
        if SovaStore.isExtension { SovaSettings.shared.set(true, forKey: SovaSettings.Key.changedOutside) }
        WidgetCenter.shared.reloadAllTimelines()
        if let context { RitualReminders.resync(in: context) }
        updateBadge(context)
    }

    static func updateBadge(_ context: ModelContext?) {
        var count = 0
        if SovaSettings.badgeOverdue, let context {
            let descriptor = FetchDescriptor<TaskItem>(predicate: #Predicate<TaskItem> { !$0.isDone && $0.dueDate != nil })
            count = ((try? context.fetch(descriptor)) ?? []).filter(\.isOverdue).count
        }
        UNUserNotificationCenter.current().setBadgeCount(count)
    }
}
