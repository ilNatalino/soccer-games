import Foundation
import Observation

/// The attempts of a challenge of the second game, saved by player_id and season after every one.
@Observable final class PlayerGame {
    static let maxAttempts = 6

    let challenge: PlayerChallenge
    /// The names sent, or nil for a «Passa».
    private(set) var attempts: [String?] = []
    /// Kept with the attempts: a name corrected later in the files does not take a win away.
    private(set) var guessed = false
    private let defaults: UserDefaults
    /// Sounds follow only what was just played: restoring a save plays nothing.
    @ObservationIgnored private let play: (Cue) -> Void

    /// What is saved, like the site's `giocatore:<player_id>:<season>:v1`.
    private struct Progress: Codable {
        let attempts: [String?]
        let guessed: Bool
    }

    init(challenge: PlayerChallenge, defaults: UserDefaults = .standard, play: @escaping (Cue) -> Void = { Sounds.shared.play($0) }) {
        self.challenge = challenge
        self.defaults = defaults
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

    var wrongNames: [String] { (guessed ? attempts.dropLast() : attempts[...]).compactMap { $0 } }

    /// How it went, like the site's `ending`.
    var ending: (title: String, sentence: String) {
        if !guessed { return ("Ti è sfuggito", "Era \(challenge.name).") }
        if attempts.count == 1 { return ("Al primo colpo!", "Ti sono bastati i numeri.") }
        return (attempts.count <= 3 ? "Occhio da osservatore" : "Ci sei arrivato", "Indovinato al \(attempts.count)° tentativo.")
    }

    /// What VoiceOver says of the last attempt, while there are others.
    var spokenOutcome: String {
        let name = attempts.last.flatMap { $0 }
        return "\(name.map { "Non è \($0). " } ?? "")Indizio: \(challenge.clues[attempts.count - 1].spoken)."
    }

    /// `animated` is false with «Riduci movimento», as in Missing XI: then a clue makes no sound.
    func submit(_ name: String, animated: Bool = true) {
        if !attempts.contains(name) { attempt(name, animated: animated) }
    }

    func pass(animated: Bool = true) { attempt(nil, animated: animated) }

    private func attempt(_ name: String?, animated: Bool) {
        guard !finished else { return }
        attempts.append(name)
        guessed = name == challenge.name
        save()
        if guessed {
            play(attempts.count == 1 ? .whistle(perfect: true) : .cheer)
        } else if finished {
            play(.groan)
        } else if animated {
            play(.flips([.absent], stagger: 0))
        }
    }
}
