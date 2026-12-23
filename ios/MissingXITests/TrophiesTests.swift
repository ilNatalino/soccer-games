import Foundation
import Testing
@testable import MissingXI

@MainActor struct TrophiesTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!
    private typealias Shirt = (id: String, name: String, role: String)

    private static let eleven: [Shirt] = [
        ("p1", "BUFFON", "portiere"), ("p2", "THURAM", "difensore"), ("p3", "CANNAVARO", "difensore"), ("p4", "ZEBINA", "difensore"),
        ("p5", "ZAMBROTTA", "difensore"), ("p6", "CAMORANESI", "centrocampista"), ("p7", "VIEIRA", "centrocampista"), ("p8", "EMERSON", "centrocampista"),
        ("p9", "NEDVED", "trequartista"), ("p10", "TREZEGUET", "attaccante"), ("p11", "IBRAHIMOVIC", "attaccante"),
    ]

    private func challenge(_ date: String, team: String = "1", name: String = "Juventus", colour: String? = nil, _ shirts: [Shirt] = eleven) -> Challenge {
        Challenge(
            schemaVersion: 1, date: date, gameId: "g\(date)", matchDate: "2005-11-20",
            home: .init(teamId: team, name: name, score: 2), away: .init(teamId: "99", name: "Treviso", score: 1),
            quizSide: "home", formation: "4-4-2",
            shirt: colour.map { .init(color: $0, textColor: nil, accentColor: nil, pattern: nil, bandColors: nil) },
            lines: shirts.map { .init(role: $0.role, players: [.init(playerId: $0.id, jersey: "1", name: $0.name, grid: $0.name, goals: 0)]) })
    }

    private func game(_ challenge: Challenge, _ streak: Streak? = nil) -> GameState {
        let quiet = Streak(defaults: defaults, today: { "2026-12-22" }, dates: { [] }, changed: {})
        return GameState(challenge: challenge, defaults: defaults, streak: streak ?? quiet, play: { _ in })
    }

    /// Guesses each shirt at the given try; seven means six errors, so the name is revealed.
    @discardableResult
    private func play(_ challenge: Challenge, _ tries: [String: Int], _ streak: Streak? = nil) async -> GameState {
        let game = game(challenge, streak)
        for player in game.players {
            for attempt in 1...6 where attempt <= tries[player.id] ?? 0 {
                game.edit(player, to: attempt == tries[player.id] ? game.answer(player) : String(repeating: "Q", count: game.answer(player).count))
                await game.submit(player, animated: false)
            }
        }
        return game
    }

    private func trophies(_ challenges: Challenge..., record: Int = 0) -> Trophies { Trophies(challenges, record: record, defaults: defaults) }
    private func all(_ tries: Int) -> [String: Int] { Dictionary(uniqueKeysWithValues: Self.eleven.map { ($0.id, tries) }) }
    private func count(_ trophies: Trophies, _ name: String) -> Int? { (trophies.goals + trophies.clubs).first { $0.name == name }?.count }
    private func won(_ trophies: Trophies) -> [String] { trophies.feats.filter(\.won).map(\.name) }

    // Levels

    @Test func theThresholdsAreTheSpecs() async {
        let played = challenge("2026-12-01")
        await play(played, ["p1": 2])
        let trophies = trophies(played)
        #expect(trophies.goals.map(\.name) == ["Titolari indovinati", "Al primo colpo", "11 su 11", "Record di streak", "Portieri", "Difensori", "Centrocampisti", "Attaccanti"])
        #expect(trophies.goals.map(\.thresholds) == [[11, 100, 500, 1000], [1, 10, 50, 200], [1, 5, 25, 100], [3, 7, 30, 100], [5, 25, 100], [10, 50, 200], [10, 50, 200], [10, 50, 200]])
        #expect(trophies.clubs.map(\.thresholds) == [[10, 20, 50]])
    }

    @Test func aLevelComesAtItsThresholdAndNotBefore() {
        func club(_ count: Int) -> Trophies.Levelled { .init(id: "c", name: "Roma", count: count, thresholds: [10, 20, 50]) }
        #expect([9, 10, 19, 20, 49, 50, 52].map { club($0).level } == [0, 1, 1, 2, 2, 3, 3])
        #expect([0, 10, 20, 50].map { club($0).next } == [10, 20, 50, nil])
        #expect(club(47).progress == "47 di 50" && club(52).progress == "52, completo")
        #expect(club(47).missing == "ne mancano 3" && club(49).missing == "ne manca 1")
    }

    // Counting

    @Test func aPastUnfinishedChallengeCountsAndRevealedNamesDoNot() async {
        let past = challenge("2026-01-01"), revealed = challenge("2026-01-02"), closed = challenge("2026-01-03")
        await play(past, ["p1": 1, "p2": 2])
        await play(revealed, ["p1": 7])
        await play(closed, ["p3": 3]).concludeEarly()
        let trophies = trophies(past, revealed, closed)
        #expect(count(trophies, "Titolari indovinati") == 3 && count(trophies, "Al primo colpo") == 1)
        #expect(count(trophies, "Portieri") == 1 && count(trophies, "11 su 11") == 0)
    }

    @Test func thePlaymakersAreMidfielders() async {
        let played = challenge("2026-12-01")
        await play(played, all(3))
        let trophies = trophies(played, record: 4)
        #expect(trophies.goals.map(\.count) == [11, 0, 1, 4, 1, 4, 4, 2])
    }

    @Test func theSamePlayerCountsOnceForTheClubAndTwiceInTheTotal() async {
        let first = challenge("2026-12-01"), second = challenge("2026-12-02")
        await play(first, ["p1": 2])
        await play(second, ["p1": 2, "p2": 2])
        #expect(count(trophies(first, second), "Titolari indovinati") == 3)
        #expect(count(trophies(first, second), "Juventus") == 2)
    }

    /// The files saved before 22 December 2026 still say Internazionale.
    @Test func aRenamedClubIsOneClubWithTheNewestNameAndShirt() async {
        let old = challenge("2026-12-01", team: "505", name: "Internazionale", colour: "#000000"), new = challenge("2026-12-20", team: "505", name: "Inter", colour: "#00239C")
        await play(old, ["p1": 2])
        let clubs = trophies(new, old).clubs
        #expect(clubs.map(\.name) == ["Inter"] && clubs.first?.count == 1 && clubs.first?.shirt?.color == "#00239C")
    }

    @Test func theClubsGoFromTheMostGuessedAndSkipTheUntouched() async {
        let roma = challenge("2026-12-01", team: "2", name: "AS Roma"), juve = challenge("2026-12-02"), lazio = challenge("2026-12-03", team: "3", name: "Lazio")
        await play(roma, ["p1": 2])
        await play(juve, ["p1": 2, "p2": 2])
        await play(lazio, ["p1": 7])
        #expect(trophies(roma, juve, lazio).clubs.map(\.name) == ["Juventus", "AS Roma"])
    }

    @Test func aNameCorrectedInTheFileLaterStaysGuessed() async {
        await play(challenge("2026-12-01"), ["p1": 1])
        let corrected = challenge("2026-12-01", [("p1", "BUFON", "portiere")] + Self.eleven.dropFirst())
        #expect(count(trophies(corrected), "Titolari indovinati") == 1)
    }

    // Feats

    @Test func theFeatsOfOneChallenge() async {
        let played = challenge("2026-12-01")
        #expect(won(trophies(played)) == [])
        await play(played, ["p1": 1, "p2": 6, "p3": 1, "p4": 1, "p5": 1])
        #expect(won(trophies(played)) == ["Saracinesca", "Zona Cesarini"])

        let five = challenge("2026-12-02")
        await play(five, ["p1": 2, "p2": 1, "p3": 1, "p4": 1, "p5": 1, "p6": 1])
        #expect(won(trophies(five)) == ["Manita"])
    }

    @Test func fiveFirstTriesInTwoChallengesAreNotAManita() async {
        let first = challenge("2026-12-01"), second = challenge("2026-12-02")
        await play(first, ["p2": 1, "p3": 1, "p4": 1])
        await play(second, ["p5": 1, "p6": 1])
        #expect(won(trophies(first, second)) == [])
    }

    @Test func giramondoWantsTwoClubsAndFedelissimoThreeChallenges() async {
        let juve = challenge("2026-12-01"), again = challenge("2026-12-02"), inter = challenge("2026-12-03", team: "505", name: "Inter")
        for played in [juve, again, inter] { await play(played, ["p11": 2]) }
        #expect(won(trophies(juve, again)) == [])
        #expect(won(trophies(juve, inter)) == ["Giramondo"])
        #expect(won(trophies(juve, again, inter)) == ["Giramondo", "Fedelissimo"])
    }

    @Test func occhioDiFalcoStopsAtThirtyTries() async {
        let thirty = challenge("2026-12-01"), thirtyOne = challenge("2026-12-02")
        // Eleven names at the third try take thirty-three.
        await play(thirty, all(3).merging(["p1": 2, "p2": 2, "p3": 2]) { $1 })
        await play(thirtyOne, all(3).merging(["p1": 2, "p2": 2]) { $1 })
        #expect(won(trophies(thirty)) == ["Occhio di falco"])
        #expect(won(trophies(thirtyOne)) == [])
    }

    // «Ci sei quasi»

    @Test func theNearestIsTheFullestAndOnTiesTheOneMissingLess() async {
        #expect(trophies(challenge("2026-12-01")).nearest == nil)
        // Nine of ten for the club beats nine of eleven starters.
        let played = challenge("2026-12-01")
        await play(played, ["p1": 2, "p2": 2, "p3": 2, "p6": 2, "p7": 2, "p8": 2, "p9": 2, "p10": 2, "p11": 2])
        #expect(trophies(played).nearest?.name == "Juventus")

        func trophy(_ id: String, _ count: Int, _ thresholds: [Int]) -> Trophies.Levelled { .init(id: id, name: id, count: count, thresholds: thresholds) }
        #expect(Trophies.nearest(of: [trophy("a", 45, [50]), trophy("b", 9, [10]), trophy("c", 90, [100])])?.id == "b")
        #expect(Trophies.nearest(of: [trophy("a", 50, [50]), trophy("b", 0, [10])]) == nil)
    }

    /// The missing days would have to come in a row, from zero.
    @Test func theStreakIsNeverTheNearest() async {
        let played = challenge("2026-12-01")
        await play(played, ["p1": 2])
        #expect(trophies(played, record: 99).nearest?.name == "Portieri")
    }

    // The pop-up

    /// The names unlocked by each guess of `challenge`, in order, counting the way the panel does.
    private func unlocked(_ challenge: Challenge, _ tries: [String: Int], among others: [Challenge] = [], _ streak: Streak? = nil) async -> [[String]] {
        let game = game(challenge, streak)
        func now() -> Trophies { Trophies(others + [challenge], record: streak?.record ?? 0, defaults: defaults) }
        var all: [[String]] = []
        for player in game.players {
            for attempt in 1...6 where attempt <= tries[player.id] ?? 0 {
                let before = now()
                game.edit(player, to: attempt == tries[player.id] ? game.answer(player) : String(repeating: "Q", count: game.answer(player).count))
                await game.submit(player, animated: false)
                all.append(now().new(since: before).map(\.name))
            }
        }
        return all
    }

    @Test func eachTrophyIsUnlockedByItsOwnGuess() async {
        let names = await unlocked(challenge("2026-12-22"), all(1))
        #expect(names == [
            ["Al primo colpo, bronzo", "Saracinesca"], [], [], [], ["Manita"], [], [], [], [],
            ["Al primo colpo, argento", "Juventus, bronzo"], ["Titolari indovinati, bronzo", "11 su 11, bronzo", "Occhio di falco"],
        ])
    }

    @Test func aWrongGuessUnlocksNothingAndTheSixthTryDoes() async {
        #expect(await unlocked(challenge("2026-12-22"), ["p2": 6]) == [[], [], [], [], [], ["Zona Cesarini"]])
    }

    /// Those won before the update are already on the wall.
    @Test func theOldTrophiesAreNotAnnouncedAgain() async {
        let old = challenge("2026-12-01")
        await play(old, ["p1": 1])
        #expect(await unlocked(challenge("2026-12-22"), ["p1": 1], among: [old]) == [[]])
    }

    /// Ten names are enough for the day to count, so the pop-up must look after the last shirt even when it is revealed.
    @Test func aLastWrongNameCanRaiseTheRecord() async {
        var day = ""
        let streak = Streak(defaults: defaults, today: { day }, dates: { [] }, changed: {})
        for date in ["2026-12-01", "2026-12-02"] {
            day = date
            await play(challenge(date), all(4), streak)
        }
        day = "2026-12-03"
        #expect(await unlocked(challenge(day), all(4).merging(["p11": 7]) { $1 }, streak).last == ["Record di streak, bronzo"])
    }

    @Test func aRecordRaisedIsNewAndARecordEqualledIsNot() async {
        var day = ""
        // The only other day published is the 4th, and it is skipped.
        let streak = Streak(defaults: defaults, today: { day }, dates: { ["2026-12-04"] }, changed: {})
        func win(_ date: String) async -> [String] {
            day = date
            return await unlocked(challenge(date), all(4), streak).flatMap { $0 }.filter { $0.hasPrefix("Record") }
        }
        #expect(await win("2026-12-01") == [])
        #expect(await win("2026-12-02") == [])
        #expect(await win("2026-12-03") == ["Record di streak, bronzo"])

        for date in ["2026-12-05", "2026-12-06", "2026-12-07"] { #expect(await win(date) == [], "\(date)") }
        #expect(streak.current == 3 && streak.record == 3)
    }
}
