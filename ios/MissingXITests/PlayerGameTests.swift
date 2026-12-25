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
    private func game(named name: String = "Mateo Retegui") throws -> PlayerGame {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "giocatore", withExtension: "json"))
        let file = try String(contentsOf: url, encoding: .utf8).replacing("Mateo Retegui", with: name)
        return PlayerGame(challenge: try ChallengeFiles.decode(Data(file.utf8)), defaults: defaults) { [cues] in cues.played.append($0) }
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
        #expect(game.ending == ("Ti è sfuggito", "Era Mateo Retegui."))
        #expect(cues.played == Array(repeating: flip, count: 5) + [.groan])

        game.submit("Mateo Retegui")
        game.pass()
        #expect(game.attempts == wrong && !game.guessed && cues.played.count == 6)
    }

    @Test(arguments: [
        (1, "Al primo colpo!", "Ti sono bastati i numeri."),
        (2, "Occhio da osservatore", "Indovinato al 2° tentativo."),
        (3, "Occhio da osservatore", "Indovinato al 3° tentativo."),
        (4, "Ci sei arrivato", "Indovinato al 4° tentativo."),
        (5, "Ci sei arrivato", "Indovinato al 5° tentativo."),
        (6, "Ci sei arrivato", "Indovinato al 6° tentativo."),
    ])
    func theRightNameEndsTheChallenge(attempt: Int, title: String, sentence: String) throws {
        let game = try game(), mistakes = Array(wrong.prefix(attempt - 1))
        for name in mistakes { game.submit(name) }
        game.submit("Mateo Retegui")
        #expect(game.finished && game.guessed && game.discovered == 5 && game.wrongNames == mistakes)
        #expect(game.ending == (title, sentence))
        #expect(cues.played == mistakes.map { _ in flip } + [attempt == 1 ? .whistle(perfect: true) : .cheer])
    }

    @Test func passingUncoversAClueAndTriesNoName() throws {
        let game = try game()
        game.submit("Moise Kean")
        game.pass()
        #expect(game.attempts == ["Moise Kean", nil] && game.discovered == 2 && game.wrongNames == ["Moise Kean"])
        #expect(game.spokenOutcome == "Indizio: età 25 anni, nato nel 1999.")
        for _ in 0..<4 { game.pass() }
        #expect(game.finished && !game.guessed && game.ending.title == "Ti è sfuggito")
        #expect(cues.played == Array(repeating: flip, count: 5) + [.groan])
    }

    @Test func withReducedMotionOnlyTheEndingsPlay() throws {
        let endings: [([String?], Cue)] = [
            (["Mateo Retegui"], .whistle(perfect: true)),
            (["Moise Kean", nil, "Mateo Retegui"], .cheer),
            (["Moise Kean", nil, nil, nil, nil, nil], .groan),
        ]
        for (attempts, cue) in endings {
            defaults.removeObject(forKey: key)
            let game = try game()
            for name in attempts {
                #expect(cues.played.isEmpty)
                if let name { game.submit(name, animated: false) } else { game.pass(animated: false) }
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
        first.pass()
        cues.played = []
        let second = try game()
        #expect(second.attempts == ["Moise Kean", nil] && second.discovered == 2 && !second.finished)
        #expect(cues.played.isEmpty)
    }

    @Test(arguments: [true, false]) func aFinishedChallengeStaysFinishedInSilence(guessed: Bool) throws {
        let first = try game()
        for _ in 0..<5 { first.pass() }
        first.submit(guessed ? "Mateo Retegui" : "Moise Kean")
        cues.played = []
        let second = try game()
        #expect(second.finished && second.guessed == guessed && second.ending == first.ending)
        second.submit("Marcus Thuram")
        #expect(second.attempts.count == 6 && cues.played.isEmpty)
    }

    @Test func aNameCorrectedAfterTheWinKeepsIt() throws {
        let first = try game(named: "Matteo Reteguì")
        first.submit("Moise Kean")
        first.submit("Matteo Reteguì")
        let second = try game()
        #expect(second.finished && second.guessed && second.wrongNames == ["Moise Kean"])
        #expect(second.ending == ("Occhio da osservatore", "Indovinato al 2° tentativo."))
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
        #"{"attempts":[null,null,null,null,null,null,null],"guessed":false}"#,
    ])
    func aBrokenSaveIsIgnored(save: String) throws {
        defaults.set(Data(save.utf8), forKey: key)
        let game = try game()
        #expect(game.attempts.isEmpty && !game.guessed && !game.finished)
    }

    /// The site has the same one, and Missing XI must not notice this game.
    @Test func theOnlyThingWrittenIsTheSave() throws {
        let before = Set(defaults.dictionaryRepresentation().keys)
        let game = try game()
        game.submit("Moise Kean")
        game.pass()
        let saved = try JSONSerialization.jsonObject(with: #require(defaults.data(forKey: key))) as? NSDictionary
        #expect(saved == ["attempts": ["Moise Kean", NSNull()], "guessed": false])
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
