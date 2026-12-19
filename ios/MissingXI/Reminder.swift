import Foundation
import UserNotifications

/// The daily 9:00 reminder, offered once after the first concluded challenge.
struct Reminder {
    static let askedKey = "missing-xi:reminder-asked:v1"
    var defaults: UserDefaults = .standard
    /// Asks iOS for the permission and returns whether it was granted.
    var authorize: () async -> Bool = { (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false }
    var schedule: () -> Void = Self.scheduleDaily

    /// True only the first time: asking is recorded at once, so neither a yes nor a no brings it back.
    func shouldAsk() -> Bool {
        guard !defaults.bool(forKey: Self.askedKey) else { return false }
        defaults.set(true, forKey: Self.askedKey)
        return true
    }

    /// The yes: the iOS permission is requested only now.
    func accept() async {
        if await authorize() { schedule() }
    }

    static func scheduleDaily() {
        let content = UNMutableNotificationContent()
        content.title = "Missing XI"
        content.body = "La sfida di oggi ti aspetta."
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 9, minute: 0), repeats: true)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "daily", content: content, trigger: trigger))
    }
}
