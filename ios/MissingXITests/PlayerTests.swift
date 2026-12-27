import SwiftUI
import Testing
import UserNotifications
@testable import MissingXI

private final class Fixtures {}

struct PlayerTests {
    /// The published file of 31 December 2026: Mateo Retegui, the example of the spec.
    private func published(_ name: String = "giocatore") throws -> Data {
        try Data(contentsOf: #require(Bundle(for: Fixtures.self).url(forResource: name, withExtension: "json")))
    }

    /// The same footballer with some facts changed.
    private func challenge(_ changes: [String: Any] = [:]) throws -> PlayerChallenge {
        let facts = try #require(JSONSerialization.jsonObject(with: published()) as? [String: Any])
        return try ChallengeFiles.decode(JSONSerialization.data(withJSONObject: facts.merging(changes) { $1 }))
    }

    @Test func decodesAPublishedPlayerFile() throws {
        let challenge: PlayerChallenge = try ChallengeFiles.decode(published())
        #expect(challenge.date == "2026-12-31" && challenge.playerId == "554903" && challenge.name == "Mateo Retegui")
        #expect(challenge.season == "2024-25" && challenge.role == "attaccante")
        #expect(challenge.appearances == 36 && challenge.goals == 25 && challenge.assists == 8)
        #expect(challenge.penaltiesScored == 4 && challenge.starts == 32)
        #expect(challenge.yellowCards == 2 && challenge.redCards == 0)
        #expect(challenge.team.name == "Atalanta" && challenge.shirt?.pattern == "stripes")
        #expect(challenge.names.count == 555 && challenge.names.contains(challenge.name))
        #expect(challenge.link.absoluteString == "https://golgames.app/identikit/2026-12-31/")
        #expect(challenge.picture.path() == "/identikit/figure/554903-2024-25.png")
    }

    @Test func ignoresExtraFieldsAndMissingPalette() throws {
        let challenge = try challenge(["height": 187, "shirt": NSNull()])
        #expect(challenge.name == "Mateo Retegui" && challenge.shirt == nil)
    }

    // What is read and heard

    @Test(arguments: [(false, "Attaccante"), (true, "Mateo Retegui")]) func theCardIsHeardInOneSentence(revealed: Bool, title: String) throws {
        #expect(try challenge().spokenCard(revealed: revealed) == "\(title), stagione 2024-25. 36 presenze, 25 gol di cui 4 su rigore, 8 assist, 2 gialli, 0 rossi, 32 partite da titolare.")
    }

    @Test func oneCardOfAKindIsSingular() throws {
        let challenge = try challenge(["yellow_cards": 1, "red_cards": 1, "penalties_scored": 0, "starts": 1])
        #expect(challenge.spokenCard(revealed: false) == "Attaccante, stagione 2024-25. 36 presenze, 25 gol, 8 assist, 1 giallo, 1 rosso, 1 partita da titolare.")
    }

    @Test func theCluesGoFromTheVaguestToTheMostPrecise() throws {
        let clues = try challenge().clues
        #expect(clues.map(\.label) == ["Piede", "Età", "Nazionalità", "Numero di maglia", "Squadra"])
        #expect(clues.map(\.text) == ["destro", "25\u{a0}anni (1999)", "Italia", "32", "Atalanta"])
        #expect(clues.map(\.spoken) == ["piede destro", "età 25 anni, nato nel 1999", "nazionalità Italia", "numero di maglia 32", "squadra Atalanta"])
    }

    // The numbers on the screen

    /// What the card takes on a screen this wide, between its margins.
    @MainActor private func space(_ challenge: PlayerChallenge, on screen: Double, _ textSize: DynamicTypeSize = .large) -> CGSize {
        UIHostingController(rootView: PlayerCard(challenge: challenge, revealed: false).environment(\.dynamicTypeSize, textSize))
            .sizeThatFits(in: CGSize(width: screen - 40, height: 10_000))
    }

    /// The ball gets what they leave: in rows as high as the drawing's, with the season next to the longest role from an iPhone 17e up.
    @Test @MainActor func theNumbersAreInTwoLowRows() throws {
        #expect(try abs(space(challenge(["role": "centrocampista", "season": "2008-09"]), on: 390).height - 170) < 4)
    }

    /// From the smallest screen, an iPhone SE enlarged in the settings, to an 18 Pro Max, with the widest values of the calendar and every size of the text.
    @Test(arguments: [320.0, 375, 390, 402, 420, 440]) @MainActor func theNumbersFillTheWidthAndNeverStickOut(screen: Double) throws {
        let widest = try challenge([
            "role": "centrocampista", "appearances": 38, "starts": 38, "goals": 36, "penalties_scored": 14, "assists": 18,
            "yellow_cards": 13, "red_cards": 2,
        ])
        let rows = try space(challenge(), on: 402).height
        for textSize in DynamicTypeSize.allCases {
            let space = space(widest, on: screen, textSize)
            // A third of a point is how sizes are rounded.
            #expect(abs(space.width - (screen - 40)) < 0.5, "\(textSize)")
            // Three numbers a row, and no more than two with the accessibility sizes.
            if textSize <= .xxLarge { #expect(space.height < rows * 1.5, "\(textSize)") }
            if textSize.isAccessibilitySize { #expect(space.height > rows * 2, "\(textSize)") }
        }
    }

    // The ball

    /// A picture of a view, and what the view covers of it. The room around is for what would stick out.
    @MainActor private func drawn(_ view: some View) throws -> (picture: Data, covered: Data) {
        let renderer = ImageRenderer(content: view.padding(20))
        renderer.scale = 2
        let picture = try #require(renderer.cgImage), size = picture.width * picture.height
        let covered = try #require(CGContext(
            data: nil, width: picture.width, height: picture.height, bitsPerComponent: 8, bytesPerRow: picture.width,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue))
        covered.draw(picture, in: CGRect(x: 0, y: 0, width: picture.width, height: picture.height))
        return try (#require(picture.dataProvider?.data) as Data, Data(bytes: #require(covered.data), count: size))
    }

    /// With the smallest and the largest ball, whatever the site's calendar has in store.
    @Test @MainActor func everyTextStaysInItsPanel() throws {
        let calendar = URL(filePath: #filePath).appending(path: "../../../src/players/challenges.json").standardized
        let footballers = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: calendar)) as? [String: [String: Any]]).values
        let clues = try footballers.map { try challenge($0.merging(["names": []]) { $1 }).clues }
        for (index, place) in BallPanel.places.enumerated() {
            let every = Dictionary(clues.map { ($0[index].text, $0[index]) }, uniquingKeysWith: { one, _ in one }).values
            for radius in [114.0, 145] {
                func panel(_ clue: PlayerChallenge.Clue, discovered: Bool) throws -> (picture: Data, covered: Data) {
                    try drawn(BallPanel(place: place, clue: clue, discovered: discovered, radius: radius).background(.white, in: place.outline))
                }
                let bare = try panel(.init(label: "", value: "", spoken: ""), discovered: true)
                for (clue, discovered) in every.map({ ($0, true) }) + [(clues[0][index], false)] {
                    let panel = try panel(clue, discovered: discovered), inside = panel.covered == bare.covered, written = panel.picture != bare.picture
                    #expect(inside && written, "\(clue.heard(discovered: discovered)), \(radius)")
                }
            }
        }
    }

    /// With the five clues uncovered, the last attempt changes nothing else in the ball.
    @Test @MainActor func theShirtComesOnlyAtTheEnd() throws {
        let game = PlayerGame(challenge: try challenge(), defaults: UserDefaults(suiteName: UUID().uuidString)!, play: { _ in })
        for name in Self.wrongNames { game.submit(name) }
        let ball = PlayerBall(game: game, radius: 114).frame(width: 375), before = try drawn(ball).picture
        #expect(try drawn(ball).picture == before)
        game.submit("Romelu Lukaku")
        #expect(try drawn(ball).picture != before)
    }

    private static let wrongNames = ["Moise Kean", "Ademola Lookman", "Lautaro Martínez", "Artem Dovbyk", "Paulo Dybala"]
    /// Where the app saves the attempts of a footballer who does not exist, or the tests, run inside it, would touch the real ones.
    private static let progress = "giocatore:prova:2024-25:v1"

    /// SwiftUI describes its views only when an accessibility tool is on, and on a new simulator none is. This is the switch of Xcode's UI tests.
    private static let accessibility: Void? = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW)
        .flatMap { dlsym($0, "_AXSSetAutomationEnabled") }
        .map { unsafeBitCast($0, to: (@convention(c) (Int32) -> Void).self)(1) }

    /// A view in a window of its own, once VoiceOver finds this many things in it.
    @MainActor private func show(_ width: Double, _ height: Double, elements: Int, _ view: () -> some View) async throws -> UIWindow {
        try #require(Self.accessibility != nil)
        // Once, but for the first page of all: the switch takes a moment, and a page opened before stays incomplete.
        for _ in 0..<100 {
            let page = UIHostingController(rootView: view())
            let window = UIWindow(windowScene: try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)), root = UIViewController()
            window.rootViewController = root
            window.isHidden = false
            root.addChild(page)
            root.view.addSubview(page.view)
            // Away from the edges that the phone of the tests keeps for itself.
            page.view.frame = CGRect(x: 0, y: 70, width: width, height: height)
            window.layoutIfNeeded()
            if read(window).count >= elements { return window }
            try await Task.sleep(for: .milliseconds(100))
        }
        return try #require(nil, "The page has never been complete")
    }

    /// A challenge with this much space between the calendar and the bar of the games.
    @MainActor private func open(_ width: Double, _ height: Double, name: String = "Mateo Retegui", attempts: [String] = [], _ textSize: DynamicTypeSize = .large) async throws -> UIWindow {
        // The longest role: next to it there is no room for the season on an iPhone SE or 13 mini.
        // A day gone by, or on its own day the ending would reach the real streak.
        let challenge = try challenge(["player_id": "prova", "date": "2026-11-22", "name": name, "role": "centrocampista"])
        let saved = try JSONSerialization.data(withJSONObject: ["attempts": attempts, "guessed": attempts.last == name])
        defer { UserDefaults.standard.removeObject(forKey: Self.progress) }
        // Card, clues, links, sentence and button make eleven.
        return try await show(width, height, elements: 11) {
            UserDefaults.standard.set(saved, forKey: Self.progress)
            return PlayerChallengeView(challenge: challenge) {}.environment(\.dynamicTypeSize, textSize)
        }
    }

    @MainActor private func elements(in object: NSObject) -> [NSObject] {
        if object.isAccessibilityElement { return [object] }
        return (object.accessibilityElements as? [NSObject] ?? (object as? UIView)?.subviews ?? []).flatMap(elements)
    }

    /// What VoiceOver finds, in the order it reads it, from the top of the page.
    @MainActor private func read(_ window: UIWindow) -> [(label: String, frame: CGRect)] {
        elements(in: window).map { ($0.accessibilityLabel ?? "", $0.accessibilityFrame.offsetBy(dx: 0, dy: -70)) }
    }

    /// The table of the spec: iPhone SE, 13 mini, 17e, 18 Pro and 18 Pro Max.
    @Test(arguments: [(375.0, 458.0, 114.0), (375, 573, 114), (390, 608, 125), (402, 623, 131), (440, 705, 145)])
    @MainActor func theBallTakesTheRoomLeft(width: Double, height: Double, radius: Double) async throws {
        var radii: [Double] = []
        for attempts in 0...5 {
            let page = read(try await open(width, height, attempts: Array(Self.wrongNames.prefix(attempts))))
            let card = page[0].frame, panels = page[1...5], ball = panels.reduce(CGRect.null) { $0.union($1.frame) }
            let bar = try #require(page.first { $0.label == "Chi è?" }).frame
            // The numbers come first, also when the ball is above them.
            #expect(page[0].label.hasPrefix("Centrocampista"))
            #expect(panels.map { String($0.label.prefix { $0 != ":" }) } == ["Piede", "Età", "Nazionalità", "Numero di maglia", "Squadra"])
            #expect(card.minY >= 0 && card.maxY < bar.minY)
            // On the screen it is 1/6, which VoiceOver would call a sixth.
            #expect(page.contains { $0.label == "Tentativo \(attempts + 1) di 6" })
            #expect(height < 500 ? card.maxY < ball.minY : ball.minY >= 0 && ball.maxY < card.minY)
            // Only the smallest ball pushes the names under the bar.
            if attempts > 0, radius > 114 { #expect(page[6].label == Self.wrongNames[0] && page[6].frame.maxY < bar.minY) }
            // How wide the first panel is, with the tilt of the tile.
            radii.append(page[1].frame.width / 0.739)
        }
        #expect(radii.allSatisfy { abs($0 - radius) < 2 && abs($0 - radii[0]) < 0.5 }, "\(radii)")
    }

    /// Up to the largest of the normal sizes; then the clues are in rows, one under the other.
    @Test(arguments: DynamicTypeSize.allCases) @MainActor func theBallStaysUntilTheAccessibilitySizes(textSize: DynamicTypeSize) async throws {
        let clues = read(try await open(402, 623, textSize))[1...5].map(\.frame.minX)
        #expect((Set(clues).count == 1) == textSize.isAccessibilitySize)
    }

    /// In the little that the keyboard of an iPhone SE leaves, where the ball does not fit whole. And in rows.
    @Test(arguments: [DynamicTypeSize.large, .accessibility1]) @MainActor func aNewClueComesWholeIntoView(textSize: DynamicTypeSize) async throws {
        let window = try await open(375, 281, textSize)
        defer { UserDefaults.standard.removeObject(forKey: Self.progress) }
        func views(in view: UIView) -> [UIView] { [view] + view.subviews.flatMap(views) }
        let field = try #require(views(in: window).compactMap { $0 as? UITextField }.first)
        /// Whether the page, which scrolls with an animation, comes to rest as it should.
        func send(_ name: String, _ asItShould: ([(label: String, frame: CGRect)]) -> Bool) async throws -> Bool {
            field.text = name
            field.sendActions(for: .editingChanged)
            _ = field.delegate?.textFieldShouldReturn?(field)
            var before: [CGRect] = []
            for _ in 0..<50 {
                let page = read(window), frames = page.map(\.frame)
                if frames == before, asItShould(page) { return true }
                before = frames
                try await Task.sleep(for: .milliseconds(100))
            }
            return false
        }
        for (index, name) in Self.wrongNames.enumerated() {
            let whole = try await send(name) { page in
                let clue = page[1 + index], bar = page.first { $0.label == "Chi è?" }?.frame.minY ?? 0
                return !clue.label.hasSuffix("da scoprire") && clue.frame.minY >= 0 && clue.frame.maxY <= bar - 10
            }
            #expect(whole, "\(read(window)[1 + index])")
        }
        // The last mistake ends the challenge, and the page goes back to its top.
        let top = try await send("Romelu Lukaku") {
            $0[0].label.hasPrefix("Mateo Retegui") && $0[0].frame.minY >= 0 && $0.suffix(2).map(\.label) == ["Non indovinato. Era Mateo Retegui", "Condividi"]
        }
        #expect(top, "\(read(window))")
    }

    /// Under the field, without moving it, and only while there is no other name to suggest.
    @Test(arguments: [DynamicTypeSize.large, .accessibility2]) @MainActor func aNameWrittenAgainIsSaidAlreadyTried(textSize: DynamicTypeSize) async throws {
        let window = try await open(375, 573, attempts: ["Moise Kean", "Marcus Thuram"], textSize)
        func views(in view: UIView) -> [UIView] { [view] + view.subviews.flatMap(views) }
        let field = try #require(views(in: window).compactMap { $0 as? UITextField }.first)
        var bar: CGRect? { read(window).first { $0.label == "Chi è?" }?.frame }
        let place = try #require(bar)
        var notice: CGRect? { read(window).first { $0.label == "Già provato" }?.frame }
        #expect(notice == nil)
        for (text, expected) in [("kean", true), ("ma", false), ("moise kean", true), ("nessuno così", false), ("Moise Kean", true), ("", false)] {
            field.text = text
            field.sendActions(for: .editingChanged)
            for _ in 0..<50 where (notice != nil) != expected { try await Task.sleep(for: .milliseconds(100)) }
            #expect((notice != nil) == expected, "\(text)")
            #expect(bar == place)
            if let notice { #expect(notice.minY >= place.maxY && notice.maxX <= 375) }
        }
    }

    /// Where the field was, sentence and button side by side, also on an iPhone SE. The ball keeps its size, also when a long name sends the season to another line.
    @Test(arguments: [(375.0, 458.0), (402, 623)]) @MainActor func theEndingTakesThePlaceOfTheField(width: Double, height: Double) async throws {
        let name = "Sergej Milinković-Savić", playing = read(try await open(width, height, name: name))
        for (attempts, sentence) in [
            ([name], "Indovinato al 1° tentativo"),
            (["Moise Kean", "Ademola Lookman", name], "Indovinato al 3° tentativo"),
            (Self.wrongNames + [name], "Indovinato al 6° tentativo"),
            // The name is not on the screen again, only heard.
            (Self.wrongNames + ["Romelu Lukaku"], "Non indovinato. Era Sergej Milinković-Savić"),
        ] {
            let page = read(try await open(width, height, name: name, attempts: attempts)), ending = page.suffix(2).map(\.frame)
            #expect(page.suffix(2).map(\.label) == [sentence, "Condividi"])
            #expect(ending[0].maxX < ending[1].minX && ending.allSatisfy { $0.minY >= height - 90 && $0.maxY <= height }, "\(ending)")
            #expect(page[0].label.hasPrefix(name))
            #expect(page[1...5].map(\.label) == ["Piede: destro", "Età: 25\u{a0}anni (1999)", "Nazionalità: Italia", "Numero di maglia: 32", "Squadra: Atalanta"])
            // The shirt too has the number, but the clue has said it already.
            #expect(!page.contains { ["Chi è?", "Invia", "32"].contains($0.label) })
            #expect(abs(page[1].frame.width - playing[1].frame.width) < 0.1)
        }
    }

    /// With the largest texts too the ending is all in view, the button under the sentence, and leaves room to scroll the rest.
    @Test @MainActor func theEndingFitsWithTheLargestTexts() async throws {
        for attempts in [["Moise Kean", "Sergej Milinković-Savić"], Self.wrongNames + ["Romelu Lukaku"]] {
            let ending = read(try await open(375, 458, name: "Sergej Milinković-Savić", attempts: attempts, .accessibility5)).suffix(2).map(\.frame)
            #expect(ending[0].minY > 200 && ending[0].maxY <= ending[1].minY && ending[1].maxY <= 458, "\(ending)")
            // The bar has stopped growing long before.
            #expect(try await read(open(375, 458, name: "Sergej Milinković-Savić", attempts: attempts, .accessibility2)).suffix(2).map(\.frame) == ending)
        }
    }

    /// This footballer has no picture, and what it would show is heard all the same.
    @Test @MainActor func theSheetGoesFromThePictureToTheButtons() async throws {
        let challenge = try challenge(["player_id": "prova"])
        let sheet = read(try await show(375, 400, elements: 3) { ShareSheet(challenge: challenge) })
        #expect(sheet.map(\.label) == [challenge.spokenCard(revealed: false) + " Chi è?", "Condividi", "Copia il link"])
    }

    /// Never by itself, and it does not stay over the match that the notice opens.
    @Test @MainActor func theSheetOpensWithItsButtonAndClosesWithTheNotice() async throws {
        let last = UserDefaults.standard.string(forKey: "ultimo-gioco")
        defer { UserDefaults.standard.set(last, forKey: "ultimo-gioco") }
        let window = try await open(402, 623, attempts: ["Mateo Retegui"])
        var isOpen: Bool { read(window).contains { $0.label == "Copia il link" } }
        try await Task.sleep(for: .milliseconds(500))
        #expect(!isOpen)
        #expect(elements(in: window).last?.accessibilityActivate() == true)
        for _ in 0..<100 where !isOpen { try await Task.sleep(for: .milliseconds(100)) }
        #expect(isOpen)
        try tapTheNotice()
        for _ in 0..<100 where isOpen { try await Task.sleep(for: .milliseconds(100)) }
        #expect(!isOpen)
    }

    // The files of the two games

    private struct Offline: Error {}
    private func tempFolder() -> URL { URL.temporaryDirectory.appending(path: UUID().uuidString) }
    private func index(_ dates: String...) throws -> Data { try JSONSerialization.data(withJSONObject: ["schema_version": 1, "dates": dates]) }
    private let now = try! Date("2026-12-31T10:00:00Z", strategy: .iso8601)

    /// The names are those of the site's folders too, where the files are downloaded from.
    @Test func eachGameHasItsOwnFolder() {
        #expect(ChallengeFiles.folder.lastPathComponent == "sfide" && ChallengeFiles.playerFolder.lastPathComponent == "giocatore")
    }

    @Test func aGameThatFailsToDownloadLeavesTheOtherAlone() async throws {
        let folder = tempFolder(), playerFolder = tempFolder()
        defer { for folder in [folder, playerFolder] { try? FileManager.default.removeItem(at: folder) } }
        let index = try index("2026-12-31"), lineup = try published("2026-11-22"), player = try published()

        async let failed = ChallengeFiles.sync(now: now, in: folder) { _ in throw Offline() }
        async let players = ChallengeFiles.sync(PlayerChallenge.self, now: now, in: playerFolder) { $0 == "index.json" ? index : player }
        #expect(await failed == nil && ChallengeFiles.saved("2026-12-31", in: folder) == nil)
        #expect(await players?.dates == ["2026-12-31"] && ChallengeFiles.savedPlayer("2026-12-31", in: playerFolder)?.name == "Mateo Retegui")

        // The other way round, and the footballer already saved is still there with no network.
        async let lineups = ChallengeFiles.sync(now: now, in: folder) { $0 == "index.json" ? index : lineup }
        async let offline = ChallengeFiles.sync(PlayerChallenge.self, now: now, in: playerFolder) { _ in throw Offline() }
        #expect(await lineups?.dates == ["2026-12-31"] && ChallengeFiles.saved("2026-12-31", in: folder)?.quizTeam.name == "Inter")
        #expect(await offline == nil && ChallengeFiles.savedPlayer("2026-12-31", in: playerFolder)?.name == "Mateo Retegui")
    }

    @Test func aFileOfTheOtherGameKeepsTheSavedCopy() async throws {
        let folder = tempFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let index = try index("2026-12-31"), lineup = try published("2026-11-22"), player = try published()
        for file in [player, lineup] {
            _ = await ChallengeFiles.sync(PlayerChallenge.self, now: now, in: folder) { $0 == "index.json" ? index : file }
        }
        #expect(ChallengeFiles.savedPlayer("2026-12-31", in: folder)?.name == "Mateo Retegui")
    }

    @MainActor private func tapTheNotice() throws {
        let empty = try NSKeyedArchiver.archivedData(withRootObject: "", requiringSecureCoding: true)
        let response = try #require(UNNotificationResponse(coder: NSKeyedUnarchiver(forReadingFrom: empty)))
        NoticeTap.shared.userNotificationCenter(.current(), didReceive: response) {}
    }

    /// The tap that launches the app can come before its first view, which finds the game to open in what is saved.
    @Test @MainActor func aTapOnTheNoticeOpensMissingXI() throws {
        let last = UserDefaults.standard.string(forKey: "ultimo-gioco")
        defer { UserDefaults.standard.set(last, forKey: "ultimo-gioco") }
        UserDefaults.standard.set("giocatore", forKey: "ultimo-gioco")
        try tapTheNotice()
        #expect(UserDefaults.standard.string(forKey: "ultimo-gioco") == "missing-xi")
    }
}
