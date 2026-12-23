import Foundation
import Observation
import UserNotifications

/// The one reminder a day (see .scratch/streak/spec.md), at 19:00 in Rome, offered once after the first concluded challenge.
struct Reminder {
    static let askedKey = "missing-xi:reminder-asked:v1"
    /// The switch on the trophy wall. Missing is on, so a yes given to version 1.1 still holds.
    static let onKey = "missing-xi:reminder-on:v1"
    var defaults: UserDefaults = .standard
    /// Asks iOS for the permission and returns whether it was granted.
    var authorize: () async -> Bool = { (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false }
    var schedule: () -> Void = Self.reschedule

    /// True only the first time: asking is recorded at once, so neither a yes nor a no brings it back.
    func shouldAsk() -> Bool {
        guard !defaults.bool(forKey: Self.askedKey) else { return false }
        defaults.set(true, forKey: Self.askedKey)
        return true
    }

    /// The yes: the iOS permission is requested only now.
    func accept() async {
        guard await authorize() else { return }
        defaults.set(true, forKey: Self.onKey)
        schedule()
    }

    enum Permission { case notAsked, granted, denied }

    static func permission() async -> Permission {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: .notAsked
        case .denied: .denied
        default: .granted
        }
    }

    private var wanted: Bool { defaults.object(forKey: Self.onKey) as? Bool ?? true }

    func isOn(_ permission: Permission) -> Bool { permission == .granted && wanted }

    /// The switch was touched. True when only the iOS settings can turn the reminder on.
    func turn(_ on: Bool, _ permission: Permission) async -> Bool {
        // Who found the switch does not need the question after the first challenge.
        defaults.set(true, forKey: Self.askedKey)
        switch permission {
        case .notAsked: await accept()
        case .granted:
            defaults.set(on, forKey: Self.onKey)
            schedule()
        // Already on when they come back with the permission.
        case .denied: defaults.set(true, forKey: Self.onKey)
        }
        return permission == .denied
    }

    struct Notice: Equatable {
        let date: String
        let body: String
        var id: String { "sfida-\(date)" }
    }

    /// Tonight and the 14 days after, so the notices stop by themselves when the app is left alone.
    private static func window(from today: String) -> [String] { Array(sequence(first: today, next: ChallengeFiles.day(after:)).prefix(15)) }

    /// 19:00 in Rome, wherever the phone is: the challenge changes at midnight there. The years are ours even if the phone counts others, like the Buddhist ones in Thailand.
    private static func evening(of date: String) -> DateComponents {
        let day = date.split(separator: "-").compactMap { Int($0) }
        return DateComponents(calendar: Calendar(identifier: .gregorian), timeZone: ChallengeFiles.rome, year: day[0], month: day[1], day: day[2], hour: 19, minute: 0)
    }

    /// Another question each day, in turn, or a spare one when the challenge has no answer. The scorers and the 10, often missing, are never one after the other.
    static func question(_ challenge: Challenge) -> String {
        let players = challenge.lines.flatMap(\.players)
        let day = (try? Date(challenge.date, strategy: .iso8601.year().month().day()))?.timeIntervalSince1970 ?? 0
        switch Int(day / 86_400) % 4 {
        case 0: return "chi c'era in porta?"
        case 1 where players.contains { $0.goals > 0 }: return "chi ha segnato?"
        case 2 where challenge.lines.contains { $0.role == "attaccante" }: return "chi giocava in attacco?"
        case 3 where players.contains { $0.jersey == "10" }: return "chi aveva il 10?"
        default: return "quanti titolari ricordi?"
        }
    }

    /// One notice a day: tonight only before 19:00 and with today's challenge still to conclude. `days` is the streak still standing on a day.
    static func notices(now: Date, on: Bool, concluded: Bool, challenge: (String) -> Challenge?, days: (String) -> Int) -> [Notice] {
        guard on else { return [] }
        let dates = window(from: ChallengeFiles.today(now: now))
        let evening = evening(of: dates[0]).date!
        return dates.dropFirst(concluded || now >= evening ? 1 : 0).map { date in
            let streak = days(date)
            // Only the challenges already downloaded can be named.
            let match = challenge(date).map { "\($0.home.name)-\($0.away.name) \($0.matchDate.prefix(4)), formazione \($0.quizTeam.name): \(question($0))" }
            return Notice(date: date, body: (match ?? "La sfida di oggi ti aspetta.") + (streak > 0 ? " Continua la tua streak di \(Streak.daysLabel(streak))." : ""))
        }
    }

    static func request(_ notice: Notice) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = "Missing XI"
        content.body = notice.body
        return UNNotificationRequest(identifier: notice.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: evening(of: notice.date), repeats: false))
    }

    /// The notices to take away, by name: the evenings without one and, from version 1.1, «daily» and «streak».
    static func unused(today: String, notices: [Notice]) -> [String] {
        ["daily", "streak"] + window(from: today).map { Notice(date: $0, body: "").id }.filter { id in !notices.contains { $0.id == id } }
    }

    /// Writes the notices again from what the phone knows now. Without the permission iOS drops them.
    static func reschedule() {
        let now = Date.now, today = ChallengeFiles.today(now: now), streak = Streak.shared
        let concluded = streak.isConcluded(today)
        let notices = notices(now: now, on: Reminder().wanted, concluded: concluded, challenge: { ChallengeFiles.saved($0) }, days: streak.days)
        let center = UNUserNotificationCenter.current()
        // Never all of them: the removal is not immediate and could take the ones just added.
        center.removePendingNotificationRequests(withIdentifiers: unused(today: today, notices: notices))
        if concluded { center.removeAllDeliveredNotifications() }
        for notice in notices { center.add(request(notice)) }
    }
}

/// The taps on the notice, which brings to the match it names wherever the app was left.
@Observable final class NoticeTap: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NoticeTap()
    private(set) var count = 0

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler done: @escaping () -> Void) {
        count += 1
        done()
    }
}
