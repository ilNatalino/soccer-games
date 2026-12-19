import Foundation
import Observation

/// The tries of the shirts being played, per shirt, saved by game_id/team_id after every submit.
@Observable final class GameState {
    static let maxAttempts = 6

    private(set) var challenge: Challenge
    private let defaults: UserDefaults
    private(set) var endedEarly = false
    private(set) var attempts: [String: [String]] = [:]
    var drafts: [String: String] = [:]
    var selected: String?
    /// The shirt whose last row is still flipping: its outcome stays hidden until the sequence ends.
    private(set) var revealing: String?
    /// How many times each shirt was celebrated; a changing count triggers the accent.
    private(set) var celebrations: [String: Int] = [:]

    /// What is saved after every submit, like the site's `missing-xi:strikerapi:<game_id>:<team_id>:v1`.
    struct Progress: Codable {
        var endedEarly: Bool
        var selected: String?
        var attempts: [String: [String]]
        var names: [String: String]
    }

    init(challenge: Challenge, defaults: UserDefaults = .standard) {
        self.challenge = challenge
        self.defaults = defaults
        restore()
    }

    private var key: String { "missing-xi:\(challenge.gameId):\(challenge.quizTeam.teamId):v1" }

    var players: [Challenge.Player] { challenge.lines.flatMap(\.players) }

    private func save() {
        let progress = Progress(
            endedEarly: endedEarly, selected: selected, attempts: attempts,
            names: Dictionary(uniqueKeysWithValues: players.map { ($0.id, $0.name) }))
        defaults.set(try? JSONEncoder().encode(progress), forKey: key)
    }

    /// Like the site, a save that does not fit every shirt (tries, lengths, a guess before the last) is ignored whole.
    private func restore() {
        guard let data = defaults.data(forKey: key), let saved = try? JSONDecoder().decode(Progress.self, from: data) else { return }
        var restored = challenge
        for line in restored.lines.indices {
            for index in restored.lines[line].players.indices {
                var player = restored.lines[line].players[index]
                guard let name = saved.names[player.id], !letters(name).isEmpty, case let tries = saved.attempts[player.id] ?? [], tries.count <= Self.maxAttempts else { return }
                player.name = name
                player.grid = name.split(whereSeparator: \.isWhitespace).map { letters(String($0)) }.joined(separator: " ")
                let answer = answer(player)
                guard tries.enumerated().allSatisfy({ i, guess in guess.count == answer.count && letters(guess) == guess && (guess != answer || i == tries.count - 1) }) else { return }
                restored.lines[line].players[index] = player
            }
        }
        challenge = restored
        attempts = saved.attempts.filter { !$0.value.isEmpty }
        endedEarly = saved.endedEarly
        selected = saved.selected.flatMap { player($0) }?.id
    }

    var remaining: Int { players.filter { outcome(of: $0) == nil }.count }

    var guessedCount: Int { players.filter { outcome(of: $0) == .guessed }.count }

    var totalAttempts: Int { attempts.values.reduce(0) { $0 + $1.count } }

    /// Every shirt is closed and the last row has finished flipping.
    var finished: Bool { remaining == 0 && revealing == nil }

    func concludeEarly() {
        endReveal()
        endedEarly = true
        save()
    }

    func player(_ id: String) -> Challenge.Player? {
        challenge.lines.lazy.flatMap(\.players).first { $0.id == id }
    }

    func answer(_ player: Challenge.Player) -> String {
        player.grid.replacingOccurrences(of: " ", with: "")
    }

    func attempts(of player: Challenge.Player) -> [String] { attempts[player.id] ?? [] }

    func draft(of player: Challenge.Player) -> String { drafts[player.id] ?? "" }

    enum Outcome { case guessed, revealed }

    /// Whether the shirt is closed, ignoring the flip still in progress.
    func outcome(of player: Challenge.Player) -> Outcome? {
        let tries = attempts(of: player)
        if tries.contains(answer(player)) { return .guessed }
        return endedEarly || tries.count == Self.maxAttempts ? .revealed : nil
    }

    func visibleOutcome(of player: Challenge.Player) -> Outcome? {
        revealing == player.id ? nil : outcome(of: player)
    }

    func edit(_ player: Challenge.Player, to text: String) {
        guard outcome(of: player) == nil else { return }
        drafts[player.id] = String(letters(text).prefix(answer(player).count))
    }

    func canSubmit(_ player: Challenge.Player) -> Bool {
        outcome(of: player) == nil && draft(of: player).count == answer(player).count
    }

    func select(_ player: Challenge.Player) {
        if selected != player.id { endReveal() }
        selected = player.id
        save()
    }

    /// Adds the draft as a try and starts its reveal; `animated` is false with «Riduci movimento».
    func submit(_ player: Challenge.Player, animated: Bool) async {
        guard canSubmit(player) else { return }
        attempts[player.id, default: []].append(draft(of: player))
        drafts[player.id] = ""
        save()
        guard animated else { return endReveal(for: player) }

        revealing = player.id
        let flips = Self.flipDuration(letters: answer(player).count)
        try? await Task.sleep(for: .milliseconds(flips))
        if revealing == player.id { endReveal() }
    }

    func endReveal() {
        guard let id = revealing, let player = player(id) else { return }
        endReveal(for: player)
    }

    private func endReveal(for player: Challenge.Player) {
        revealing = nil
        if outcome(of: player) == .guessed { celebrations[player.id, default: 0] += 1 }
    }

    /// Tiles flip 75 ms apart, squeezed to fit about 800 ms, plus the last tile's own 130 ms.
    static func stagger(letters: Int) -> Double { min(75, 670 / Double(max(1, letters - 1))) }

    static func flipDuration(letters: Int) -> Int { Int(stagger(letters: letters) * Double(max(0, letters - 1)) + 130) }
}
