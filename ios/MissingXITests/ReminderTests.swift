import Foundation
import Testing
import UserNotifications
@testable import MissingXI

private final class Fixtures {}

@Suite struct ReminderTests {
    private func reminder(granted: Bool, log: Log) -> Reminder {
        Reminder(defaults: UserDefaults(suiteName: UUID().uuidString)!,
                 authorize: { log.asked += 1; return granted }, schedule: { log.scheduled += 1 })
    }
    final class Log: @unchecked Sendable { var asked = 0, scheduled = 0 }

    @Test func asksOnlyOnTheFirstConclusion() {
        let r = reminder(granted: true, log: Log())
        #expect(r.shouldAsk())
        #expect(!r.shouldAsk())
    }

    @Test func iosPermissionIsRequestedOnlyAfterYes() async {
        let log = Log()
        let r = reminder(granted: true, log: log)
        #expect(r.shouldAsk())
        #expect(log.asked == 0)
        await r.accept()
        #expect(log.asked == 1 && log.scheduled == 1)
        #expect(!r.shouldAsk())
    }

    @Test func aDeniedPermissionSchedulesNothing() async {
        let log = Log()
        await reminder(granted: false, log: log).accept()
        #expect(log.asked == 1 && log.scheduled == 0)
    }

    // The switch on the trophy wall

    @Test func theSwitchFollowsThePermission() {
        let r = reminder(granted: true, log: Log())
        #expect(!r.isOn(.notAsked) && r.isOn(.granted) && !r.isOn(.denied))
    }

    @Test func turningItOffIsRemembered() async {
        let log = Log()
        let r = reminder(granted: true, log: log)
        #expect(await r.turn(false, .granted) == false)
        #expect(!r.isOn(.granted) && log.scheduled == 1)
        #expect(await r.turn(true, .granted) == false)
        #expect(r.isOn(.granted) && log.scheduled == 2 && log.asked == 0)
    }

    @Test func turningItOnAsksIOSOnlyOnce() async {
        let log = Log()
        let r = reminder(granted: true, log: log)
        _ = await r.turn(false, .granted)
        #expect(await r.turn(true, .notAsked) == false)
        #expect(log.asked == 1 && log.scheduled == 2 && r.isOn(.granted))
        // The question after the first challenge would be a second one.
        #expect(!r.shouldAsk())
    }

    @Test func aDeniedPermissionOpensTheSettings() async {
        let log = Log()
        let r = reminder(granted: false, log: log)
        _ = await r.turn(false, .granted)
        #expect(await r.turn(true, .denied))
        #expect(log.asked == 0)
        // Back from the settings with the permission, it is already on.
        #expect(r.isOn(.granted))
    }

    // The notices

    /// The challenge of 22 November 2026 moved to `date`, with a fact of its file changed into another.
    private func challenge(_ date: String, _ fact: String = "", _ other: String = "") throws -> Challenge {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "2026-11-22", withExtension: "json"))
        var file = try String(contentsOf: url, encoding: .utf8).replacing(#""date":"2026-11-22""#, with: #""date":"\#(date)""#)
        if !fact.isEmpty { file = file.replacing(fact, with: other) }
        return try ChallengeFiles.decode(Data(file.utf8))
    }

    private func notices(_ now: String, on: Bool = true, concluded: Bool = false, days: (String) -> Int = { _ in 0 }) throws -> [Reminder.Notice] {
        Reminder.notices(now: try Date(now, strategy: .iso8601), on: on, concluded: concluded, challenge: { _ in nil }, days: days)
    }

    @Test func theQuestionTurnsEveryDay() throws {
        let questions = try (22...26).map { Reminder.question(try challenge("2026-11-\($0)")) }
        #expect(questions == ["chi aveva il 10?", "chi c'era in porta?", "chi ha segnato?", "chi giocava in attacco?", "chi aveva il 10?"])
    }

    @Test func aMissingAnswerHasASpareQuestion() throws {
        let spare = "quanti titolari ricordi?"
        #expect(Reminder.question(try challenge("2026-11-22", #""jersey":"10""#, #""jersey":"20""#)) == spare)
        #expect(Reminder.question(try challenge("2026-11-24", #""goals":1"#, #""goals":0"#)) == spare)
        #expect(Reminder.question(try challenge("2026-11-25", #""role":"attaccante""#, #""role":"trequartista""#)) == spare)
    }

    @Test(arguments: [(5, " Continua la tua streak di 5 giorni."), (1, " Continua la tua streak di 1 giorno."), (0, "")])
    func theBodyNamesTheMatchAndTheLivingStreak(days: Int, ending: String) throws {
        let match = try challenge("2026-11-23")
        let notices = Reminder.notices(now: try Date("2026-11-23T08:00:00Z", strategy: .iso8601), on: true, concluded: false,
                                       challenge: { $0 == match.date ? match : nil }, days: { _ in days })
        #expect(notices[0] == .init(date: "2026-11-23", body: "AC Milan-Inter 2009, formazione Inter: chi c'era in porta?" + ending))
        // Not downloaded yet.
        #expect(notices[1] == .init(date: "2026-11-24", body: "La sfida di oggi ti aspetta." + ending))
    }

    @Test func eachNoticeAsksForTheStreakOfItsOwnDay() throws {
        let named = try notices("2026-11-22T08:00:00Z", days: { $0 <= "2026-11-24" ? 3 : 0 }).filter { $0.body.contains("streak") }
        #expect(named.map(\.date) == ["2026-11-22", "2026-11-23", "2026-11-24"])
    }

    @Test func oneNoticeADayForTonightAndTheFourteenDaysAfter() throws {
        let dates = try notices("2026-11-22T08:00:00Z").map(\.date)
        #expect(dates.count == 15 && Set(dates).count == 15)
        #expect(dates.first == "2026-11-22" && dates.last == "2026-12-06")
    }

    /// 19:00 in Rome is 18:00 in London in November, and the phone's own time does not matter.
    @Test func nothingTonightOnceConcludedOrAfterSeven() throws {
        #expect(try notices("2026-11-22T17:59:00Z").first?.date == "2026-11-22")
        #expect(try notices("2026-11-22T18:00:00Z").first?.date == "2026-11-23")
        #expect(try notices("2026-11-22T08:00:00Z", concluded: true).first?.date == "2026-11-23")
        // Past midnight in Rome it is already the day after.
        #expect(try notices("2026-11-22T23:30:00Z").first?.date == "2026-11-23")
    }

    /// «daily» and «streak» are the notices of version 1.1: left there, all three would ring.
    @Test func theOldNoticesAndTheUselessOnesAreRemoved() throws {
        let left = try notices("2026-11-22T08:00:00Z", concluded: true)
        #expect(Reminder.unused(today: "2026-11-22", notices: left) == ["daily", "streak", "sfida-2026-11-22"])
    }

    @Test func nothingIsLeftWithTheSwitchOff() throws {
        let none = try notices("2026-11-22T08:00:00Z", on: false)
        #expect(none.isEmpty)
        let removed = Reminder.unused(today: "2026-11-22", notices: none)
        #expect(removed.count == 17 && removed.contains("sfida-2026-11-22") && removed.contains("sfida-2026-12-06"))
    }

    @Test func itRingsOnceAtSevenInTheEveningInRome() throws {
        func trigger(_ date: String) throws -> UNCalendarNotificationTrigger {
            try #require(Reminder.request(.init(date: date, body: "")).trigger as? UNCalendarNotificationTrigger)
        }
        #expect(try trigger("2090-01-15").nextTriggerDate() == Date("2090-01-15T18:00:00Z", strategy: .iso8601))
        #expect(try trigger("2090-07-15").nextTriggerDate() == Date("2090-07-15T17:00:00Z", strategy: .iso8601))
        #expect(try !trigger("2090-01-15").repeats)
        // Left out, iOS would read the date with the phone's own calendar and time zone: in the Buddhist year 2090 it is long gone.
        let when = try trigger("2090-01-15").dateComponents
        #expect(when.calendar?.identifier == .gregorian)
        #expect(when.timeZone == ChallengeFiles.rome)
        let request = Reminder.request(.init(date: "2090-01-15", body: "La sfida di oggi ti aspetta."))
        #expect(request.identifier == "sfida-2090-01-15" && request.content.title == "Missing XI" && request.content.body == "La sfida di oggi ti aspetta.")
    }

    /// The tests run inside the app, so this is the delegate it set at launch.
    @Test @MainActor func aTapOnTheNoticeIsHeard() throws {
        let app = try #require(UNUserNotificationCenter.current().delegate)
        let empty = try NSKeyedArchiver.archivedData(withRootObject: "", requiringSecureCoding: true)
        let response = try #require(UNNotificationResponse(coder: NSKeyedUnarchiver(forReadingFrom: empty)))
        let taps = NoticeTap.shared.count
        var done = false
        app.userNotificationCenter?(.current(), didReceive: response) { done = true }
        #expect(NoticeTap.shared.count == taps + 1 && done)
    }
}
