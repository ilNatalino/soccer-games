import SwiftUI
import Testing
@testable import MissingXI

private final class Fixtures {}
/// The game logic tests stay quiet: real audio on the main thread would skew their timers.
private let silent: (Cue) -> Void = { _ in }

struct ChallengeTests {
    @Test func decodesAPublishedChallengeFile() throws {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "2026-11-22", withExtension: "json"))
        let challenge: Challenge = try ChallengeFiles.decode(Data(contentsOf: url))

        #expect(challenge.quizTeam.name == "Inter")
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

struct CalendarAndOfflineTests {
    private func utc(_ text: String) throws -> Date { try Date(text, strategy: .iso8601) }
    private func fixture() throws -> Data {
        try Data(contentsOf: #require(Bundle(for: Fixtures.self).url(forResource: "2026-11-22", withExtension: "json")))
    }
    private func tempFolder() -> URL { URL.temporaryDirectory.appending(path: UUID().uuidString) }
    private struct Offline: Error {}

    @Test func daysAreTodayAndSevenBeforeAcrossRomeMidnight() throws {
        let before = ChallengeFiles.days(now: try utc("2026-12-18T22:59:00Z"))
        #expect(before.first == "2026-12-18" && before.last == "2026-12-11" && before.count == 8)
        let after = ChallengeFiles.days(now: try utc("2026-12-18T23:00:00Z"))
        #expect(after.first == "2026-12-19" && after.last == "2026-12-12")
        // Across the end of month and of the summer time change.
        #expect(ChallengeFiles.days(now: try utc("2026-11-03T12:00:00Z")).last == "2026-10-27")
        #expect(ChallengeFiles.days(now: try utc("2026-10-26T12:00:00Z")).last == "2026-10-19")
    }

    @Test func calendarArrowsStopAtTheEnds() {
        func calendar(_ selected: String) -> CalendarView {
            CalendarView(days: ["2026-12-18", "2026-12-19", "2026-12-20"], today: "2026-12-20", selected: selected) { _ in }
        }
        #expect(calendar("2026-12-20").next == nil && calendar("2026-12-20").previous == "2026-12-19")
        #expect(calendar("2026-12-18").previous == nil && calendar("2026-12-18").next == "2026-12-19")
    }

    @Test func midnightIsRomes() throws {
        #expect(ChallengeFiles.nextMidnight(after: try utc("2026-12-18T22:00:00Z")) == (try utc("2026-12-18T23:00:00Z")))
        #expect(ChallengeFiles.nextMidnight(after: try utc("2026-07-01T21:59:00Z")) == (try utc("2026-07-01T22:00:00Z")))
        // At the midnight itself the next one is a day later.
        #expect(ChallengeFiles.nextMidnight(after: try utc("2026-12-18T23:00:00Z")) == (try utc("2026-12-19T23:00:00Z")))
    }

    @Test func savedFilesStayReadableOffline() async throws {
        let folder = tempFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let data = try fixture()
        let now = try utc("2026-11-22T10:00:00Z")
        // 2026-11-10 is older than the calendar; 2026-11-25 is in the future.
        let index = await ChallengeFiles.sync(now: now, in: folder) { name in
            switch name {
            case "index.json": Data(#"{"schema_version": 1, "dates": ["2026-11-10", "2026-11-22", "2026-11-25"]}"#.utf8)
            default: data
            }
        }
        #expect(index?.dates.count == 3)
        #expect(ChallengeFiles.saved("2026-11-22", in: folder)?.quizTeam.name == "Inter")
        #expect(ChallengeFiles.saved("2026-11-25", in: folder) != nil)
        #expect(ChallengeFiles.saved("2026-11-10", in: folder) == nil)

        // No network: the sync reports it and the saved files are still there.
        let offline = await ChallengeFiles.sync(now: now, in: folder) { _ in throw Offline() }
        #expect(offline == nil)
        #expect(ChallengeFiles.saved("2026-11-22", in: folder) != nil)
    }

    @Test func firstLaunchWithoutNetworkHasNothing() async {
        let folder = tempFolder()
        #expect(await ChallengeFiles.sync(in: folder) { _ in throw Offline() } == nil)
        #expect(ChallengeFiles.saved("2026-11-22", in: folder) == nil)
    }

    @Test func aNewerSchemaDownloadsNothingAndKeepsTheSavedFiles() async throws {
        let folder = tempFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let data = try fixture()
        let now = try utc("2026-11-22T10:00:00Z")
        _ = await ChallengeFiles.sync(now: now, in: folder) { $0 == "index.json" ? Data(#"{"schema_version": 1, "dates": ["2026-11-22"]}"#.utf8) : data }

        let index = await ChallengeFiles.sync(now: now, in: folder) { name in
            name == "index.json" ? Data(#"{"schema_version": 2, "dates": ["2026-11-22", "2026-11-23"]}"#.utf8) : Data("{}".utf8)
        }
        #expect(index?.schemaVersion == 2)
        #expect(ChallengeFiles.saved("2026-11-22", in: folder) != nil)
        #expect(ChallengeFiles.saved("2026-11-23", in: folder) == nil)
    }

    @Test func aBrokenFileKeepsTheSavedCopy() async throws {
        let folder = tempFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let data = try fixture()
        let now = try utc("2026-11-22T10:00:00Z")
        let index = Data(#"{"schema_version": 1, "dates": ["2026-11-22"]}"#.utf8)
        _ = await ChallengeFiles.sync(now: now, in: folder) { $0 == "index.json" ? index : data }
        _ = await ChallengeFiles.sync(now: now, in: folder) { $0 == "index.json" ? index : Data("<html>".utf8) }
        #expect(ChallengeFiles.saved("2026-11-22", in: folder) != nil)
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
        let state = GameState(challenge: challenge, defaults: UserDefaults(suiteName: UUID().uuidString)!, play: silent)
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

    /// Off the main thread SwiftUI could draw the try before its reveal: the shirt would show as guessed and the keyboard drop mid-flip.
    @Test func submitRunsOnTheMainThread() async throws {
        let (base, etoo, _) = try state()
        var offMain = false
        let state = GameState(challenge: base.challenge, defaults: UserDefaults(suiteName: UUID().uuidString)!, play: { _ in if !Thread.isMainThread { offMain = true } })
        await play(state, etoo, "ETOO")
        #expect(state.outcome(of: etoo) == .guessed && !offMain)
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
        let first = GameState(challenge: try challenge(), defaults: defaults, play: silent)
        let etoo = player(first, "ETOO"), chivu = player(first, "CHIVU")
        first.select(etoo)
        first.edit(etoo, to: "OOOO")
        await first.submit(etoo, animated: false)
        first.edit(etoo, to: "ETOO")
        await first.submit(etoo, animated: false)
        first.select(chivu)
        first.edit(chivu, to: "AAAAA")
        await first.submit(chivu, animated: false)

        let second = GameState(challenge: try challenge(), defaults: defaults, play: silent)
        #expect(second.attempts(of: etoo) == ["OOOO", "ETOO"] && second.outcome(of: etoo) == .guessed)
        #expect(second.attempts(of: chivu) == ["AAAAA"] && second.selected == chivu.id)
        #expect(!second.endedEarly && second.remaining == 10)
    }

    @Test func concludingIsDefinitive() throws {
        let first = GameState(challenge: try challenge(), defaults: defaults, play: silent)
        first.concludeEarly()
        let second = GameState(challenge: try challenge(), defaults: defaults, play: silent)
        #expect(second.finished && second.guessedCount == 0 && second.totalAttempts == 0)
        #expect(second.outcome(of: second.players[0]) == .revealed)
    }

    @Test func theSavedNameWinsOverTheFileOne() async throws {
        let first = GameState(challenge: try challenge(), defaults: defaults, play: silent)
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
        let second = GameState(challenge: changed, defaults: defaults, play: silent)
        #expect(second.player(etoo.id)?.name == etoo.name && second.player(etoo.id)?.grid == "ETOO")
        #expect(second.attempts(of: etoo) == ["OOOO"])
    }

    /// The recap's row: a challenge never opened, left halfway, not downloaded or broken has no result to show.
    @Test func onlyAConcludedChallengeHasAResult() async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = try String(contentsOf: #require(Bundle(for: Fixtures.self).url(forResource: "2026-11-22", withExtension: "json")), encoding: .utf8)
        for day in ["concluded", "halfway", "untouched"] {
            try file.replacing(#""game_id":"278524""#, with: #""game_id":"\#(day)""#).write(to: folder.appending(path: "\(day).json"), atomically: true, encoding: .utf8)
        }
        try Data("<html>".utf8).write(to: folder.appending(path: "broken.json"))

        for day in ["concluded", "halfway"] {
            let state = GameState(challenge: try #require(ChallengeFiles.saved(day, in: folder)), defaults: defaults, play: silent)
            state.edit(state.players[0], to: state.answer(state.players[0]))
            await state.submit(state.players[0], animated: false)
            if day == "concluded" { state.concludeEarly() }
        }
        let games = GameState.concluded(on: ["concluded", "halfway", "untouched", "missing", "broken"], in: folder, defaults: defaults)
        #expect(games.mapValues(\.guessedCount) == ["concluded": 1])
    }

    @Test func anUnfittingSaveIsIgnored() throws {
        let challenge = try challenge()
        let key = "missing-xi:\(challenge.gameId):\(challenge.quizTeam.teamId):v1"
        defaults.set(try JSONEncoder().encode(GameState.Progress(endedEarly: true, selected: nil, attempts: [:], names: [:])), forKey: key)
        #expect(!GameState(challenge: challenge, defaults: defaults, play: silent).endedEarly)
    }
}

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
}

@MainActor struct SoundAndRecapTests {
    private final class Cues { var played: [Cue] = [] }
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!

    private func state(_ cues: Cues) throws -> GameState {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "2026-11-22", withExtension: "json"))
        return GameState(challenge: try ChallengeFiles.decode(Data(contentsOf: url)), defaults: defaults) { cues.played.append($0) }
    }

    private func play(_ state: GameState, _ player: Challenge.Player, _ guess: String, animated: Bool = false) async {
        state.select(player)
        state.edit(player, to: guess)
        await state.submit(player, animated: animated)
    }

    /// Guesses the first `count` shirts, then concludes if any are left.
    private func finish(_ state: GameState, guessing count: Int) async {
        for player in state.players.prefix(count) { await play(state, player, state.answer(player)) }
        if state.remaining > 0 { state.concludeEarly() }
    }

    @Test func withReducedMotionOnlyTheChantsPlay() async throws {
        let cues = Cues(), state = try state(cues)
        let etoo = state.players.first { $0.grid == "ETOO" }!, chivu = state.players.first { $0.grid == "CHIVU" }!
        await play(state, etoo, "ETOO")
        for _ in 0..<5 { await play(state, chivu, "AAAAA") }
        #expect(cues.played == [.cheer])
        await play(state, chivu, "AAAAA")
        #expect(cues.played == [.cheer, .groan])
    }

    @Test func theFlipsComeWithTheSubmitAndTheChantAfterThem() async throws {
        let cues = Cues(), state = try state(cues)
        let etoo = state.players.first { $0.grid == "ETOO" }!
        await play(state, etoo, "ETOA", animated: true)
        #expect(cues.played == [.flips([.correct, .correct, .correct, .absent], stagger: 75), .stopFlips])
        await play(state, etoo, "ETOO", animated: true)
        #expect(cues.played.suffix(3) == [.flips([.correct, .correct, .correct, .correct], stagger: 75), .stopFlips, .cheer])
    }

    @Test func switchingShirtStopsTheFlipsButTheChantPlays() async throws {
        let cues = Cues(), state = try state(cues)
        let etoo = state.players.first { $0.grid == "ETOO" }!, chivu = state.players.first { $0.grid == "CHIVU" }!
        state.select(etoo)
        state.edit(etoo, to: "ETOO")
        let reveal = Task { await state.submit(etoo, animated: true) }
        while state.revealing == nil { try await Task.sleep(for: .milliseconds(1)) }
        state.select(chivu)
        #expect(cues.played.dropFirst() == [.stopFlips, .cheer])
        await reveal.value
        #expect(cues.played.count == 3)
    }

    @Test func theLastShirtWhistlesInsteadOfItsChant() async throws {
        let cues = Cues(), state = try state(cues)
        await finish(state, guessing: 11)
        #expect(cues.played == Array(repeating: .cheer, count: 10) + [.whistle(perfect: true)])
        #expect(state.justWon)

        let reopened = Cues()
        #expect(try !self.state(reopened).justWon && reopened.played.isEmpty)
    }

    @Test func concludingPlaysOnlyTheWhistle() async throws {
        let cues = Cues(), state = try state(cues)
        let etoo = state.players.first { $0.grid == "ETOO" }!
        state.select(etoo)
        state.edit(etoo, to: "ETOO")
        let reveal = Task { await state.submit(etoo, animated: true) }
        while state.revealing == nil { try await Task.sleep(for: .milliseconds(1)) }
        state.concludeEarly()
        await reveal.value
        #expect(cues.played.dropFirst() == [.stopFlips, .whistle(perfect: false)])
        #expect(!state.justWon)
    }

    @Test(arguments: [
        (11, 4, "Una memoria da scudetto", "11 tentativi, nessun rimpianto"),
        (10, 2, "Quasi un en plein", "Ne è sfuggito solo uno"),
        (8, 2, "Quasi un en plein", "Ne sono sfuggiti solo 3"),
        (7, 1, "Una partita a metà", "Qualcuno è rimasto negli spogliatoi"),
        (4, 1, "Una partita a metà", "Qualcuno è rimasto negli spogliatoi"),
        (3, 0, "Una serata da dimenticare", "Si riparte dalla prossima giornata"),
    ])
    func theRecapFollowsTheSitesBands(guessed: Int, level: Int, headline: String, quote: String) async throws {
        let state = try state(Cues())
        await finish(state, guessing: guessed)
        #expect(state.finished && state.guessedCount == guessed)
        #expect(state.recap.headline == headline && state.recap.quote == quote && state.recap.level == level)
    }

    @Test func theRowIsTheLastSevenDaysOfTheCalendar() throws {
        let days = ChallengeFiles.days(now: try Date("2026-12-22T12:00:00Z", strategy: .iso8601))
        let recap = RecapView(state: try state(Cues()), days: days, arriving: false)
        #expect(recap.week == ["2026-12-16", "2026-12-17", "2026-12-18", "2026-12-19", "2026-12-20", "2026-12-21", "2026-12-22"])
        #expect(recap.week.map { recap.name($0, .abbreviated) } == ["mer", "gio", "ven", "sab", "dom", "lun", "oggi"])
        #expect(recap.name("2026-12-16", .wide) == "mercoledì" && recap.name("2026-12-22", .wide) == "oggi")
    }

    @Test func aNameRevealedAfterOneWrongTryIsNotAFirstTry() async throws {
        let state = try state(Cues())
        func miss(_ player: Challenge.Player) async { await play(state, player, String(repeating: "Q", count: state.answer(player).count)) }
        await play(state, state.players[0], state.answer(state.players[0]))
        await miss(state.players[1])
        await play(state, state.players[1], state.answer(state.players[1]))
        await miss(state.players[2])
        state.concludeEarly()
        #expect(state.firstTries == 1 && state.totalAttempts == 4)
    }

    @Test func theOlaRisesAtTenPercentAndRestsAfterTwentyTwo() {
        func near(_ time: Double, _ value: Double) -> Bool { abs(PitchView.wave(time) - value) < 0.001 }
        #expect(PitchView.wave(-1) == 0 && near(0.24, 1) && near(2.4 + 0.24, 1))
        #expect(near(0.12, 0.5) && PitchView.wave(0.6) == 0)
    }
}

/// Off the main actor: decoding the files there would delay the reveal timers of the other tests.
@Suite struct SoundsTests {
    @Test func theSoundSwitchIsRemembered() {
        let suite = UserDefaults(suiteName: UUID().uuidString)!
        #expect(Sounds(defaults: suite).on)
        Sounds(defaults: suite).toggle()
        #expect(!Sounds(defaults: suite).on)
    }

    @Test func theSitesFilesAreInTheAppAndTheDingsFallOnTheirTiles() {
        for name in ["fischio", "yeah", "ohhh", "boato"] { #expect(!Sounds.clip(name).isEmpty, "\(name).m4a") }
        #expect(Sounds.clip("fischio").count > Int(0.5 * Sounds.rate))
        // A ding (0.25 s) on the second tile, 75 ms in, outlasts every flip.
        #expect(Sounds.flips([.absent, .correct, .absent], stagger: 75).count == Int(0.075 * Sounds.rate) + Int(0.25 * Sounds.rate))
    }
}

@MainActor struct PitchTests {
    @Test func aLongNameDoesNotGrowTheShirtsCard() {
        func size(_ outcome: String?) -> CGSize {
            let player = Challenge.Player(playerId: "1", jersey: "77", name: "Kvaratskhelia", grid: "KVARATSKHELIA", goals: 0)
            let card = PlayerView(player: player, role: "attaccante", shirt: nil, outcome: outcome, guessed: outcome != nil, attempts: 1)
            return UIHostingController(rootView: card).sizeThatFits(in: CGSize(width: 370, height: 600))
        }
        #expect(size(nil).width == 68)
        #expect(size("Rui") == size(nil))
        #expect(size("Kvaratskhelia") == size(nil))
    }
}
