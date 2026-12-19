import Observation

/// The tries of the shirts being played, in memory and per shirt so ticket 03 can save them by game_id/team_id.
@Observable final class GameState {
    static let maxAttempts = 6

    let challenge: Challenge
    private(set) var attempts: [String: [String]] = [:]
    var drafts: [String: String] = [:]
    var selected: String?
    /// The shirt whose last row is still flipping: its outcome stays hidden until the sequence ends.
    private(set) var revealing: String?
    /// How many times each shirt was celebrated; a changing count triggers the accent.
    private(set) var celebrations: [String: Int] = [:]

    init(challenge: Challenge) {
        self.challenge = challenge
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
        return tries.count == Self.maxAttempts ? .revealed : nil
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
    }

    /// Adds the draft as a try and starts its reveal; `animated` is false with «Riduci movimento».
    func submit(_ player: Challenge.Player, animated: Bool) async {
        guard canSubmit(player) else { return }
        attempts[player.id, default: []].append(draft(of: player))
        drafts[player.id] = ""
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
