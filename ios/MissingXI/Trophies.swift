import Foundation

/// The trophies of Missing XI (see .scratch/trofei/spec.md), counted each time from the challenges and tries saved on the phone.
struct Trophies {
    /// A trophy that grows; level 0 is still locked.
    struct Levelled: Identifiable {
        let id: String
        let name: String
        let count: Int
        let thresholds: [Int]
        /// The club's newest shirt; nil for the other trophies and for clubs without a palette.
        var shirt: Challenge.Shirt?

        var level: Int { thresholds.filter { $0 <= count }.count }
        var next: Int? { thresholds.first { $0 > count } }
        var progress: String { next.map { "\(count) di \($0)" } ?? "\(count), completo" }
        /// What is left to the next level: «ne mancano 3».
        var missing: String? { next.map { $0 - count == 1 ? "ne manca 1" : "ne mancano \($0 - count)" } }
    }

    struct Feat: Identifiable {
        let id: String
        let name: String
        let how: String
        let won: Bool
    }

    static let levels = ["da sbloccare", "bronzo", "argento", "oro", "tricolore"]
    private static let streakID = "streak"

    /// Only the clubs with a guessed player, the most guessed first.
    let clubs: [Levelled]
    let goals: [Levelled]
    let feats: [Feat]

    /// `record` is the longest streak: the only count the challenges cannot tell.
    init(_ challenges: [Challenge], record: Int, defaults: UserDefaults = .standard) {
        var starters = 0, firstTries = 0, perfect = 0
        var roles: [String: Int] = [:]
        var players: [String: Set<String>] = [:], names: [String: String] = [:], shirts: [String: Challenge.Shirt] = [:]
        var clubsOf: [String: Set<String>] = [:], times: [String: Int] = [:]
        var goalkeeperFirst = false, lastTry = false, fiveFirst = false, thirty = false

        // Oldest first: a club keeps its newest name and shirt.
        for challenge in challenges.sorted(by: { $0.date < $1.date }) {
            let club = challenge.quizTeam.teamId
            for team in [challenge.home, challenge.away] { names[team.teamId] = team.name }
            if let shirt = challenge.shirt { shirts[club] = shirt }

            let game = GameState(challenge: challenge, defaults: defaults)
            var firstHere = 0
            for line in game.challenge.lines {
                for player in line.players where game.outcome(of: player) == .guessed {
                    let tries = game.attempts(of: player).count
                    starters += 1
                    roles[line.role, default: 0] += 1
                    players[club, default: []].insert(player.id)
                    clubsOf[player.id, default: []].insert(club)
                    times[player.id, default: 0] += 1
                    if tries == 1 {
                        firstHere += 1
                        if line.role == "portiere" { goalkeeperFirst = true }
                    }
                    if tries == GameState.maxAttempts { lastTry = true }
                }
            }
            firstTries += firstHere
            if firstHere >= 5 { fiveFirst = true }
            if game.guessedCount == game.players.count {
                perfect += 1
                if game.totalAttempts <= 30 { thirty = true }
            }
        }

        clubs = players
            .map { Levelled(id: "club-\($0.key)", name: names[$0.key] ?? "", count: $0.value.count, thresholds: [10, 20, 50], shirt: shirts[$0.key]) }
            .sorted { ($1.count, $0.name) < ($0.count, $1.name) }
        goals = [
            Levelled(id: "starters", name: "Titolari indovinati", count: starters, thresholds: [11, 100, 500, 1000]),
            Levelled(id: "first", name: "Al primo colpo", count: firstTries, thresholds: [1, 10, 50, 200]),
            Levelled(id: "perfect", name: "11 su 11", count: perfect, thresholds: [1, 5, 25, 100]),
            Levelled(id: Self.streakID, name: "Record di streak", count: record, thresholds: [3, 7, 30, 100]),
            Levelled(id: "goalkeepers", name: "Portieri", count: roles["portiere"] ?? 0, thresholds: [5, 25, 100]),
            Levelled(id: "defenders", name: "Difensori", count: roles["difensore"] ?? 0, thresholds: [10, 50, 200]),
            Levelled(id: "midfielders", name: "Centrocampisti", count: (roles["centrocampista"] ?? 0) + (roles["trequartista"] ?? 0), thresholds: [10, 50, 200]),
            Levelled(id: "forwards", name: "Attaccanti", count: roles["attaccante"] ?? 0, thresholds: [10, 50, 200]),
        ]
        feats = [
            Feat(id: "giramondo", name: "Giramondo", how: "Lo stesso giocatore con due club", won: clubsOf.values.contains { $0.count >= 2 }),
            Feat(id: "saracinesca", name: "Saracinesca", how: "Un portiere al primo colpo", won: goalkeeperFirst),
            Feat(id: "cesarini", name: "Zona Cesarini", how: "Un nome al sesto tentativo", won: lastTry),
            Feat(id: "manita", name: "Manita", how: "Cinque nomi al primo colpo in una sfida", won: fiveFirst),
            Feat(id: "fedelissimo", name: "Fedelissimo", how: "Lo stesso giocatore in tre sfide", won: times.values.contains { $0 >= 3 }),
            Feat(id: "falco", name: "Occhio di falco", how: "11 su 11 in 30 tentativi al massimo", won: thirty),
        ]
    }

    /// Every challenge on the phone; the ones never played add nothing.
    // shortcut: reads every file each time, about 0.2 s for a thousand challenges; keep the counts of the old ones if that grows.
    static func saved() -> [Challenge] { ChallengeFiles.savedDates().compactMap { ChallengeFiles.saved($0) } }

    /// «Ci sei quasi»: never the streak, whose missing days would have to come in a row from zero.
    var nearest: Levelled? { Self.nearest(of: (goals + clubs).filter { $0.id != Self.streakID }) }

    /// The trophy with the largest share of its next level done; on ties, the one missing less.
    static func nearest(of trophies: [Levelled]) -> Levelled? {
        trophies.filter { $0.count > 0 }
            .compactMap { trophy in trophy.next.map { (trophy: trophy, share: Double(trophy.count) / Double($0), missing: $0 - trophy.count) } }
            .max { ($0.share, $1.missing) < ($1.share, $0.missing) }?.trophy
    }

    /// The levels and feats that `before` did not have: «Portieri, argento», «Saracinesca».
    func new(since before: Trophies) -> [String] {
        let old = Dictionary(uniqueKeysWithValues: (before.goals + before.clubs).map { ($0.id, $0.level) })
        return (goals + clubs).filter { $0.level > old[$0.id] ?? 0 }.map { "\($0.name), \(Self.levels[$0.level])" }
            + zip(feats, before.feats).filter { $0.won && !$1.won }.map(\.0.name)
    }

    /// What the front page says: the trophies owed to the challenge just concluded, none when it is reopened, and the nearest one.
    static func concluded(_ state: GameState, among challenges: [Challenge] = saved(), record: Int = Streak.shared.record, defaults: UserDefaults = .standard) -> (new: [String], nearest: Levelled?) {
        let trophies = Trophies(challenges, record: record, defaults: defaults)
        guard state.justConcluded else { return ([], trophies.nearest) }
        let before = Trophies(challenges.filter { $0.date != state.challenge.date }, record: state.recordBefore, defaults: defaults)
        return (trophies.new(since: before), trophies.nearest)
    }
}
