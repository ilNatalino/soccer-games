import Foundation
import Testing
@testable import MissingXI

private final class Fixtures {}

struct PlayerGameTests {
    private final class Cues { var played: [Cue] = [] }
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!
    private let cues = Cues()
    private let key = "giocatore:554903:2024-25:v1"
    private let wrong = ["Moise Kean", "Ademola Lookman", "Marcus Thuram", "Rafael Leão", "Paulo Dybala", "Mattia Zaccagni"]
    private let flip = Cue.flips([.absent], stagger: 0)

    /// The challenge of Mateo Retegui, under another name if the file had one.
    private func game(named name: String = "Mateo Retegui", on today: Int = 30) throws -> PlayerGame {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "giocatore", withExtension: "json"))
        let file = try String(contentsOf: url, encoding: .utf8).replacing("Mateo Retegui", with: name)
        return PlayerGame(challenge: try ChallengeFiles.decode(Data(file.utf8)), defaults: defaults, streak: streak(on: today)) { [cues] in cues.played.append($0) }
    }

    /// The streak of this game, the app opened on that day of December. The challenge is the one of the 31st.
    private func streak(on day: Int) -> Streak {
        Streak(key: "giocatore:streak:v1", perfect: "al primo tentativo", defaults: defaults,
               today: { "2026-12-\(day)" }, dates: { (20...31).map { "2026-12-\($0)" } })
    }

    @Test func everyMistakeUncoversAClueAndTheSixthEndsTheChallenge() throws {
        let game = try game()
        #expect(game.attempts.isEmpty && game.discovered == 0 && !game.finished)
        for (index, clue) in ["piede destro", "età 25 anni, nato nel 1999", "nazionalità Italia", "numero di maglia 32", "squadra Atalanta"].enumerated() {
            game.submit(wrong[index])
            #expect(game.discovered == index + 1 && !game.finished)
            #expect(game.spokenOutcome == "Non è \(wrong[index]). Indizio: \(clue).")
        }
        game.submit(wrong[5])
        #expect(game.finished && !game.guessed && game.discovered == 5 && game.wrongNames == wrong)
        #expect(game.ending == "Non indovinato")
        #expect(cues.played == Array(repeating: flip, count: 5) + [.groan])

        game.submit("Mateo Retegui")
        #expect(game.attempts == wrong && !game.guessed && cues.played.count == 6)
    }

    @Test(arguments: 1...6) func theRightNameEndsTheChallenge(attempt: Int) throws {
        let game = try game(), mistakes = Array(wrong.prefix(attempt - 1))
        for name in mistakes { game.submit(name) }
        game.submit("Mateo Retegui")
        #expect(game.finished && game.guessed && game.discovered == 5 && game.wrongNames == mistakes)
        #expect(game.ending == "Indovinato al \(attempt)° tentativo")
        #expect(cues.played == mistakes.map { _ in flip } + [attempt == 1 ? .whistle(perfect: true) : .cheer])
    }

    @Test func withReducedMotionOnlyTheEndingsPlay() throws {
        let endings: [([String], Cue)] = [
            (["Mateo Retegui"], .whistle(perfect: true)),
            (["Moise Kean", "Marcus Thuram", "Mateo Retegui"], .cheer),
            (wrong, .groan),
        ]
        for (attempts, cue) in endings {
            defaults.removeObject(forKey: key)
            let game = try game()
            for name in attempts {
                #expect(cues.played.isEmpty)
                game.submit(name, animated: false)
            }
            #expect(game.finished && cues.played == [cue])
            cues.played = []
        }
    }

    @MainActor @Test func aNameAlreadyTriedCostsNothingAndLeavesItsPlaceToAnother() throws {
        let game = try game(), five = suggestions("ma", in: game.names)
        game.submit(five[0])
        game.submit(five[0])
        #expect(game.attempts == [five[0]] && cues.played == [flip])
        #expect(matchingName(five[0], in: game.names) == nil)
        #expect(suggestions("ma", in: game.names).prefix(4) == five.dropFirst() && suggestions("ma", in: game.names).count == 5)
    }

    // The save

    @Test func aStartedChallengeResumesInSilence() throws {
        let first = try game()
        first.submit("Moise Kean")
        first.submit("Marcus Thuram")
        cues.played = []
        let second = try game()
        #expect(second.attempts == ["Moise Kean", "Marcus Thuram"] && second.discovered == 2 && !second.finished)
        #expect(cues.played.isEmpty)
    }

    @Test(arguments: [true, false]) func aFinishedChallengeStaysFinishedInSilence(guessed: Bool) throws {
        let first = try game()
        for name in wrong.dropLast() { first.submit(name) }
        first.submit(guessed ? "Mateo Retegui" : wrong[5])
        cues.played = []
        let second = try game()
        #expect(second.finished && second.guessed == guessed && second.ending == first.ending)
        second.submit("Romelu Lukaku")
        #expect(second.attempts.count == 6 && cues.played.isEmpty)
    }

    @Test func aNameCorrectedAfterTheWinKeepsIt() throws {
        let first = try game(named: "Matteo Reteguì")
        first.submit("Moise Kean")
        first.submit("Matteo Reteguì")
        let second = try game()
        #expect(second.finished && second.guessed && second.wrongNames == ["Moise Kean"])
        #expect(second.ending == "Indovinato al 2° tentativo")
    }

    @Test func aTriedNameNoLongerInTheListIsStillRead() throws {
        defaults.set(Data(#"{"attempts":["Roberto Baggio"],"guessed":false}"#.utf8), forKey: key)
        let game = try game()
        #expect(!game.challenge.names.contains("Roberto Baggio"))
        game.submit("Moise Kean")
        #expect(game.wrongNames == ["Roberto Baggio", "Moise Kean"] && game.discovered == 2)
    }

    @Test(arguments: [
        "Moise Kean",
        "null",
        "[]",
        #"{"attempts":["Moise Kean"]}"#,
        #"{"attempts":"Moise Kean","guessed":false}"#,
        #"{"attempts":["Moise Kean",7],"guessed":false}"#,
        #"{"attempts":["Moise Kean"],"guessed":"no"}"#,
        #"{"attempts":[],"guessed":true}"#,
        #"{"attempts":["a","b","c","d","e","f","g"],"guessed":false}"#,
        // From the days when an attempt could go by without a name.
        #"{"attempts":["Moise Kean",null],"guessed":false}"#,
    ])
    func aBrokenSaveIsIgnored(save: String) throws {
        defaults.set(Data(save.utf8), forKey: key)
        let game = try game()
        #expect(game.attempts.isEmpty && !game.guessed && !game.finished)
    }

    // The streak

    @Test(arguments: 1...6) func theRightNameCountsForTheStreak(attempt: Int) throws {
        let game = try game(on: 31)
        for name in wrong.prefix(attempt - 1) { game.submit(name) }
        #expect(streak(on: 31).current == 0 && streak(on: 31).day == .open)
        game.submit("Mateo Retegui")
        let streak = streak(on: 31)
        #expect(streak.current == 1 && streak.day == (attempt == 1 ? .perfect : .done))
        #expect(streak.spokenLabel == "Streak: 1 giorno, sfida di oggi fatta" + (attempt == 1 ? " al primo tentativo" : ""))
    }

    /// A day without the right name is a skipped one: the next day a joker covers it, or the streak ends.
    @Test(arguments: [false, true]) func sixMistakesAreASkippedDay(joker: Bool) throws {
        defaults.set(Data(#"{"current":7,"record":9,"lastWin":"2026-12-30","jokers":\#(joker ? 1 : 0)}"#.utf8), forKey: "giocatore:streak:v1")
        let game = try game(on: 31)
        for name in wrong { game.submit(name) }
        #expect(streak(on: 31).current == 7 && streak(on: 31).day == .empty)
        let tomorrow = Streak(key: "giocatore:streak:v1", defaults: defaults, today: { "2027-01-01" }, dates: { ["2026-12-31", "2027-01-01"] })
        #expect(tomorrow.current == (joker ? 7 : 0) && tomorrow.jokers == 0 && tomorrow.record == 9)
    }

    @Test func aPastChallengeAndAReopenedOneAddNothing() throws {
        try game(on: 30).submit("Mateo Retegui")
        #expect(streak(on: 30).current == 0 && streak(on: 30).day == .open)
        #expect(try game(on: 31).finished && streak(on: 31).current == 0)
    }

    /// Each game has its own days in a row.
    @Test func theStreakOfMissingXIStaysAsItIs() throws {
        try game(on: 31).submit("Mateo Retegui")
        let other = Streak(defaults: defaults, today: { "2026-12-31" }, dates: { ["2026-12-31"] })
        #expect(other.current == 0 && other.day == .open)
        #expect(streak(on: 31).current == 1)
    }

    /// The site has the same one, and Missing XI must not notice this game.
    @Test func theOnlyThingWrittenIsTheSave() throws {
        let before = Set(defaults.dictionaryRepresentation().keys)
        let game = try game()
        game.submit("Moise Kean")
        game.submit("Marcus Thuram")
        let saved = try JSONSerialization.jsonObject(with: #require(defaults.data(forKey: key))) as? NSDictionary
        #expect(saved == ["attempts": ["Moise Kean", "Marcus Thuram"], "guessed": false])
        game.submit("Mateo Retegui")
        #expect(Set(defaults.dictionaryRepresentation().keys).subtracting(before) == [key])
    }
}

struct NameSearchTests {
    private struct Cases: Decodable {
        struct Suggestions: Decodable { let text: String, found: [String] }
        struct Match: Decodable { let text: String, name: String? }
        let names: [String], suggestions: [Suggestions], matches: [Match]
    }

    /// The cases shared with the site's Playwright test, read straight from the repository.
    @MainActor @Test func matchesTheSharedCases() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "tests/fixtures/name-search.json")
        let cases = try JSONDecoder().decode(Cases.self, from: Data(contentsOf: file))
        #expect(cases.suggestions.count >= 3 && cases.matches.count >= 3)
        for item in cases.suggestions { #expect(suggestions(item.text, in: cases.names) == item.found, "«\(item.text)»") }
        for item in cases.matches { #expect(matchingName(item.text, in: cases.names) == item.name, "«\(item.text)»") }
    }
}
