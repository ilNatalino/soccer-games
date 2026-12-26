import Foundation
import Testing
@testable import MissingXI

private final class Fixtures {}

@MainActor struct HowToPlayTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!

    @Test func comesUpUntilItIsClosed() {
        #expect(HowToPlayView.isNeeded(defaults))
        HowToPlayView.markSeen(defaults)
        #expect(!HowToPlayView.isNeeded(defaults))
    }

    @Test func staysAwayOnceAChallengeIsStarted() throws {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "2026-11-22", withExtension: "json"))
        let game = GameState(challenge: try ChallengeFiles.decode(Data(contentsOf: url)), defaults: defaults, play: { _ in })
        game.select(game.players[0])
        #expect(!HowToPlayView.isNeeded(defaults))
    }

    @Test func staysAwayFromAStreakOfVersion11() {
        defaults.set(Data(#"{"current":5,"record":9,"lastWin":"2026-11-21"}"#.utf8), forKey: "missing-xi:streak:v1")
        #expect(!HowToPlayView.isNeeded(defaults))
    }

    @Test func playerPanelComesUpUntilItIsClosed() {
        #expect(PlayerHowToPlayView.isNeeded(defaults))
        PlayerHowToPlayView.markSeen(defaults)
        #expect(!PlayerHowToPlayView.isNeeded(defaults))
    }

    @Test func playerPanelStaysAwayOnceAnAttemptIsMade() throws {
        let url = try #require(Bundle(for: Fixtures.self).url(forResource: "giocatore", withExtension: "json"))
        let game = PlayerGame(challenge: try ChallengeFiles.decode(Data(contentsOf: url)), defaults: defaults, play: { _ in })
        game.submit("Moise Kean")
        #expect(!PlayerHowToPlayView.isNeeded(defaults))
    }

    @Test func eachGameLooksOnlyAtItsOwnKeys() {
        HowToPlayView.markSeen(defaults)
        #expect(PlayerHowToPlayView.isNeeded(defaults))
        defaults.removeObject(forKey: "missing-xi:come-si-gioca")
        PlayerHowToPlayView.markSeen(defaults)
        #expect(HowToPlayView.isNeeded(defaults))
    }
}
