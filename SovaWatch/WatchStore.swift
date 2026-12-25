import SwiftUI
import Observation
import WatchConnectivity
import WatchKit
import WidgetKit

/// The Watch's side of Sova. It shows the last day the iPhone sent, ticks
/// things right away on the wrist, and asks the iPhone to do the real work.
/// Whatever the iPhone sends back always wins.
@MainActor
@Observable
final class WatchStore: NSObject {
    static let shared = WatchStore()

    private(set) var day: WatchDay
    /// False until the iPhone has sent anything at all.
    private(set) var hasData: Bool
    /// Shows the "Day done!" owl. Set when this Watch finishes the day.
    var celebrating = false

    override init() {
        let stored = WatchDayStore.load()
        day = stored ?? .empty
        hasData = stored != nil
        super.init()
    }

    func start() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// A new day from the iPhone.
    func apply(_ newDay: WatchDay) {
        hasData = true
        guard newDay != day else { return }
        day = newDay
        WatchDayStore.save(newDay)
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Taps

    func toggleTask(_ id: String) {
        guard let index = day.tasks.firstIndex(where: { $0.id == id }) else { return }
        // One just added here has no real id until the iPhone answers.
        guard !id.hasPrefix(Self.pending) else { return }
        day.tasks[index].done.toggle()
        day.done += day.tasks[index].done ? 1 : -1
        WKInterfaceDevice.current().play(day.tasks[index].done ? .success : .click)
        changedLocally(finished: day.tasks[index].done)
        send(.toggleTask(id: id))
    }

    func tapRitual(_ id: String) {
        guard let index = day.rituals.firstIndex(where: { $0.id == id }) else { return }
        let wasDone = day.rituals[index].done
        day.rituals[index].advance()
        if day.rituals[index].done != wasDone { day.done += wasDone ? -1 : 1 }
        WKInterfaceDevice.current().play(day.rituals[index].done ? .success : .click)
        changedLocally(finished: day.rituals[index].done)
        send(.tapRitual(id: id))
    }

    /// Ticks whatever Up Next is showing.
    func finishNext() {
        guard let next = day.next else { return }
        // Days stored by an older version have no id: go by the title.
        if let task = day.tasks.first(where: { !$0.done && (next.id == nil ? $0.title == next.title : $0.id == next.id) }) {
            toggleTask(task.id)
        } else if let ritual = day.rituals.first(where: { !$0.done && (next.id == nil ? $0.title == next.title : $0.id == next.id) }) {
            tapRitual(ritual.id)
        }
    }

    func addTask(_ text: String) {
        let title = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        // Shows straight away; the iPhone's answer brings the real task,
        // with the date and time it read from the words.
        day.tasks.insert(WatchTask(id: Self.pending + "\(UUID().uuidString)", title: title, time: nil, marks: "",
                                   tone: "yellow", done: false, overdue: false), at: 0)
        day.total += 1
        WKInterfaceDevice.current().play(.success)
        changedLocally()
        send(.addTask(text: title))
    }

    /// Marks a task the iPhone hasn't confirmed yet.
    private static let pending = "pending-"

    /// `finished` when that tap may have completed the day.
    private func changedLocally(finished: Bool = false) {
        day.refreshNext()
        if finished && day.allDone { celebrating = true }
        WatchDayStore.save(day)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Straight to the iPhone if it's reachable; otherwise queued, and
    /// delivered as soon as it's back.
    private func send(_ action: WatchAction) {
        guard WCSession.isSupported(), let data = action.encoded() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        let payload: [String: Any] = [WatchKeys.action: data]
        if session.isReachable {
            session.sendMessage(payload, replyHandler: { reply in
                let fresh = WatchDay.decode(reply[WatchKeys.day] as? Data)
                Task { @MainActor in
                    if let fresh { WatchStore.shared.apply(fresh) }
                }
            }, errorHandler: { _ in
                WCSession.default.transferUserInfo(payload)
            })
        } else {
            session.transferUserInfo(payload)
        }
    }
}

// MARK: - WCSessionDelegate (called on a background queue)

extension WatchStore: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        let fresh = WatchDay.decode(session.receivedApplicationContext[WatchKeys.day] as? Data)
        Task { @MainActor in
            if let fresh { WatchStore.shared.apply(fresh) }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        let fresh = WatchDay.decode(applicationContext[WatchKeys.day] as? Data)
        Task { @MainActor in
            if let fresh { WatchStore.shared.apply(fresh) }
        }
    }
}
