import SwiftUI

/// The trophy wall (see .scratch/trofei/spec.md): every trophy is a pennant, and its fringe tells the level.
struct TrophiesView: View {
    /// Counted when the wall opens: the links that lead here build it long before.
    @State private var trophies: Trophies?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    // Four and three pennants a row, fewer as the text grows.
    @ScaledMetric(relativeTo: .footnote) private var narrow = 80.0
    @ScaledMetric(relativeTo: .footnote) private var wide = 110.0
    /// The star on the joker's card, growing with the card.
    @ScaledMetric(relativeTo: .largeTitle) private var star = 13.0

    private static let muted = Color(hex: "#bfe0da")

    var body: some View {
        ScrollView {
            if let trophies {
                VStack(alignment: .leading, spacing: 32) {
                    streak
                    section("Club") {
                        if trophies.clubs.isEmpty {
                            Text("Qui arrivano i club dei giocatori che indovini.").font(.callout).foregroundStyle(Self.muted)
                        } else {
                            grid(narrow) { ForEach(trophies.clubs) { cell($0, width: 86) } }
                        }
                    }
                    section("Traguardi") { grid(wide) { ForEach(trophies.goals) { cell($0, width: 112) } } }
                    section("Imprese") {
                        grid(wide) {
                            ForEach(trophies.feats) { feat in
                                caption(feat.name, feat.won ? "Vinto" : feat.how) {
                                    PennantView(feat).frame(width: 112)
                                }
                                .accessibilityLabel(feat.won ? "\(feat.name), vinto" : "\(feat.name), da sbloccare, \(feat.how)")
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 20)
            }
        }
        .foregroundStyle(.white)
        .background(Color(hex: "#10403d"))
        .onAppear { trophies = Trophies.current }
        .onChange(of: NoticeTap.shared.count) { dismiss() }
        .navigationTitle("Trofei")
        .navigationBarTitleDisplayMode(.inline)
        // The system's back button cannot lose its glass capsule on iOS 26, and hiding it turns the swipe back off.
        .navigationBarBackButtonHidden()
        .background { SwipeBack() }
        .toolbar {
            if #available(iOS 26, *) {
                ToolbarItem(placement: .topBarLeading) { backButton }.sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .topBarTrailing) { StreakBadge() }.sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .topBarLeading) { backButton }
                ToolbarItem(placement: .topBarTrailing) { StreakBadge() }
            }
        }
        .toolbarBackground(Color.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private var backButton: some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left")
                .font(.headline)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .tint(.white)
        .accessibilityLabel("Indietro")
    }

    private var streak: some View {
        let streak = Streak.shared
        // From the bottom: the icons are not all as tall, the numbers are.
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 14)) : AnyLayout(HStackLayout(alignment: .bottom, spacing: 0))
        return section("Streak") {
            layout {
                icon("flame") { BigNumber("\(streak.current)", streak.current == 1 ? "giorno" : "giorni") }
                icon("trophy") { BigNumber("\(streak.record)", "record") }
                icon("rectangle.portrait.on.rectangle.portrait.angled", starred: true) { BigNumber("\(streak.jokers)/\(Streak.maxJokers)", "jolly") }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Streak: \(Streak.daysLabel(streak.current)). Record: \(Streak.daysLabel(streak.record)). Jolly: \(streak.jokers) di \(Streak.maxJokers).")
        }
    }

    /// Every icon looks like the bar's flame: an outline until today's challenge counts, then filled with its colour.
    private func icon(_ symbol: String, starred: Bool = false, @ViewBuilder number: () -> some View) -> some View {
        let flame = StreakBadge().flame, filled = flame.symbol != "flame"
        return VStack(spacing: 4) {
            // Filled or not, it takes the room of its outline: the filled card alone would sit higher than the others.
            Image(systemName: symbol).hidden()
                .overlay(alignment: .centerLastTextBaseline) { Image(systemName: filled ? symbol + ".fill" : symbol) }
                .overlay(alignment: .centerLastTextBaseline) {
                    // In the middle of the front card, and cut out of it once filled.
                    if starred {
                        Image(systemName: "star.fill")
                            .font(.system(size: star))
                            .offset(x: star * 0.37, y: star * -0.23)
                            .blendMode(filled ? .destinationOut : .normal)
                    }
                }
                .font(.largeTitle)
                .compositingGroup()
                .foregroundStyle(flame.color)
            number()
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title3.weight(.heavy)).accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func grid(_ minimum: Double, @ViewBuilder content: () -> some View) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: min(minimum, 300)), spacing: 4, alignment: .top)], spacing: 20, content: content)
    }

    private func cell(_ trophy: Trophies.Levelled, width: Double) -> some View {
        caption(trophy.name, trophy.progress) { PennantView(trophy).frame(width: width) }
            .accessibilityLabel("\(trophy.name), \(trophy.level == 0 ? "" : "livello ")\(Trophies.levels[trophy.level]), \(trophy.progress)")
    }

    private func caption(_ name: String, _ detail: String, @ViewBuilder pennant: () -> some View) -> some View {
        VStack(spacing: 5) {
            pennant()
            VStack(spacing: 0) {
                Text(name).fontWeight(.bold)
                Text(detail).foregroundStyle(Self.muted)
            }
            .font(.footnote)
            .multilineTextAlignment(.center)
        }
        .accessibilityElement(children: .ignore)
    }
}

/// Keeps the swipe back alive on a screen without the system's back button, by lifting the check that refuses it.
private struct SwipeBack: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController { Controller() }
    func updateUIViewController(_ controller: UIViewController, context: Context) {}

    private final class Controller: UIViewController {
        private var lifted: [(gesture: UIGestureRecognizer, check: UIGestureRecognizerDelegate?)] = []

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard lifted.isEmpty, let navigation = navigationController else { return }
            var gestures = [navigation.interactivePopGestureRecognizer]
            if #available(iOS 26, *) { gestures.append(navigation.interactiveContentPopGestureRecognizer) }
            lifted = gestures.compactMap { $0 }.map { ($0, $0.delegate) }
            for (gesture, _) in lifted { gesture.delegate = nil }
        }

        // Without its check a swipe on the first screen would freeze the app.
        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            for (gesture, check) in lifted { gesture.delegate = check }
            lifted = []
        }
    }
}

/// A pennant drawn on the 124 × 156 grid of the chosen mockup (variant 8A).
struct PennantView: View {
    /// A result is the pennant of a challenge in the recap (see .scratch/riepilogo/spec.md), not a trophy.
    enum Field { case club(Challenge.Shirt?), plain(String), feat, result(Challenge.Shirt?, of: Int) }
    enum Mark { case symbol(String), text(String) }

    let field: Field
    /// Zero is locked: a dashed outline with no fringe. A feat is either locked or won. For a result, zero is a plain edge.
    let level: Int
    var stars = 0
    var mark: Mark?
    var number: Int?
    /// The small results in a row: no cord, rod or tassels.
    var bare = false

    private static let outline = Path { path in
        path.addLines([CGPoint(x: 6, y: 14), CGPoint(x: 94, y: 14), CGPoint(x: 94, y: 94), CGPoint(x: 50, y: 134), CGPoint(x: 6, y: 94)])
        path.closeSubpath()
    }
    private static let star: [(Double, Double)] = [
        (12, 1.5), (15.2, 8.5), (22.8, 9.3), (17.1, 14.4), (18.7, 21.9), (12, 18.1), (5.3, 21.9), (6.9, 14.4), (1.2, 9.3), (8.8, 8.5),
    ]
    private static let cloth = CGRect(x: 6, y: 14, width: 88, height: 122)
    private var isFeat: Bool { if case .feat = field { true } else { false } }
    /// A result without its number is a challenge not concluded.
    private var isLocked: Bool { if case .result = field { number == nil } else { level == 0 } }

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 124, y: size.width / 124)
            context.translateBy(x: 12, y: 2)
            if isLocked { drawLocked(in: context) } else { drawWon(in: context) }
            guard !bare else { return }
            // The cord and the wooden rod.
            context.stroke(Path { $0.addLines([CGPoint(x: 6, y: 12), CGPoint(x: 50, y: 0), CGPoint(x: 94, y: 12)]) }, with: .color(Color(hex: "#e9dcc0")), lineWidth: 1.5)
            context.fill(Path(roundedRect: CGRect(x: -3, y: 9, width: 106, height: 6.5), cornerRadius: 3.2), with: .color(Color(hex: "#c9974f")))
        }
        .aspectRatio(124 / 156, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func drawLocked(in context: GraphicsContext) {
        let line = Color(hex: "#8fc0b8"), ink = Color(hex: "#d6efea")
        context.fill(Self.outline, with: .color(line.opacity(0.08)))
        // Thicker on the small one, or it fades.
        context.stroke(Self.outline, with: .color(line), style: bare ? StrokeStyle(lineWidth: 3, dash: [8, 7]) : StrokeStyle(lineWidth: 2, dash: [6, 5]))
        if let number { draw("\(number)", size: 34, weight: .heavy, at: 66, ink, in: context) } else { draw(mark, size: 36, at: 64, ink, in: context) }
    }

    private func drawWon(in context: GraphicsContext) {
        if level > 0 {
            let fringe: Double = isFeat ? 7 : [5, 8, 12, 12][level - 1]
            let tip = Path { $0.addLines([CGPoint(x: 6, y: 94), CGPoint(x: 50, y: 134), CGPoint(x: 94, y: 94)]) }
            context.stroke(tip, with: metal, style: StrokeStyle(lineWidth: 2 * fringe + 3, dash: [2.6, 1.4]))
        }
        context.drawLayer { layer in
            layer.clip(to: Self.outline)
            drawField(in: layer)
        }
        context.stroke(Self.outline, with: metal, lineWidth: 4)
        drawStars(in: context)
        if level >= 3, !bare {
            for x in [-3.0, 103] {
                context.fill(Path(CGRect(x: x - 1, y: 14, width: 2, height: 12)), with: metal)
                context.fill(Path(ellipseIn: CGRect(x: x - 3.6, y: 24.4, width: 7.2, height: 7.2)), with: metal)
                context.fill(Path { $0.addLines([CGPoint(x: x - 3.5, y: 31), CGPoint(x: x + 3.5, y: 31), CGPoint(x: x + 5, y: 48), CGPoint(x: x - 5, y: 48)]) }, with: metal)
            }
        }
    }

    private func drawField(in context: GraphicsContext) {
        let whole = Path(CGRect(x: 0, y: 0, width: 100, height: 150))
        switch field {
        case .club(let shirt):
            context.paint(shirt, in: Self.cloth)
            guard let number else { return }
            drawOutlined(Text("\(number)").font(.system(size: 38, weight: .black)), at: 73, by: 2.4, in: context)
        case .result(let shirt, let total):
            context.paint(shirt, in: Self.cloth)
            guard let number else { return }
            let digits = Text("\(number)").font(.system(size: bare ? 54 : 50, weight: .black)).tracking(-2)
            if bare { return drawOutlined(digits, at: 61, by: 3, in: context) }
            drawOutlined(digits, at: 56, by: 3, copies: 40, in: context)
            drawOutlined(Text("su \(total)").font(.system(size: 17, weight: .heavy)), at: 90, by: 2.2, copies: 40, in: context)
        case .plain(let colour):
            context.fill(whole, with: .color(Color(hex: colour)))
            guard let number else { return }
            for x in [0.0, 80] { context.fill(Path(CGRect(x: x, y: 14, width: 20, height: 125)), with: .color(.white.opacity(0.12))) }
            draw(mark, size: 26, at: 53, .white, in: context)
            draw("\(number)", size: number > 999 ? 25 : 28, weight: .black, at: 83, .white, in: context)
        case .feat:
            context.fill(whole, with: .color(Color(hex: "#f4f6f8")))
            context.fill(Path(CGRect(x: 30, y: 14, width: 40, height: 125)), with: .color(Color(hex: "#8fb7ff")))
            context.fill(Path(ellipseIn: CGRect(x: 23, y: 37, width: 54, height: 54)), with: .color(.navy))
            draw(mark, size: 34, at: 64, .white, in: context)
        }
    }

    /// The level without colours: one star each, on a dark plate under the rod.
    private func drawStars(in context: GraphicsContext) {
        guard stars > 0 else { return }
        let left = 50 - Double(stars) * 7.5
        context.fill(Path(roundedRect: CGRect(x: left - 3, y: 18, width: Double(stars) * 15 + 6, height: 17), cornerRadius: 3), with: .color(Color(hex: "#0d1a28")))
        for index in 0..<stars {
            let star = Path { path in
                path.addLines(Self.star.map { CGPoint(x: left + Double(index) * 15 + 1 + $0.0 * 0.54, y: 20 + $0.1 * 0.54) })
                path.closeSubpath()
            }
            context.fill(star, with: .color(Color(hex: index < level ? "#ffd75e" : "#4b607b")))
        }
    }

    private func draw(_ mark: Mark?, size: Double, at y: Double, _ colour: Color, in context: GraphicsContext) {
        switch mark {
        case .symbol(let name): context.draw(Text(Image(systemName: name)).font(.system(size: size * 0.8, weight: .semibold)).foregroundStyle(colour), at: CGPoint(x: 50, y: y))
        case .text(let text): draw(text, size: size * 0.8, weight: .black, at: y, colour, in: context)
        case nil: break
        }
    }

    /// White over dark copies of itself all around, which keep it readable on any pattern. A large text needs more of them for a round outline.
    private func drawOutlined(_ text: Text, at y: Double, by outline: Double, copies: Int = 12, in context: GraphicsContext) {
        let ink = context.resolve(text.foregroundStyle(Color(hex: "#0d1a28")))
        for copy in 0..<copies {
            let angle = 2 * .pi * Double(copy) / Double(copies)
            context.draw(ink, at: CGPoint(x: 50 + outline * cos(angle), y: y + outline * sin(angle)))
        }
        context.draw(text.foregroundStyle(.white), at: CGPoint(x: 50, y: y))
    }

    private func draw(_ text: String, size: Double, weight: Font.Weight, at y: Double, _ colour: Color, in context: GraphicsContext) {
        context.draw(Text(text).font(.system(size: size, weight: weight)).foregroundStyle(colour), at: CGPoint(x: 50, y: y))
    }

    /// Light, body, light, dark: the shine of bronze, silver and gold. The tricolour runs from left to right.
    private var metal: GraphicsContext.Shading {
        func shine(_ stops: [(String, Double)], _ from: CGPoint = CGPoint(x: 0, y: 10), _ to: CGPoint = CGPoint(x: 100, y: 134)) -> GraphicsContext.Shading {
            .linearGradient(Gradient(stops: stops.map { .init(color: Color(hex: $0.0), location: $0.1) }), startPoint: from, endPoint: to)
        }
        if isFeat { return shine([("#cfe0ff", 0), ("#5b8fe8", 1)]) }
        switch level {
        case 0: return .color(Color(hex: "#a9c4bf"))
        case 1: return shine([("#e3ab7d", 0), ("#b87340", 0.45), ("#e3ab7d", 0.7), ("#8a4f26", 1)])
        case 2: return shine([("#f2f5f8", 0), ("#b4bfcb", 0.45), ("#f2f5f8", 0.7), ("#75818f", 1)])
        case 3: return shine([("#ffe59a", 0), ("#e0ae35", 0.45), ("#ffe59a", 0.7), ("#a5740f", 1)])
        default:
            return shine([("#1c9a58", 0), ("#1c9a58", 0.35), ("#ffffff", 0.35), ("#ffffff", 0.65), ("#d92f3b", 0.65), ("#d92f3b", 1)], CGPoint(x: -6, y: 0), CGPoint(x: 106, y: 0))
        }
    }
}

extension PennantView {
    private static let goalLooks: [String: (mark: Mark, colour: String)] = [
        "starters": (.symbol("tshirt.fill"), "#8c1d2c"), "first": (.symbol("smallcircle.filled.circle"), "#1b3f8f"),
        "perfect": (.text("XI"), "#1d6b46"), "streak": (.symbol("flame.fill"), "#a34a12"),
        "goalkeepers": (.symbol("rectangle.split.3x3"), "#5a2a7a"), "defenders": (.symbol("shield.fill"), "#1b3f8f"),
        "midfielders": (.symbol("circle.and.line.horizontal"), "#1d6b46"), "forwards": (.symbol("soccerball"), "#8c1d2c"),
    ]
    private static let featMarks: [String: Mark] = [
        "giramondo": .symbol("globe"), "saracinesca": .symbol("door.garage.closed"), "cesarini": .symbol("stopwatch"),
        "manita": .text("5"), "fedelissimo": .symbol("heart.fill"), "falco": .symbol("eye"),
    ]

    init(_ trophy: Trophies.Levelled) {
        let look = Self.goalLooks[trophy.id]
        self.init(field: look.map { .plain($0.colour) } ?? .club(trophy.shirt), level: trophy.level, stars: trophy.thresholds.count, mark: look?.mark, number: trophy.count)
    }

    /// How a challenge went; nil when it was not concluded.
    init(_ game: GameState?, bare: Bool = false) {
        self.init(field: .result(game?.challenge.shirt, of: game?.players.count ?? 0), level: game?.recap.level ?? 0, number: game?.guessedCount, bare: bare)
    }

    init(_ feat: Trophies.Feat) { self.init(field: .feat, level: feat.won ? 1 : 0, mark: Self.featMarks[feat.id]) }

    init(_ won: Trophies.Won) {
        switch won {
        case .level(let trophy): self.init(trophy)
        case .feat(let feat): self.init(feat)
        }
    }
}
