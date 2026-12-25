import Foundation

// The published files of the second game (see .scratch/identikit/spec.md).
struct PlayerChallenge: Codable {
    let schemaVersion: Int
    let date: String
    let playerId: String
    let name: String
    let season: String
    let role: String
    let appearances: Int
    let goals: Int
    let penaltiesScored: Int
    let penaltiesMissed: Int
    let assists: Int
    let yellowCards: Int
    let redCards: Int
    let bonus: Double
    let bonusPerGame: Double
    let foot: String
    let age: Int
    let nationality: String
    let jersey: String
    let team: Team
    let shirt: Challenge.Shirt?
    /// The names to choose the answer from.
    let names: [String]

    struct Team: Codable {
        let teamId: String
        let name: String
    }

    /// What a wrong answer uncovers, for example «Età», «25 anni» and «età 25 anni».
    struct Clue {
        let label: String
        let value: String
        let spoken: String
    }

    /// In the order they come out.
    var clues: [Clue] {
        [
            Clue(label: "Piede", value: foot, spoken: "piede \(foot)"),
            Clue(label: "Età", value: "\(age) anni", spoken: "età \(age) anni"),
            Clue(label: "Nazionalità", value: nationality, spoken: "nazionalità \(nationality)"),
            Clue(label: "Maglia", value: jersey, spoken: "maglia numero \(jersey)"),
            Clue(label: "Squadra", value: team.name, spoken: "squadra \(team.name)"),
        ]
    }

    private static let italian = Locale(identifier: "it_IT")

    var penaltiesLabel: String? { penaltiesScored > 0 ? "\(penaltiesScored) su rigore" : nil }
    var bonusLabel: String { bonus.formatted(.number.sign(strategy: .always()).locale(Self.italian)) }
    var bonusPerGameLabel: String { "\(bonusPerGame.formatted(.number.locale(Self.italian))) a partita" }

    /// The card's title: the role, then the name.
    func title(revealed: Bool) -> String { revealed ? name : role.capitalized }

    /// The whole card for VoiceOver.
    func spokenCard(revealed: Bool) -> String {
        func count(_ number: Int, _ one: String, _ many: String) -> String { "\(number) \(number == 1 ? one : many)" }
        let numbers = [
            "\(appearances) presenze",
            "\(goals) gol" + (penaltiesLabel.map { " di cui \($0)" } ?? ""),
            "\(assists) assist",
            count(yellowCards, "giallo", "gialli"),
            count(redCards, "rosso", "rossi"),
            count(penaltiesMissed, "rigore sbagliato", "rigori sbagliati"),
        ].joined(separator: ", ")
        return "\(title(revealed: revealed)), stagione \(season). \(numbers). Bonus e malus: \(bonusLabel.replacing("+", with: "più ")), \(bonusPerGameLabel)."
    }
}
