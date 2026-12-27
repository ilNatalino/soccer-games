import Foundation
import Testing
@testable import MissingXI

private final class Fixtures {}

@MainActor struct StreakTests {
    /// The day and the published challenges the streak sees, set by the test, and how many times it told of a change.
    private final class World {
        var today = StreakTests.day(1)
        var dates = (1...30).map(StreakTests.day)
        var changes = 0
    }
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!
    private let world = World()

    /// A day of November 2026.
    private nonisolated static func day(_ number: Int) -> String { String(format: "2026-11-%02d", number) }

    private func streak() -> Streak {
        Streak(defaults: defaults, today: { [world] in world.today }, dates: { [world] in world.dates }, changed: { [world] in world.changes += 1 })
    }

    /// The app opened again, on that day.
    private func reopen(on number: Int) -> Streak {
        world.today = Self.day(number)
        return streak()
    }

    /// Concludes the challenge of each day on its own day.
    private func play(_ streak: Streak, _ days: ClosedRange<Int>, guessed: Int = 5) {
        for number in days {
            world.today = Self.day(number)
            streak.concluded(world.today, guessed: guessed, of: 11)
        }
        streak.refresh()
    }

    // The days in a row

    @Test func concludedDaysAddUpAndSurviveARestart() {
        play(streak(), 1...2)
        let reopened = streak()
        #expect(reopened.current == 2 && reopened.record == 2 && reopened.day == .done)
        #expect(reopened.spokenLabel == "Streak: 2 giorni, sfida di oggi fatta")

        world.today = Self.day(3)
        reopened.refresh()
        #expect(reopened.current == 2 && reopened.day == .open)
        #expect(reopened.spokenLabel == "Streak: 2 giorni, sfida di oggi da concludere")
    }

    @Test func elevenOutOfElevenIsPerfect() {
        let streak = streak()
        play(streak, 1...1, guessed: 11)
        #expect(streak.day == .perfect)
        #expect(streak.spokenLabel == "Streak: 1 giorno, sfida di oggi fatta con 11 su 11")
    }

    @Test func noNameGuessedIsASkippedDay() {
        let streak = streak()
        play(streak, 1...2)
        play(streak, 3...3, guessed: 0)
        #expect(streak.current == 2 && streak.day == .empty && streak.isConcluded(Self.day(3)))
        #expect(streak.spokenLabel == "Streak: 2 giorni")

        world.today = Self.day(4)
        streak.refresh()
        #expect(streak.current == 0 && streak.record == 2 && streak.day == .open)
    }

    @Test func aSkippedDayBreaksItButKeepsTheRecord() {
        play(streak(), 1...2)
        let streak = reopen(on: 4)
        #expect(streak.current == 0 && streak.record == 2)
        play(streak, 4...4)
        #expect(streak.current == 1 && streak.record == 2)
    }

    @Test func aPastChallengeChangesNothing() {
        let streak = streak()
        play(streak, 2...2)
        let changes = world.changes
        streak.concluded(Self.day(1), guessed: 11, of: 11)
        streak.refresh()
        #expect(streak.current == 1 && streak.record == 1 && streak.day == .done && world.changes == changes)
        #expect(!streak.isConcluded(Self.day(1)))
    }

    /// Version 1.1 saved these three values only, and counted a day only with eleven out of eleven.
    @Test func aSaveOfVersion11IsKept() {
        defaults.set(Data(#"{"current":5,"record":9,"lastWin":"2026-11-21"}"#.utf8), forKey: "missing-xi:streak:v1")
        #expect(reopen(on: 21).day == .perfect)
        let streak = reopen(on: 22)
        #expect(streak.current == 5 && streak.record == 9 && streak.jokers == 0 && streak.day == .open)
        play(streak, 22...22)
        #expect(streak.current == 6 && streak.record == 9)
    }

    // The jokers

    @Test func aJokerComesEverySevenDaysUpToTwo() {
        let streak = streak()
        play(streak, 1...6)
        #expect(streak.jokers == 0 && !streak.earnedJoker)
        play(streak, 7...7)
        #expect(streak.jokers == 1 && streak.earnedJoker)
        play(streak, 8...8)
        #expect(streak.jokers == 1 && !streak.earnedJoker)
        play(streak, 9...14)
        #expect(streak.jokers == 2 && streak.earnedJoker)
        play(streak, 15...21)
        #expect(streak.current == 21 && streak.jokers == 2 && !streak.earnedJoker)
    }

    @Test func aJokerCoversOneSkippedDayOnce() {
        play(streak(), 1...7)
        for _ in 1...3 { reopen(on: 9).refresh() }
        let streak = reopen(on: 9)
        #expect(streak.current == 7 && streak.jokers == 0 && streak.usedJokers == 1)
        play(streak, 9...9)
        #expect(streak.current == 8 && streak.jokers == 0 && streak.usedJokers == 0)
    }

    @Test func tooManySkippedDaysLeaveTheJokers() {
        play(streak(), 1...7)
        let streak = reopen(on: 10)
        #expect(streak.current == 0 && streak.jokers == 1 && streak.usedJokers == 0 && streak.jokerNotice == nil)
        play(streak, 10...10)
        #expect(streak.current == 1 && streak.jokers == 1)
    }

    @Test func aDayWithNoChallengeUsesNoJoker() {
        world.dates.removeAll { $0 == Self.day(8) }
        play(streak(), 1...7)
        let streak = reopen(on: 9)
        #expect(streak.current == 7 && streak.jokers == 1 && streak.usedJokers == 0)
    }

    /// Back after days away: the skipped days' files arrive only with the download.
    @Test func skippedDaysFoundByTheDownloadCount() {
        world.dates = (1...7).map(Self.day)
        play(streak(), 1...7)
        let streak = reopen(on: 9)
        #expect(streak.usedJokers == 0)
        world.dates += [Self.day(8), Self.day(9)]
        streak.refresh()
        #expect(streak.current == 7 && streak.jokers == 0 && streak.usedJokers == 1)
    }

    /// The days not downloaded yet will have a challenge too, or the reminder would call a lost streak alive.
    @Test func theDaysAheadCountAsToPlay() {
        // The 16th failed to download, the 17th did not.
        world.dates = ((1...15) + [17]).map(Self.day)
        let streak = streak()
        play(streak, 1...14)
        #expect([15, 16, 17, 18].map { streak.days(on: Self.day($0)) } == [14, 14, 14, 0])
    }

    /// Opened with no network after more days than were downloaded: the reminder had better not name the streak than call a lost one alive.
    @Test func thePastDaysNotDownloadedCountForTheReminder() {
        world.dates = (1...8).map(Self.day)
        play(streak(), 1...7)
        let streak = reopen(on: 10)
        // The joker covers the 8th, nothing covers the 9th.
        #expect([10, 11].map { streak.days(on: Self.day($0)) } == [0, 0])
        // The screen waits for the download.
        #expect(streak.current == 7)
    }

    /// The reminder is set again with the send, before the flips let the screen catch up.
    @Test func theDaysAheadComeFromTheSave() {
        let streak = streak()
        streak.concluded(Self.day(1), guessed: 5, of: 11)
        #expect(world.changes == 1 && streak.current == 0)
        #expect(streak.days(on: Self.day(2)) == 1 && streak.days(on: Self.day(3)) == 0)
    }

    @Test func theJokerNoticeSaysHowManyAreLeft() {
        play(streak(), 1...7)
        #expect(reopen(on: 9).jokerNotice == "Un jolly ha salvato la tua streak. Non te ne restano.")
        play(streak(), 8...14)
        #expect(reopen(on: 15).jokerNotice == nil)
        #expect(reopen(on: 16).jokerNotice == "Un jolly ha salvato la tua streak. Te ne resta 1.")
        let streak = reopen(on: 17)
        #expect(streak.jokerNotice == "2 jolly hanno salvato la tua streak. Non te ne restano.")
        play(streak, 17...17, guessed: 0)
        #expect(streak.jokerNotice == nil)
    }

    @Test func aJokerEarnedIsToldOnlyOnItsDay() {
        play(streak(), 1...6)
        #expect(streak().earnedNotice == nil)
        play(streak(), 7...7)
        #expect(streak().earnedNotice == "Hai un jolly in più: salva la streak se salti un giorno o non indovini nessuno.")
        #expect(reopen(on: 8).earnedNotice == nil)
    }

    // The game: the fixture is the challenge of 22 November.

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
        let streak = reopen(on: 22), game = try game(streak)
        await guess(game, game.players.dropLast())
        #expect(streak.current == 0 && streak.day == .open)
        await guess(game, game.players.suffix(1))
        #expect(streak.current == 1 && streak.day == .perfect)

        let again = self.streak(), reopened = try self.game(again)
        reopened.select(reopened.players[0])
        again.concluded(reopened.challenge.date, guessed: 11, of: 11)
        again.refresh()
        #expect(again.current == 1)
    }

    /// Sent before midnight, flipped after it: the day is saved with the send, and shown only after the flips.
    @Test func theLastNameCountsWhenItIsSentAndShowsAfterTheFlips() async throws {
        let streak = reopen(on: 22), game = try game(streak)
        await guess(game, game.players.dropLast())
        let last = game.players.last!
        game.select(last)
        game.edit(last, to: game.answer(last))
        let sending = Task { await game.submit(last, animated: true) }
        while game.revealing == nil { try await Task.sleep(for: .milliseconds(1)) }
        #expect(streak.current == 0)
        world.today = Self.day(23)
        await sending.value
        #expect(streak.current == 1 && streak.day == .open)
    }

    /// Version 1.1 told the streak only of the perfect days: on the day of the update the reminder would ask for a challenge already concluded.
    @Test func aChallengeConcludedWithVersion11HasNothingLeftToConclude() async throws {
        play(streak(), 21...21)
        let streak = reopen(on: 22), files = try #require(Bundle(for: Fixtures.self).resourceURL)
        // Played with a streak of its own: the one above knows nothing of it.
        let game = try game(Streak(defaults: UserDefaults(suiteName: UUID().uuidString)!))
        await guess(game, game.players.prefix(5))
        GameState.settle(Self.day(22), streak: streak, in: files, defaults: defaults)
        #expect(!streak.isConcluded(Self.day(22)))

        game.concludeEarly()
        GameState.settle(Self.day(22), streak: streak, in: files, defaults: defaults)
        streak.refresh()
        #expect(streak.isConcluded(Self.day(22)) && streak.day == .empty && streak.current == 1)
    }

    @Test func aRevealedNameResetsNothing() async throws {
        play(streak(), 21...21)
        let streak = reopen(on: 22), game = try game(streak)
        let chivu = game.players.first { $0.grid == "CHIVU" }!
        for _ in 1...6 {
            game.select(chivu)
            game.edit(chivu, to: "AAAAA")
            await game.submit(chivu, animated: false)
        }
        #expect(game.outcome(of: chivu) == .revealed && streak.current == 1 && streak.day == .open)
        // The other ten close the challenge: it counts, and it is not a perfect one.
        await guess(game, game.players.filter { $0.id != chivu.id })
        #expect(streak.current == 2 && streak.day == .done)
    }

    @Test(arguments: [0, 1]) func concludingEarlyCountsWithAtLeastOneName(names: Int) async throws {
        play(streak(), 21...21)
        let streak = reopen(on: 22), game = try game(streak)
        await guess(game, game.players.prefix(names))
        game.concludeEarly()
        #expect(streak.current == 1 + names && streak.day == (names == 0 ? .empty : .done))
    }
}
