import SwiftUI
import Testing
import UserNotifications
@testable import MissingXI

private final class Fixtures {}

struct PlayerTests {
    /// The published file of 31 December 2026: Mateo Retegui, the example of the spec.
    private func published(_ name: String = "giocatore") throws -> Data {
        try Data(contentsOf: #require(Bundle(for: Fixtures.self).url(forResource: name, withExtension: "json")))
    }

    /// The same footballer with some facts changed.
    private func challenge(_ changes: [String: Any] = [:]) throws -> PlayerChallenge {
        let facts = try #require(JSONSerialization.jsonObject(with: published()) as? [String: Any])
        return try ChallengeFiles.decode(JSONSerialization.data(withJSONObject: facts.merging(changes) { $1 }))
    }

    @Test func decodesAPublishedPlayerFile() throws {
        let challenge: PlayerChallenge = try ChallengeFiles.decode(published())
        #expect(challenge.date == "2026-12-31" && challenge.playerId == "554903" && challenge.name == "Mateo Retegui")
        #expect(challenge.season == "2024-25" && challenge.role == "attaccante")
        #expect(challenge.appearances == 36 && challenge.goals == 25 && challenge.assists == 8)
        #expect(challenge.penaltiesScored == 4 && challenge.starts == 32)
        #expect(challenge.yellowCards == 2 && challenge.redCards == 0)
        #expect(challenge.bonus == 82 && challenge.bonusPerGame == 2.28)
        #expect(challenge.team.name == "Atalanta" && challenge.shirt?.pattern == "stripes")
        #expect(challenge.names.count == 555 && challenge.names.contains(challenge.name))
    }

    @Test func ignoresExtraFieldsAndMissingPalette() throws {
        let challenge = try challenge(["height": 187, "shirt": NSNull()])
        #expect(challenge.name == "Mateo Retegui" && challenge.shirt == nil)
    }

    // What is read and heard

    @Test(arguments: [(false, "Attaccante"), (true, "Mateo Retegui")]) func theCardIsHeardInOneSentence(revealed: Bool, title: String) throws {
        #expect(try challenge().spokenCard(revealed: revealed) == "\(title), stagione 2024-25. 36 presenze, 25 gol di cui 4 su rigore, 8 assist, 2 gialli, 0 rossi, 32 partite da titolare. Bonus e malus: più 82, 2,28 a partita.")
    }

    @Test func oneCardOfAKindIsSingular() throws {
        let challenge = try challenge(["yellow_cards": 1, "red_cards": 1, "penalties_scored": 0, "starts": 1, "bonus": 81.5, "bonus_per_game": 2.26])
        #expect(challenge.spokenCard(revealed: false) == "Attaccante, stagione 2024-25. 36 presenze, 25 gol, 8 assist, 1 giallo, 1 rosso, 1 partita da titolare. Bonus e malus: più 81,5, 2,26 a partita.")
    }

    @Test func theCluesGoFromTheVaguestToTheMostPrecise() throws {
        let clues = try challenge().clues
        #expect(clues.map(\.label) == ["Piede", "Età", "Nazionalità", "Numero di maglia", "Squadra"])
        #expect(clues.map(\.value) == ["destro", "25 anni (1999)", "Italia", "32", "Atalanta"])
        #expect(clues.map(\.spoken) == ["piede destro", "età 25 anni, nato nel 1999", "nazionalità Italia", "numero di maglia 32", "squadra Atalanta"])
    }

    /// Like the site's, whatever the language of the phone.
    @Test(arguments: [(82, 2.28, "+82", "2,28"), (32.5, 1.6, "+32,5", "1,6"), (-1.5, 0, "-1,5", "0")])
    func theTotalHasItsSignAndAComma(bonus: Double, perGame: Double, total: String, average: String) throws {
        let challenge = try challenge(["bonus": bonus, "bonus_per_game": perGame])
        #expect(challenge.bonusLabel == total && challenge.bonusPerGameLabel == average)
    }

    // The numbers on the screen

    /// What the card takes on a screen this wide, between its margins.
    @MainActor private func space(_ challenge: PlayerChallenge, on screen: Double, _ textSize: DynamicTypeSize = .large) -> CGSize {
        UIHostingController(rootView: PlayerCard(challenge: challenge, revealed: false).environment(\.dynamicTypeSize, textSize))
            .sizeThatFits(in: CGSize(width: screen - 40, height: 10_000))
    }

    /// The ball gets what they leave: in rows as high as the drawing's, on the phone it was made for.
    @Test @MainActor func theEightNumbersAreInTwoLowRows() throws {
        #expect(try abs(space(challenge(), on: 402).height - 170) < 4)
    }

    /// From an iPhone SE to an 18 Pro Max, with the widest values of the calendar and every size of the text.
    @Test(arguments: [375.0, 390, 402, 420, 440]) @MainActor func theNumbersFillTheWidthAndNeverStickOut(screen: Double) throws {
        let widest = try challenge([
            "role": "centrocampista", "appearances": 38, "starts": 38, "goals": 36, "penalties_scored": 14, "assists": 18,
            "yellow_cards": 13, "red_cards": 2, "bonus": 108.5, "bonus_per_game": 3.39,
        ])
        let rows = try space(challenge(), on: 402).height
        for textSize in DynamicTypeSize.allCases {
            let space = space(widest, on: screen, textSize)
            // A third of a point is how sizes are rounded.
            #expect(abs(space.width - (screen - 40)) < 0.5, "\(textSize)")
            // Four numbers a row, and no more than two with the accessibility sizes.
            if textSize <= .xxLarge { #expect(space.height < rows * 1.5, "\(textSize)") }
            if textSize.isAccessibilitySize { #expect(space.height > rows * 2, "\(textSize)") }
        }
    }

    // The files of the two games

    private struct Offline: Error {}
    private func tempFolder() -> URL { URL.temporaryDirectory.appending(path: UUID().uuidString) }
    private func index(_ dates: String...) throws -> Data { try JSONSerialization.data(withJSONObject: ["schema_version": 1, "dates": dates]) }
    private let now = try! Date("2026-12-31T10:00:00Z", strategy: .iso8601)

    /// The names are those of the site's folders too, where the files are downloaded from.
    @Test func eachGameHasItsOwnFolder() {
        #expect(ChallengeFiles.folder.lastPathComponent == "sfide" && ChallengeFiles.playerFolder.lastPathComponent == "giocatore")
    }

    @Test func aGameThatFailsToDownloadLeavesTheOtherAlone() async throws {
        let folder = tempFolder(), playerFolder = tempFolder()
        defer { for folder in [folder, playerFolder] { try? FileManager.default.removeItem(at: folder) } }
        let index = try index("2026-12-31"), lineup = try published("2026-11-22"), player = try published()

        async let failed = ChallengeFiles.sync(now: now, in: folder) { _ in throw Offline() }
        async let players = ChallengeFiles.sync(PlayerChallenge.self, now: now, in: playerFolder) { $0 == "index.json" ? index : player }
        #expect(await failed == nil && ChallengeFiles.saved("2026-12-31", in: folder) == nil)
        #expect(await players?.dates == ["2026-12-31"] && ChallengeFiles.savedPlayer("2026-12-31", in: playerFolder)?.name == "Mateo Retegui")

        // The other way round, and the footballer already saved is still there with no network.
        async let lineups = ChallengeFiles.sync(now: now, in: folder) { $0 == "index.json" ? index : lineup }
        async let offline = ChallengeFiles.sync(PlayerChallenge.self, now: now, in: playerFolder) { _ in throw Offline() }
        #expect(await lineups?.dates == ["2026-12-31"] && ChallengeFiles.saved("2026-12-31", in: folder)?.quizTeam.name == "Inter")
        #expect(await offline == nil && ChallengeFiles.savedPlayer("2026-12-31", in: playerFolder)?.name == "Mateo Retegui")
    }

    @Test func aFileOfTheOtherGameKeepsTheSavedCopy() async throws {
        let folder = tempFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let index = try index("2026-12-31"), lineup = try published("2026-11-22"), player = try published()
        for file in [player, lineup] {
            _ = await ChallengeFiles.sync(PlayerChallenge.self, now: now, in: folder) { $0 == "index.json" ? index : file }
        }
        #expect(ChallengeFiles.savedPlayer("2026-12-31", in: folder)?.name == "Mateo Retegui")
    }

    /// The tap that launches the app can come before its first view, which finds the game to open in what is saved.
    @Test @MainActor func aTapOnTheNoticeOpensMissingXI() throws {
        let empty = try NSKeyedArchiver.archivedData(withRootObject: "", requiringSecureCoding: true)
        let response = try #require(UNNotificationResponse(coder: NSKeyedUnarchiver(forReadingFrom: empty)))
        let last = UserDefaults.standard.string(forKey: "ultimo-gioco")
        defer { UserDefaults.standard.set(last, forKey: "ultimo-gioco") }
        UserDefaults.standard.set("giocatore", forKey: "ultimo-gioco")
        NoticeTap.shared.userNotificationCenter(.current(), didReceive: response) {}
        #expect(UserDefaults.standard.string(forKey: "ultimo-gioco") == "missing-xi")
    }
}
