import Foundation
import Observation

/// The attempts of a challenge of the second game, saved by player_id and season after every one.
@Observable final class PlayerGame {
    static let maxAttempts = 6

    let challenge: PlayerChallenge
    /// The names sent.
    private(set) var attempts: [String] = []
    /// Kept with the attempts: a name corrected later in the files does not take a win away.
    private(set) var guessed = false
    private let defaults: UserDefaults
    private let streak: Streak
    /// Sounds follow only what was just played: restoring a save plays nothing.
    @ObservationIgnored private let play: (Cue) -> Void

    /// What is saved, like the site's `giocatore:<player_id>:<season>:v1`.
    private struct Progress: Codable {
        let attempts: [String]
        let guessed: Bool
    }

    init(challenge: PlayerChallenge, defaults: UserDefaults = .standard, streak: Streak = .player, play: @escaping (Cue) -> Void = { Sounds.shared.play($0) }) {
        self.challenge = challenge
        self.defaults = defaults
        self.streak = streak
        self.play = play
        restore()
    }

    private var key: String { "giocatore:\(challenge.playerId):\(challenge.season):v1" }

    private func save() {
        defaults.set(try? JSONEncoder().encode(Progress(attempts: attempts, guessed: guessed)), forKey: key)
    }

    /// Like the site, a save that does not fit is ignored whole.
    private func restore() {
        guard let data = defaults.data(forKey: key), let saved = try? JSONDecoder().decode(Progress.self, from: data),
              saved.attempts.count <= Self.maxAttempts, !saved.guessed || !saved.attempts.isEmpty else { return }
        attempts = saved.attempts
        guessed = saved.guessed
    }

    var finished: Bool { guessed || attempts.count == Self.maxAttempts }

    /// How many clues are uncovered.
    var discovered: Int { finished ? challenge.clues.count : attempts.count }

    /// The names still to try.
    var names: [String] { challenge.names.filter { !attempts.contains($0) } }

    var wrongNames: [String] { Array(guessed ? attempts.dropLast() : attempts[...]) }

    /// How it went, like the site's `ending`.
    var ending: String { guessed ? "Indovinato al \(attempts.count)° tentativo" : "Non indovinato" }

    /// What VoiceOver says of the last attempt, while there are others.
    var spokenOutcome: String { "Non è \(attempts[attempts.count - 1]). Indizio: \(challenge.clues[attempts.count - 1].spoken)." }

    /// `animated` is false with «Riduci movimento», as in Missing XI: then a clue makes no sound.
    func submit(_ name: String, animated: Bool = true) {
        guard !finished, !attempts.contains(name) else { return }
        attempts.append(name)
        guessed = name == challenge.name
        save()
        if finished {
            // One name guessed out of those sent: perfect only at the first attempt.
            streak.concluded(challenge.date, guessed: guessed ? 1 : 0, of: attempts.count)
            streak.refresh()
        }
        if guessed {
            play(attempts.count == 1 ? .whistle(perfect: true) : .cheer)
        } else if finished {
            play(.groan)
        } else if animated {
            play(.flips([.absent], stagger: 0))
        }
    }
}
