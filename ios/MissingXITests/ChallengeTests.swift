import Foundation
import Testing
@testable import MissingXI

private final class Fixtures {}

struct ChallengeTests {
    @Test func decodesAPublishedChallengeFile() throws {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "2026-11-22", withExtension: "json"))
        let challenge: Challenge = try ChallengeFiles.decode(Data(contentsOf: url))

        #expect(challenge.quizTeam.name == "Internazionale")
        #expect(challenge.home.score == 0 && challenge.away.score == 4)
        #expect(challenge.matchDateLabel == "29 agosto 2009")
        #expect(challenge.shirt?.pattern == "stripes")
        #expect(challenge.lines.map(\.role) == ["portiere", "difensore", "centrocampista", "centrocampista", "trequartista", "attaccante"])
        #expect(challenge.lines[0].players[0].name == "Júlio César")
        let players = challenge.lines.flatMap(\.players)
        #expect(players.count == 11)
        #expect(players.first { $0.grid == "ETOO" }?.goals == 0)
        #expect(players.filter { $0.goals > 0 }.map(\.name).sorted() == ["Maicon", "Milito", "Motta", "Stankovic"])
    }

    @Test func ignoresExtraFieldsAndMissingPalette() throws {
        let index: ChallengeIndex = try ChallengeFiles.decode(Data(#"{"schema_version": 1, "dates": ["2026-12-19"], "new": true}"#.utf8))
        #expect(index.dates == ["2026-12-19"])

        let challenge: Challenge = try ChallengeFiles.decode(Data("""
        {
          "schema_version": 1, "date": "2026-12-19", "game_id": "1", "match_date": "2001-05-06", "extra": [1, 2],
          "home": { "team_id": "1", "name": "Lazio", "score": 2, "crest": "x" },
          "away": { "team_id": "2", "name": "Lecce", "score": 1 },
          "quiz_side": "home", "formation": "4-4-2", "shirt": null,
          "lines": [{ "role": "portiere", "note": "x", "players": [
            { "player_id": "9", "jersey": "1", "name": "Peruzzi", "grid": "PERUZZI", "goals": 0, "age": 31 }
          ] }]
        }
        """.utf8))
        #expect(challenge.quizTeam.name == "Lazio")
        #expect(challenge.shirt == nil)
        #expect(challenge.lines[0].players[0].grid == "PERUZZI")

        let shirt: Challenge.Shirt = try ChallengeFiles.decode(Data(##"{"color": "#8D2638", "text_color": "#FFFFFF", "glow": 1}"##.utf8))
        #expect(shirt.pattern == nil && shirt.accentColor == nil)
    }

    @Test func todayFollowsRome() throws {
        func utc(_ text: String) throws -> Date { try Date(text, strategy: .iso8601) }
        #expect(ChallengeFiles.today(now: try utc("2026-12-18T22:59:00Z")) == "2026-12-18")
        #expect(ChallengeFiles.today(now: try utc("2026-12-18T23:00:00Z")) == "2026-12-19")
        // Summer time: Rome is two hours ahead of UTC.
        #expect(ChallengeFiles.today(now: try utc("2026-07-01T21:59:00Z")) == "2026-07-01")
        #expect(ChallengeFiles.today(now: try utc("2026-07-01T22:00:00Z")) == "2026-07-02")
    }
}

struct WordleTests {
    private struct Case: Decodable {
        let answer: String
        let guess: String
        let feedback: [Feedback]
    }

    /// The cases shared with the site's Playwright test, read straight from the repository.
    @Test func matchesTheSharedCases() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "tests/fixtures/evaluate-guess.json")
        let cases = try JSONDecoder().decode([Case].self, from: Data(contentsOf: file))
        #expect(cases.count >= 3)
        for item in cases {
            #expect(evaluateGuess(answer: item.answer, guess: item.guess) == item.feedback, "\(item.guess) contro \(item.answer)")
        }
    }

    @Test func reducesAccentsAndSymbolsToGridLetters() {
        #expect(letters("Júlio-César d'Ø 9") == "JULIOCESARD")
        #expect(letters("etoo") == "ETOO")
    }
}

@MainActor struct GameStateTests {
    private func state() throws -> (GameState, Challenge.Player, Challenge.Player) {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "2026-11-22", withExtension: "json"))
        let challenge: Challenge = try ChallengeFiles.decode(Data(contentsOf: url))
        let state = GameState(challenge: challenge, defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let players = challenge.lines.flatMap(\.players)
        return (state, players.first { $0.grid == "ETOO" }!, players.first { $0.grid == "CHIVU" }!)
    }

    private func play(_ state: GameState, _ player: Challenge.Player, _ guess: String) async {
        state.select(player)
        state.edit(player, to: guess)
        await state.submit(player, animated: false)
    }

    @Test func guessingClosesTheShirt() async throws {
        let (state, etoo, _) = try state()
        state.select(etoo)
        state.edit(etoo, to: "ot")
        #expect(!state.canSubmit(etoo))
        state.edit(etoo, to: "Étoo-x")
        #expect(state.draft(of: etoo) == "ETOO")
        await state.submit(etoo, animated: false)
        #expect(state.outcome(of: etoo) == .guessed)
        #expect(state.celebrations[etoo.id] == 1)
        state.edit(etoo, to: "AAAA")
        #expect(state.draft(of: etoo) == "" && !state.canSubmit(etoo))
    }

    @Test func theSixthMissRevealsAndTheShirtsKeepTheirOwnTries() async throws {
        let (state, etoo, chivu) = try state()
        for _ in 0..<5 { await play(state, etoo, "OOOO") }
        #expect(state.outcome(of: etoo) == nil)
        await play(state, chivu, "AAAAA")
        await play(state, etoo, "OOOO")
        #expect(state.outcome(of: etoo) == .revealed)
        #expect(state.celebrations[etoo.id] == nil)
        #expect(state.attempts(of: etoo).count == 6 && state.attempts(of: chivu).count == 1)
        await state.submit(etoo, animated: false)
        #expect(state.attempts(of: etoo).count == 6)
    }

    @Test func theRevealLastsAboutEightHundredMilliseconds() {
        #expect(GameState.flipDuration(letters: 4) < 800)
        #expect(GameState.flipDuration(letters: 12) <= 800)
        #expect(GameState.stagger(letters: 4) == 75)
    }

    @Test func switchingShirtEndsTheRevealAtOnce() async throws {
        let (state, etoo, chivu) = try state()
        state.select(etoo)
        state.edit(etoo, to: "ETOO")
        let reveal = Task { await state.submit(etoo, animated: true) }
        try await Task.sleep(for: .milliseconds(50))
        #expect(state.visibleOutcome(of: etoo) == nil && state.outcome(of: etoo) == .guessed)
        state.select(chivu)
        #expect(state.visibleOutcome(of: etoo) == .guessed)
        await reveal.value
    }
}

@MainActor struct ProgressTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!

    private func challenge() throws -> Challenge {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "2026-11-22", withExtension: "json"))
        return try ChallengeFiles.decode(Data(contentsOf: url))
    }

    private func player(_ state: GameState, _ grid: String) -> Challenge.Player {
        state.challenge.lines.flatMap(\.players).first { $0.grid == grid }!
    }

    @Test func aReopenedChallengeResumesWhereItWasLeft() async throws {
        let first = GameState(challenge: try challenge(), defaults: defaults)
        let etoo = player(first, "ETOO"), chivu = player(first, "CHIVU")
        first.select(etoo)
        first.edit(etoo, to: "OOOO")
        await first.submit(etoo, animated: false)
        first.edit(etoo, to: "ETOO")
        await first.submit(etoo, animated: false)
        first.select(chivu)
        first.edit(chivu, to: "AAAAA")
        await first.submit(chivu, animated: false)

        let second = GameState(challenge: try challenge(), defaults: defaults)
        #expect(second.attempts(of: etoo) == ["OOOO", "ETOO"] && second.outcome(of: etoo) == .guessed)
        #expect(second.attempts(of: chivu) == ["AAAAA"] && second.selected == chivu.id)
        #expect(!second.endedEarly && second.remaining == 10)
    }

    @Test func concludingIsDefinitive() throws {
        let first = GameState(challenge: try challenge(), defaults: defaults)
        first.concludeEarly()
        let second = GameState(challenge: try challenge(), defaults: defaults)
        #expect(second.finished && second.guessedCount == 0 && second.totalAttempts == 0)
        #expect(second.outcome(of: second.players[0]) == .revealed)
    }

    @Test func theSavedNameWinsOverTheFileOne() async throws {
        let first = GameState(challenge: try challenge(), defaults: defaults)
        let etoo = player(first, "ETOO")
        first.select(etoo)
        first.edit(etoo, to: "OOOO")
        await first.submit(etoo, animated: false)

        var changed = try challenge()
        for line in changed.lines.indices {
            for i in changed.lines[line].players.indices where changed.lines[line].players[i].id == etoo.id {
                changed.lines[line].players[i].name = "Altro Nome"
                changed.lines[line].players[i].grid = "ALTRO NOME"
            }
        }
        let second = GameState(challenge: changed, defaults: defaults)
        #expect(second.player(etoo.id)?.name == etoo.name && second.player(etoo.id)?.grid == "ETOO")
        #expect(second.attempts(of: etoo) == ["OOOO"])
    }

    @Test func anUnfittingSaveIsIgnored() throws {
        let challenge = try challenge()
        let key = "missing-xi:\(challenge.gameId):\(challenge.quizTeam.teamId):v1"
        defaults.set(try JSONEncoder().encode(GameState.Progress(endedEarly: true, selected: nil, attempts: [:], names: [:])), forKey: key)
        #expect(!GameState(challenge: challenge, defaults: defaults).endedEarly)
    }
}
