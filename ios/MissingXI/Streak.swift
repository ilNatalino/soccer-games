import Foundation
import Observation

/// The challenges of the day concluded in a row, and the jokers that cover the skipped days (see .scratch/streak/spec.md), saved on the phone. Each game has its own.
@Observable final class Streak {
    /// Missing XI's, the only one with a reminder.
    static let shared = Streak(changed: Reminder.reschedule)
    /// Identikit's.
    static let player = Streak(key: "giocatore:streak:v1", perfect: "al primo tentativo", dates: { ChallengeFiles.savedDates(in: ChallengeFiles.playerFolder) })
    static let maxJokers = 2

    /// Today's challenge: `empty` is concluded with no name guessed, so it does not count.
    enum Day { case open, done, perfect, empty }

    /// The optionals are missing from a save of version 1.1: as required values they would throw the whole streak away.
    private struct Saved: Codable {
        var current = 0
        var record = 0
        /// The last day that counted.
        var lastWin = ""
        var jokers: Int?
        /// Everything guessed on `lastWin`: eleven out of eleven, the only way to count in version 1.1.
        var perfect: Bool?
        /// `lastWin` brought a joker.
        var earned: Bool?
        /// The last day concluded, whether it counted or not.
        var lastConcluded: String?
    }

    /// What is on screen: it catches up with the save only at `refresh`, once the flips are over.
    private(set) var current = 0
    private(set) var record = 0
    private(set) var jokers = 0
    /// The jokers covering the days skipped since the last one that counted.
    private(set) var usedJokers = 0
    private(set) var day = Day.open
    /// Today's challenge brought a joker.
    private(set) var earnedJoker = false

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let today: () -> String
    @ObservationIgnored private let dates: () -> [String]
    /// Told after every challenge of the day concluded.
    @ObservationIgnored private let changed: () -> Void
    @ObservationIgnored private let key: String
    /// How VoiceOver tells a perfect challenge.
    @ObservationIgnored private let perfect: String

    init(key: String = "missing-xi:streak:v1",
         perfect: String = "con 11 su 11",
         defaults: UserDefaults = .standard,
         today: @escaping () -> String = { ChallengeFiles.today() },
         dates: @escaping () -> [String] = { ChallengeFiles.savedDates() },
         changed: @escaping () -> Void = {}) {
        self.key = key
        self.perfect = perfect
        self.defaults = defaults
        self.today = today
        self.dates = dates
        self.changed = changed
        refresh()
    }

    private var saved: Saved {
        get { defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } ?? Saved() }
        set { defaults.set(try? JSONEncoder().encode(newValue), forKey: key) }
    }

    /// The streak on `day` if nothing more is played: each skipped day takes a joker, and with too few of them it ends and the jokers stay.
    // shortcut: a day published late counts as skipped, record each file's publication if the calendar ever runs dry.
    private func standing(_ saved: Saved, on day: String, expecting unknown: [String] = []) -> (days: Int, jokers: Int, used: Int) {
        let skipped = Set((dates() + unknown).filter { $0 > saved.lastWin && $0 < day }).count
        let jokers = saved.jokers ?? 0
        guard saved.current > 0, skipped <= jokers else { return (0, jokers, 0) }
        return (saved.current, jokers - skipped, skipped)
    }

    /// The challenge of `date` has no shirt left to play. It counts with at least one name guessed, only on its day and only once.
    func concluded(_ date: String, guessed: Int, of total: Int) {
        guard date == today(), !isConcluded(date) else { return }
        var saved = saved
        if guessed > 0 {
            let before = standing(saved, on: date)
            saved.current = before.days + 1
            saved.record = max(saved.record, saved.current)
            saved.lastWin = date
            saved.perfect = guessed == total
            let earned = saved.current % 7 == 0 && before.jokers < Self.maxJokers
            saved.earned = earned
            saved.jokers = before.jokers + (earned ? 1 : 0)
        }
        saved.lastConcluded = date
        self.saved = saved
        changed()
    }

    func refresh() {
        let saved = saved, today = today()
        (current, jokers, usedJokers) = standing(saved, on: today)
        record = saved.record
        let counted = saved.lastWin == today
        day = counted ? (saved.perfect ?? true ? .perfect : .done) : isConcluded(today) ? .empty : .open
        earnedJoker = counted && saved.earned == true
    }

    // Read from the save, not from the screen: the reminder is set again before the flips are over.

    /// The days still in a row on `day` if nothing more is played.
    func days(on day: String) -> Int {
        // The days not downloaded yet have a challenge too: those ahead and, with no network, those just gone by.
        let unknown = min(today(), ChallengeFiles.day(after: dates().max() ?? today()))
        return standing(saved, on: day, expecting: sequence(first: unknown, next: ChallengeFiles.day(after:)).prefix { $0 < day }).days
    }

    func isConcluded(_ date: String) -> Bool { [saved.lastConcluded, saved.lastWin].contains(date) }

    /// Until today's challenge is concluded.
    var jokerNotice: String? {
        guard day == .open, usedJokers > 0 else { return nil }
        return (usedJokers == 1 ? "Un jolly ha salvato la tua streak." : "\(usedJokers) jolly hanno salvato la tua streak.")
            + (jokers == 0 ? " Non te ne restano." : " Te ne resta \(jokers).")
    }

    /// Once the challenge that brought a joker is concluded, for the rest of that day.
    var earnedNotice: String? { earnedJoker ? "Hai un jolly in più: salva la streak se salti un giorno o non indovini nessuno." : nil }

    var spokenLabel: String {
        let today = switch day {
        case .open: ", sfida di oggi da concludere"
        case .done: ", sfida di oggi fatta"
        case .perfect: ", sfida di oggi fatta \(perfect)"
        case .empty: ""
        }
        return "Streak: \(Self.daysLabel(current))\(today)"
    }

    static func daysLabel(_ count: Int) -> String { count == 1 ? "1 giorno" : "\(count) giorni" }
}
