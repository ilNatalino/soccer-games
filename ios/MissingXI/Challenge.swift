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
        return URL(string: "https://golgames.app")!
    }()

    /// Today's challenge date: everyone plays the same day as in Rome, like the site.
    static func today(now: Date = .now) -> String {
        Date.ISO8601FormatStyle(timeZone: TimeZone(identifier: "Europe/Rome")!).year().month().day().format(now)
    }

    /// The newest index `schema_version` this app can read; with a higher one the new files are left alone.
    static let supportedSchema = 1

    static let rome = TimeZone(identifier: "Europe/Rome")!
    private static let dayStyle = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()

    /// Where the downloaded files live: Application Support, which iOS does not empty like Caches.
    static let folder = URL.applicationSupportDirectory.appending(path: "sfide")
    /// Those of the second game.
    static let playerFolder = URL.applicationSupportDirectory.appending(path: "giocatore")

    /// Today and the seven days before it, newest first, like the site's calendar.
    static func days(now: Date = .now) -> [String] {
        let today = (try? Date(today(now: now), strategy: dayStyle)) ?? now
        return (0..<8).map { dayStyle.format(today.addingTimeInterval(-86_400 * Double($0))) }
    }

    /// The next midnight in Rome, when «Oggi» moves on.
    static func nextMidnight(after now: Date = .now) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = rome
        return calendar.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime) ?? now.addingTimeInterval(3600)
    }

    /// The saved challenge of `date`, readable with no network.
    static func saved(_ date: String, in folder: URL = folder) -> Challenge? { read(date, in: folder) }

    /// The same for the second game.
    static func savedPlayer(_ date: String, in folder: URL = playerFolder) -> PlayerChallenge? { read(date, in: folder) }

    private static func read<T: Decodable>(_ date: String, in folder: URL) -> T? {
        (try? Data(contentsOf: folder.appending(path: "\(date).json"))).flatMap { try? decode($0) }
    }

    /// The dates of every saved challenge, future ones included.
    static func savedDates(in folder: URL = folder) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }
    }

    static func day(after date: String) -> String {
        (try? Date(date, strategy: dayStyle)).map { dayStyle.format($0.addingTimeInterval(86_400)) } ?? date
    }

    /// Downloads the index and the files of the calendar days and later (future ones included) into `folder`, which has the same name on the site.
    /// `fetch` gets a file name; the default revalidates with the ETag. Nil when the index could not be read.
    static func sync<T: Decodable>(_ game: T.Type = Challenge.self, now: Date = .now, in folder: URL = folder, fetch: ((String) async throws -> Data)? = nil) async -> ChallengeIndex? {
        let fetch = fetch ?? { try await download("\(folder.lastPathComponent)/\($0)") }
        guard let index: ChallengeIndex = try? await decode(fetch("index.json")) else { return nil }
        guard index.schemaVersion <= supportedSchema else { return index }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let oldest = days(now: now).last!
        for date in index.dates where date >= oldest {
            // A broken file keeps the saved copy of that day.
            guard let data = try? await fetch("\(date).json"), (try? decode(data) as T) != nil else { continue }
            try? data.write(to: folder.appending(path: "\(date).json"), options: .atomic)
        }
        return index
    }

    static func decode<T: Decodable>(_ data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(T.self, from: data)
    }

    private static func download(_ path: String) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(from: baseURL.appending(path: path))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }
}
