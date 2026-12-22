import Foundation
import UserNotifications

/// The daily 9:00 reminder, offered once after the first concluded challenge, and the evening notice of the streak.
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

    /// One notice at a time: each win moves it to the next challenge, nil removes it. Without the permission iOS drops it.
    static func scheduleStreak(_ notice: (days: Int, date: String)?) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["streak"])
        center.removeDeliveredNotifications(withIdentifiers: ["streak"])
        if let notice { center.add(streakNotice(days: notice.days, date: notice.date)) }
    }

    /// At 20:00 in Rome, wherever the phone is: the challenge ends four hours later.
    static func streakNotice(days: Int, date: String) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = "Missing XI"
        content.body = "Hai 4 ore per salvare la tua streak di \(Streak.daysLabel(days))."
        let day = date.split(separator: "-").compactMap { Int($0) }
        let evening = DateComponents(timeZone: ChallengeFiles.rome, year: day[0], month: day[1], day: day[2], hour: 20, minute: 0)
        return UNNotificationRequest(identifier: "streak", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: evening, repeats: false))
    }
}
