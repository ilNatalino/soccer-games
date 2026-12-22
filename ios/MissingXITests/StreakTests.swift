import Foundation
import Testing
import UserNotifications
@testable import MissingXI

private final class Fixtures {}

@MainActor struct StreakTests {
    /// The day, the published challenges and the notice the streak sees, all set by the test.
    private final class World {
        var today = "2026-11-22"
        var dates = (20...30).map { "2026-11-\($0)" }
        var notice: (days: Int, date: String)?
    }
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!
    private let world = World()

    private func streak() -> Streak {
        Streak(defaults: defaults, today: { [world] in world.today }, dates: { [world] in world.dates }, notify: { [world] in world.notice = $0 })
    }

    private func win(_ streak: Streak, _ dates: String...) {
        for date in dates { world.today = date; streak.won(date) }
        streak.refresh()
    }

    @Test func winsOnConsecutiveDaysAddUpAndSurviveARestart() {
        win(streak(), "2026-11-22", "2026-11-23")
        let reopened = streak()
        #expect(reopened.current == 2 && reopened.record == 2 && reopened.wonToday)
        #expect(reopened.spokenLabel == "Streak: 2 giorni, sfida di oggi vinta")

        world.today = "2026-11-24"
        reopened.refresh()
        #expect(reopened.current == 2 && !reopened.wonToday)
        #expect(reopened.spokenLabel == "Streak: 2 giorni, sfida di oggi da vincere")
    }

    @Test func aSkippedDayBreaksItButKeepsTheRecord() {
        let streak = streak()
        win(streak, "2026-11-22", "2026-11-23")
        world.today = "2026-11-25"
        streak.refresh()
        #expect(streak.current == 0 && streak.record == 2)
        win(streak, "2026-11-25")
        #expect(streak.current == 1 && streak.record == 2)
    }

    @Test func aDayWithNoChallengeDoesNotBreakIt() {
        world.dates.removeAll { $0 == "2026-11-23" }
        let streak = streak()
        win(streak, "2026-11-22", "2026-11-24")
        #expect(streak.current == 2)
    }

    /// Back after days away: the skipped days' files arrive only with the download.
    @Test func theDownloadOfSkippedDaysBreaksIt() {
        world.dates = ["2026-11-22"]
        let streak = streak()
        win(streak, "2026-11-22")
        world.today = "2026-11-25"
        streak.refresh()
        #expect(streak.current == 1)
        world.dates += ["2026-11-23", "2026-11-24", "2026-11-25"]
        streak.refresh()
        #expect(streak.current == 0)
    }

    @Test func aPastChallengeChangesNothing() {
        let streak = streak()
        win(streak, "2026-11-22")
        streak.won("2026-11-21")
        streak.lost("2026-11-20")
        streak.refresh()
        #expect(streak.current == 1 && streak.record == 1 && streak.wonToday)
    }

    @Test func losingTodayResetsItAndTheNextWinStartsFromOne() {
        let streak = streak()
        win(streak, "2026-11-22", "2026-11-23")
        world.today = "2026-11-24"
        streak.lost("2026-11-24")
        streak.refresh()
        #expect(streak.current == 0 && streak.record == 2 && !streak.wonToday)
        #expect(streak.spokenLabel == "Streak: 0 giorni")
        win(streak, "2026-11-25")
        #expect(streak.current == 1)
    }

    @Test func theNoticeMovesToTheNextChallengeAndGoesWithTheStreak() {
        world.dates.removeAll { $0 == "2026-11-24" }
        let streak = streak()
        win(streak, "2026-11-22")
        #expect(world.notice?.days == 1 && world.notice?.date == "2026-11-23")
        win(streak, "2026-11-23")
        #expect(world.notice?.days == 2 && world.notice?.date == "2026-11-25")
        world.today = "2026-11-25"
        streak.lost("2026-11-25")
        #expect(world.notice == nil)

        // The calendar may still end today: the next challenge is expected tomorrow.
        win(streak, "2026-11-30")
        #expect(world.notice?.date == "2026-12-01")
    }

    @Test func theNoticeRingsAtEightInTheEveningInRome() throws {
        func rings(_ date: String) throws -> Date? {
            try #require(Reminder.streakNotice(days: 5, date: date).trigger as? UNCalendarNotificationTrigger).nextTriggerDate()
        }
        #expect(try rings("2090-01-15") == Date("2090-01-15T19:00:00Z", strategy: .iso8601))
        #expect(try rings("2090-07-15") == Date("2090-07-15T18:00:00Z", strategy: .iso8601))
        #expect(Reminder.streakNotice(days: 5, date: "2090-01-15").content.body == "Hai 4 ore per salvare la tua streak di 5 giorni.")
        #expect(Reminder.streakNotice(days: 1, date: "2090-01-15").content.body == "Hai 4 ore per salvare la tua streak di 1 giorno.")
    }

    // The game: the fixture is the challenge of 2026-11-22, today's in these tests.

    private func game(_ streak: Streak) throws -> GameState {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "2026-11-22", withExtension: "json"))
        return GameState(challenge: try ChallengeFiles.decode(Data(contentsOf: url)), defaults: defaults, streak: streak, play: { _ in })
    }

    private func guess(_ game: GameState, _ players: some Sequence<Challenge.Player>, animated: Bool = false) async {
        for player in players {
            game.select(player)
            game.edit(player, to: game.answer(player))
            await game.submit(player, animated: animated)
        }
    }

    @Test func elevenOutOfElevenCountsOnceEvenWhenReopened() async throws {
        let streak = streak(), game = try game(streak)
        await guess(game, game.players.dropLast())
        #expect(streak.current == 0)
        await guess(game, game.players.suffix(1))
        #expect(streak.current == 1 && streak.wonToday)

        let again = self.streak(), reopened = try self.game(again)
        reopened.select(reopened.players[0])
        again.won(reopened.challenge.date)
        again.refresh()
        #expect(again.current == 1)
    }

    /// Sent before midnight, flipped after it: the win is saved with the send, and shown only after the flips.
    @Test func theLastNameCountsWhenItIsSentAndShowsAfterTheFlips() async throws {
        let streak = streak(), game = try game(streak)
        await guess(game, game.players.dropLast())
        let last = game.players.last!
        game.select(last)
        game.edit(last, to: game.answer(last))
        let sending = Task { await game.submit(last, animated: true) }
        while game.revealing == nil { try await Task.sleep(for: .milliseconds(1)) }
        #expect(streak.current == 0)
        world.today = "2026-11-23"
        await sending.value
        #expect(streak.current == 1 && !streak.wonToday)
    }

    @Test func theSixthErrorEndsItAtOnce() async throws {
        let streak = streak()
        win(streak, "2026-11-21")
        world.today = "2026-11-22"
        let game = try game(streak)
        let chivu = game.players.first { $0.grid == "CHIVU" }!
        for attempt in 1...6 {
            game.select(chivu)
            game.edit(chivu, to: "AAAAA")
            await game.submit(chivu, animated: false)
            #expect(streak.current == (attempt < 6 ? 1 : 0))
        }
        #expect(streak.record == 1)
    }

    @Test func concludingEarlyEndsIt() throws {
        let streak = streak()
        win(streak, "2026-11-21")
        world.today = "2026-11-22"
        try game(streak).concludeEarly()
        #expect(streak.current == 0 && streak.record == 1)
    }
}
