import Foundation
import Observation

/// The tries of the shirts being played, per shirt, saved by game_id/team_id after every submit.
@Observable final class GameState {
    static let maxAttempts = 6

    private(set) var challenge: Challenge
    private let defaults: UserDefaults
    private let streak: Streak
    private(set) var endedEarly = false
    private(set) var attempts: [String: [String]] = [:]
    var drafts: [String: String] = [:]
    var selected: String?
    /// The shirt whose last row is still flipping: its outcome stays hidden until the sequence ends.
    private(set) var revealing: String?
    /// How many times each shirt was celebrated; a changing count triggers the accent.
    private(set) var celebrations: [String: Int] = [:]
    /// The last shirt has just closed with all eleven guessed: false when a won challenge is reopened.
    private(set) var justWon = false
    /// Sounds follow only what was just played: restoring a save plays nothing.
    @ObservationIgnored private let play: (Cue) -> Void

    /// What is saved after every submit, like the site's `missing-xi:strikerapi:<game_id>:<team_id>:v1`.
    struct Progress: Codable {
        var endedEarly: Bool
        var selected: String?
        var attempts: [String: [String]]
        var names: [String: String]
    }

    init(challenge: Challenge, defaults: UserDefaults = .standard, streak: Streak = .shared, play: @escaping (Cue) -> Void = { Sounds.shared.play($0) }) {
        self.challenge = challenge
        self.defaults = defaults
        self.streak = streak
        self.play = play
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

    /// The starters guessed at the first try.
    var firstTries: Int { players.filter { outcome(of: $0) == .guessed && attempts(of: $0).count == 1 }.count }

    /// Every shirt is closed and the last row has finished flipping.
    var finished: Bool { remaining == 0 && revealing == nil }

    /// The recap's headline and quote by band of guessed starters: 11, 8–10, at least 4, fewer. Like the site's `frontPage`.
    /// `level` is the edge of the challenge's pennant: tricolour, silver, bronze, plain.
    var recap: (headline: String, quote: String, level: Int) {
        let missed = players.count - guessedCount
        if missed == 0 { return ("Una memoria da scudetto", "\(Self.attemptsLabel(totalAttempts)), nessun rimpianto", 4) }
        if missed <= 3 { return ("Quasi un en plein", missed == 1 ? "Ne è sfuggito solo uno" : "Ne sono sfuggiti solo \(missed)", 2) }
        if Double(guessedCount) >= Double(players.count) / 3 { return ("Una partita a metà", "Qualcuno è rimasto negli spogliatoi", 1) }
        return ("Una serata da dimenticare", "Si riparte dalla prossima giornata", 0)
    }

    /// The saved games of `days` by date, only those concluded.
    static func concluded(on days: [String], in folder: URL = ChallengeFiles.folder, defaults: UserDefaults = .standard) -> [String: GameState] {
        days.reduce(into: [:]) { games, day in
            guard let challenge = ChallengeFiles.saved(day, in: folder) else { return }
            let game = GameState(challenge: challenge, defaults: defaults)
            if game.finished { games[day] = game }
        }
    }

    /// The day of the update from version 1.1, which told the streak only of the perfect challenges: one already concluded is not counted, but nothing is left to remind of.
    static func settle(_ today: String, streak: Streak = .shared, in folder: URL = ChallengeFiles.folder, defaults: UserDefaults = .standard) {
        guard let game = concluded(on: [today], in: folder, defaults: defaults)[today] else { return }
        streak.concluded(today, guessed: 0, of: game.players.count)
    }

    static func attemptsLabel(_ count: Int) -> String { count == 1 ? "1 tentativo" : "\(count) tentativi" }

    /// «Rivela e concludi» plays only the whistle: the chant of a shirt still flipping is skipped.
    func concludeEarly() {
        if revealing != nil { play(.stopFlips) }
        revealing = nil
        endedEarly = true
        save()
        settleStreak()
        streak.refresh()
        play(.whistle(perfect: false))
    }

    /// Saved with the send, so a challenge concluded before midnight counts; `streak.refresh` shows it after the flips.
    private func settleStreak() {
        if remaining == 0 { streak.concluded(challenge.date, guessed: guessedCount, of: players.count) }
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
    /// On the main actor, so SwiftUI never draws the try without its reveal.
    @MainActor func submit(_ player: Challenge.Player, animated: Bool) async {
        guard canSubmit(player) else { return }
        attempts[player.id, default: []].append(draft(of: player))
        drafts[player.id] = ""
        save()
        settleStreak()
        guard animated else { return endReveal(for: player) }

        play(.flips(evaluateGuess(answer: answer(player), guess: attempts(of: player).last!), stagger: Self.stagger(letters: answer(player).count)))
        revealing = player.id
        let flips = Self.flipDuration(letters: answer(player).count)
        try? await Task.sleep(for: .milliseconds(flips))
        if revealing == player.id { endReveal() }
    }

    /// Switching shirt mid-sequence stops the flips, but the shirt's chant still plays.
    func endReveal() {
        guard let id = revealing, let player = player(id) else { return }
        play(.stopFlips)
        endReveal(for: player)
    }

    private func endReveal(for player: Challenge.Player) {
        revealing = nil
        streak.refresh()
        let outcome = outcome(of: player)
        if outcome == .guessed { celebrations[player.id, default: 0] += 1 }
        // On the last shirt the whistle, and the roar with 11 out of 11, replace the shirt's own chant.
        if finished {
            justWon = guessedCount == players.count
            play(.whistle(perfect: justWon))
        } else if outcome == .guessed {
            play(.cheer)
        } else if outcome == .revealed {
            play(.groan)
        }
    }

    /// Tiles flip 75 ms apart, squeezed to fit about 800 ms, plus the last tile's own 130 ms.
    static func stagger(letters: Int) -> Double { min(75, 670 / Double(max(1, letters - 1))) }

    static func flipDuration(letters: Int) -> Int { Int(stagger(letters: letters) * Double(max(0, letters - 1)) + 130) }
}
