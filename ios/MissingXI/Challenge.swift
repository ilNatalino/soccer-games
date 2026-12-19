import Foundation

// The published challenge files (see .scratch/sfide-json/spec.md). Unknown keys are ignored by JSONDecoder.
struct ChallengeIndex: Codable {
    let schemaVersion: Int
    let dates: [String]
}

struct Challenge: Codable {
    let schemaVersion: Int
    let date: String
    let gameId: String
    let matchDate: String
    let home: Team
    let away: Team
    let quizSide: String
    let formation: String
    let shirt: Shirt?
    var lines: [Line]

    struct Team: Codable {
        let teamId: String
        let name: String
        let score: Int
    }

    struct Shirt: Codable {
        let color: String
        let textColor: String?
        let accentColor: String?
        let pattern: String?
        let bandColors: [String]?
    }

    struct Line: Codable {
        let role: String
        var players: [Player]
    }

    struct Player: Codable, Identifiable {
        let playerId: String
        let jersey: String
        // var: a name saved when the challenge began replaces the file's one (see GameState).
        var name: String
        var grid: String
        let goals: Int

        var id: String { playerId }
    }

    var quizTeam: Team { quizSide == "home" ? home : away }

    /// The historic match date as the site shows it, e.g. «29 agosto 2009».
    var matchDateLabel: String {
        guard let date = try? Date(matchDate, strategy: .iso8601.year().month().day()) else { return matchDate }
        return date.formatted(Date.FormatStyle(date: .long, time: .omitted, locale: Locale(identifier: "it_IT"), timeZone: .gmt))
    }
}

enum ChallengeFiles {
    static let baseURL: URL = {
        #if DEBUG
        // The shared scheme sets SFIDE_URL to `vite preview` on the Mac; untick it in Edit Scheme to use the site.
        if let local = ProcessInfo.processInfo.environment["SFIDE_URL"], let url = URL(string: local) { return url }
        #endif
        return URL(string: "https://soccer-games-weld.vercel.app")!
    }()

    /// Today's challenge date: everyone plays the same day as in Rome, like the site.
    static func today(now: Date = .now) -> String {
        Date.ISO8601FormatStyle(timeZone: TimeZone(identifier: "Europe/Rome")!).year().month().day().format(now)
    }

    /// The challenge of `date`, or nil when the index does not list it.
    static func challenge(for date: String) async throws -> Challenge? {
        let index: ChallengeIndex = try await download("index.json")
        guard index.dates.contains(date) else { return nil }
        return try await download("\(date).json")
    }

    static func decode<T: Decodable>(_ data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(T.self, from: data)
    }

    private static func download<T: Decodable>(_ name: String) async throws -> T {
        let (data, response) = try await URLSession.shared.data(from: baseURL.appending(path: "sfide/\(name)"))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try decode(data)
    }
}
