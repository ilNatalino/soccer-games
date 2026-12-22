import Foundation
import Observation

/// The challenges of the day won in a row with eleven out of eleven, saved on the phone.
@Observable final class Streak {
    static let shared = Streak()

    private struct Saved: Codable {
        var current = 0
        var record = 0
        var lastWin = ""
    }

    /// What is on screen: it catches up with the save only at `refresh`, once the flips are over.
    private(set) var current = 0
    private(set) var record = 0
    private(set) var wonToday = false

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let today: () -> String
    @ObservationIgnored private let dates: () -> [String]
    /// Sets the evening notice, or removes it with nil.
    @ObservationIgnored private let notify: ((days: Int, date: String)?) -> Void
    private static let key = "missing-xi:streak:v1"

    init(defaults: UserDefaults = .standard,
         today: @escaping () -> String = { ChallengeFiles.today() },
         dates: @escaping () -> [String] = { ChallengeFiles.savedDates() },
         notify: @escaping ((days: Int, date: String)?) -> Void = Reminder.scheduleStreak) {
        self.defaults = defaults
        self.today = today
        self.dates = dates
        self.notify = notify
        refresh()
    }

    private var saved: Saved {
        get { defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } ?? Saved() }
        set { defaults.set(try? JSONEncoder().encode(newValue), forKey: Self.key) }
    }

    /// The streak still standing on `day`: no challenge between the last win and then was skipped.
    // shortcut: a day published late counts as skipped, record each file's publication if the calendar ever runs dry.
    private func standing(_ saved: Saved, on day: String) -> Int {
        dates().contains { $0 > saved.lastWin && $0 < day } ? 0 : saved.current
    }

    /// Eleven out of eleven on `date`; only today's challenge counts, and only once.
    func won(_ date: String) {
        var saved = saved
        guard date == today(), date != saved.lastWin else { return }
        saved.current = standing(saved, on: date) + 1
        saved.record = max(saved.record, saved.current)
        saved.lastWin = date
        self.saved = saved
        remind()
    }

    /// A name of the challenge of `date` was revealed: eleven out of eleven is out of reach.
    func lost(_ date: String) {
        guard date == today() else { return }
        saved.current = 0
        remind()
    }

    func refresh() {
        let saved = saved, today = today()
        current = standing(saved, on: today)
        record = saved.record
        wonToday = saved.lastWin == today
    }

    /// Also called when the notifications are allowed: iOS drops a notice set before.
    func remind() {
        let saved = saved
        guard saved.current > 0 else { return notify(nil) }
        notify((saved.current, dates().filter { $0 > saved.lastWin }.min() ?? ChallengeFiles.day(after: saved.lastWin)))
    }

    /// At zero today's challenge may be already lost, so nothing is said of it.
    var spokenLabel: String {
        "Streak: \(Self.daysLabel(current))" + (wonToday ? ", sfida di oggi vinta" : current > 0 ? ", sfida di oggi da vincere" : "")
    }

    static func daysLabel(_ count: Int) -> String { count == 1 ? "1 giorno" : "\(count) giorni" }
}
