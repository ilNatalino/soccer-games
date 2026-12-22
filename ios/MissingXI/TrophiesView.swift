import SwiftUI

/// The trophy wall (see .scratch/trofei/spec.md): every trophy is a pennant, and its fringe tells the level.
struct TrophiesView: View {
    /// Counted when the wall opens: the links that lead here build it long before.
    @State private var trophies: Trophies?
    @Environment(\.dynamicTypeSize) private var textSize
    // Four and three pennants a row, fewer as the text grows.
    @ScaledMetric(relativeTo: .footnote) private var narrow = 80.0
    @ScaledMetric(relativeTo: .footnote) private var wide = 110.0

    private static let muted = Color(hex: "#bfe0da")
    private static let nextFringe = ["e arriva la frangia di bronzo", "e la frangia diventa d’argento", "e la frangia diventa d’oro", "e la frangia diventa tricolore"]

    var body: some View {
        ScrollView {
            if let trophies {
                VStack(alignment: .leading, spacing: 32) {
                    if let nearest = trophies.nearest { almost(nearest) }
                    section("Livelli") {
                        grid(narrow) {
                            ForEach(1..<5) { level in
                                VStack(spacing: 4) {
                                    PennantView(field: .plain("#234e9d"), level: level).frame(width: 52)
                                    Text(Trophies.levels[level].capitalized).font(.footnote.weight(.semibold))
                                }
                            }
                        }
                        // The pictures explain nothing to VoiceOver: the names in order do.
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Dal primo all’ultimo: bronzo, argento, oro, tricolore")
                    }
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
        .navigationTitle("Trofei")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if #available(iOS 26, *) {
                ToolbarItem(placement: .topBarTrailing) { StreakBadge() }.sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .topBarTrailing) { StreakBadge() }
            }
        }
        .toolbarBackground(Color.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    /// «Ci sei quasi».
    private func almost(_ trophy: Trophies.Levelled) -> some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout(spacing: 14))
        return layout {
            PennantView(trophy).frame(width: 96)
            VStack(alignment: .leading, spacing: 5) {
                Text("\(trophy.name): \(trophy.missing ?? "")").font(.title3.weight(.heavy))
                Text(Self.nextFringe[trophy.level]).font(.callout).foregroundStyle(Color(hex: "#ffe08a"))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Ci sei quasi. \(trophy.name): \(trophy.missing ?? "") \(Self.nextFringe[trophy.level])")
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

/// A pennant drawn on the 124 × 156 grid of the chosen mockup (variant 8A).
struct PennantView: View {
    enum Field { case club(Challenge.Shirt?), plain(String), feat }
    enum Mark { case symbol(String), text(String) }

    let field: Field
    /// Zero is locked: a dashed outline with no fringe. A feat is either locked or won.
    let level: Int
    var stars = 0
    var mark: Mark?
    var number: Int?

    private static let outline = Path { path in
        path.addLines([CGPoint(x: 6, y: 14), CGPoint(x: 94, y: 14), CGPoint(x: 94, y: 94), CGPoint(x: 50, y: 134), CGPoint(x: 6, y: 94)])
        path.closeSubpath()
    }
    private static let star: [(Double, Double)] = [
        (12, 1.5), (15.2, 8.5), (22.8, 9.3), (17.1, 14.4), (18.7, 21.9), (12, 18.1), (5.3, 21.9), (6.9, 14.4), (1.2, 9.3), (8.8, 8.5),
    ]
    private var isFeat: Bool { if case .feat = field { true } else { false } }

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 124, y: size.width / 124)
            context.translateBy(x: 12, y: 2)
            if level == 0 { drawLocked(in: context) } else { drawWon(in: context) }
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
        context.stroke(Self.outline, with: .color(line), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
        if let number { draw("\(number)", size: 34, weight: .heavy, at: 66, ink, in: context) } else { draw(mark, size: 36, at: 64, ink, in: context) }
    }

    private func drawWon(in context: GraphicsContext) {
        let fringe: Double = isFeat ? 7 : [5, 8, 12, 12][level - 1]
        let tip = Path { $0.addLines([CGPoint(x: 6, y: 94), CGPoint(x: 50, y: 134), CGPoint(x: 94, y: 94)]) }
        context.stroke(tip, with: metal, style: StrokeStyle(lineWidth: 2 * fringe + 3, dash: [2.6, 1.4]))
        context.drawLayer { layer in
            layer.clip(to: Self.outline)
            drawField(in: layer)
        }
        context.stroke(Self.outline, with: metal, lineWidth: 4)
        drawStars(in: context)
        if level >= 3 {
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
            context.paint(shirt, in: CGRect(x: 6, y: 14, width: 88, height: 122))
            // The outline keeps the number readable on any pattern.
            guard let number else { return }
            for angle in stride(from: 0.0, to: 2 * .pi, by: .pi / 6) {
                var context = context
                context.translateBy(x: 2.4 * cos(angle), y: 2.4 * sin(angle))
                draw("\(number)", size: 38, weight: .black, at: 73, Color(hex: "#0d1a28"), in: context)
            }
            draw("\(number)", size: 38, weight: .black, at: 73, .white, in: context)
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

    init(_ feat: Trophies.Feat) { self.init(field: .feat, level: feat.won ? 1 : 0, mark: Self.featMarks[feat.id]) }

    init(_ won: Trophies.Won) {
        switch won {
        case .level(let trophy): self.init(trophy)
        case .feat(let feat): self.init(feat)
        }
    }
}
