import SwiftUI

/// The icon's tile seen up close, like the site's `.player-ball`: the five panels of its ball are the clues.
/// Lengths are in radii of the ball (see .scratch/identikit-grafica/spec.md, «Le forme»).
struct PlayerBall: View {
    let game: PlayerGame
    let radius: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The largest that leaves a row of tried names in view, but never so small that its texts cannot be read.
    static func radius(in room: CGSize) -> Double { max(114, min((room.height - 34) / 2.52, 145, room.width * 0.372)) }

    var body: some View {
        ZStack {
            tile("#009246", edge: "#006b33").rotationEffect(.degrees(-6)).offset(x: -2.4 * radius)
            tile("#ce2b37", edge: "#9e1f29").rotationEffect(.degrees(-4)).offset(x: 2.4 * radius)
            tile("#ffffff", edge: "#c9d2de").overlay { ball }.rotationEffect(.degrees(3))
        }
        .padding(.top, 0.06 * radius)
        .padding(.bottom, 0.26 * radius)
        // The screen cuts the tiles at the sides.
        .frame(maxWidth: .infinity)
    }

    private func tile(_ face: String, edge: String) -> some View {
        RoundedRectangle(cornerRadius: 0.36 * radius)
            .fill(Color(hex: face).shadow(.drop(color: Color(hex: edge), radius: 0, y: 0.19 * radius)))
            .frame(width: 2.2 * radius, height: 2.2 * radius)
    }

    private var ball: some View {
        let clues = game.challenge.clues, discovered = game.discovered
        return ZStack {
            Circle().fill(Color.navy)
            if game.finished {
                ShirtView(jersey: game.challenge.jersey, shirt: game.challenge.shirt, goalkeeper: false)
                    .scaleEffect(0.4 * radius / 52)
                    .shadow(color: .white, radius: 1)
                    // The clues have said club and number already.
                    .accessibilityHidden(true)
            }
            ForEach(Array(clues.enumerated()), id: \.offset) { index, clue in
                let place = BallPanel.places[index], panel = BallPanel(place: place, clue: clue, discovered: index < discovered, radius: radius)
                // Not a Group: the panel would turn on the axis of the whole ball.
                ZStack {
                    if index < discovered {
                        panel.transition(TurningClue(tile: place.outline, color: .sky).animation(reduceMotion ? nil : .easeOut(duration: 0.25)))
                    } else {
                        panel.background(.white, in: place.outline).transition(.identity)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(clue.heard(discovered: index < discovered))
                // Clockwise, not from left to right.
                .accessibilitySortPriority(Double(clues.count - index))
                // Scrolled into view with a new clue. An id on the panel itself, which has a position, would stand for the whole ball.
                .background { Color.clear.padding(-8).id(clue.label) }
                .position(x: (1 + place.box.midX) * radius, y: (1 + place.box.midY) * radius)
            }
        }
        .frame(width: 2 * radius, height: 2 * radius)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Indizi")
    }
}

/// A clue as large as its panel allows, or a «?» until it is discovered.
struct BallPanel: View {
    let place: Place
    let clue: PlayerChallenge.Clue
    let discovered: Bool
    let radius: Double

    var body: some View {
        let small = max(11, 0.093 * radius), values = Self.inLines(clue.value), halved = values.count > 1
        let size = radius * min(halved ? 0.11 : place.tallest, (halved ? 0.51 : place.widest) / Self.width(values))
        VStack(spacing: 0.04 * radius) {
            lines(Self.inLines(clue.label), small, .medium).offset(x: place.shift * radius)
            if discovered {
                lines(values, size, .heavy).tracking(-0.03 * size)
                if let note = clue.note { lines([note], small, .medium) }
            } else {
                lines(["?"], 0.25 * radius, .heavy)
            }
        }
        .foregroundStyle(Color.navy)
        .position(x: (place.middle.x - place.box.minX) * radius, y: (place.middle.y - place.box.minY) * radius)
        .frame(width: place.box.width * radius, height: place.box.height * radius)
    }

    /// Each as high as its capitals: the distances are between the letters.
    private func lines(_ texts: [String], _ size: Double, _ weight: Font.Weight) -> some View {
        VStack(spacing: 0.37 * size) {
            ForEach(texts.indices, id: \.self) { Text(texts[$0]).fixedSize().frame(height: 0.705 * size) }
        }
        .font(.system(size: size, weight: weight))
    }

    /// More than one word, or a hyphen, make two lines, broken where they come out most even.
    private static func inLines(_ text: String) -> [String] {
        let breaks = text.indices.filter { " -".contains(text[$0]) }.map { index in
            [text[...index], text[text.index(after: index)...]].map { $0.trimmingCharacters(in: .whitespaces) }
        }
        return breaks.min { width($0) < width($1) } ?? [text]
    }

    /// Of the longest line, in times the size of the text. Apple's letters are wider when small: measured at 14 points, a larger text never comes out wider.
    private static func width(_ lines: [String]) -> Double {
        let font = UIFont.systemFont(ofSize: 14, weight: .heavy)
        return lines.map { ($0 as NSString).size(withAttributes: [.font: font]).width / 14 - 0.03 * Double($0.count) }.max() ?? 0
    }

    /// Where a panel is, from the centre of the ball, and what its texts may take.
    struct Place {
        let outline: Outline
        let box: CGRect
        /// Of the texts.
        let middle: CGPoint
        /// Of the value, when it is on one line.
        let widest: Double, tallest: Double
        /// Of the label, towards the edge of the ball.
        var shift = 0.0
    }

    /// Clockwise from the top left, in the order of the clues.
    static let places = [
        Place(outline: Outline(points: top), box: CGRect(x: -0.757, y: -0.880, width: 0.729, height: 0.734), middle: CGPoint(x: -0.385, y: -0.54), widest: 0.62, tallest: 0.165),
        Place(outline: Outline(points: top, mirrored: true), box: CGRect(x: 0.028, y: -0.880, width: 0.729, height: 0.734), middle: CGPoint(x: 0.37, y: -0.5), widest: 0.62, tallest: 0.155),
        Place(outline: Outline(points: side), box: CGRect(x: 0.248, y: -0.202, width: 0.668, height: 0.786), middle: CGPoint(x: 0.58, y: 0.18), widest: 0.56, tallest: 0.15, shift: 0.025),
        Place(outline: Outline(points: bottom), box: CGRect(x: -0.413, y: 0.327, width: 0.826, height: 0.590), middle: CGPoint(x: 0, y: 0.64), widest: 0.5, tallest: 0.21),
        Place(outline: Outline(points: side, mirrored: true), box: CGRect(x: -0.916, y: -0.202, width: 0.668, height: 0.786), middle: CGPoint(x: -0.58, y: 0.18), widest: 0.56, tallest: 0.15, shift: -0.025),
    ]

    private static let top = [
        (54.9, 100), (8.3, 85), (0, 49.4), (5.7, 41.7), (13, 33.4), (21.1, 25.7), (29.9, 18.8), (39.2, 12.6), (49.1, 7.4), (59.4, 3), (68.5, 0), (100, 18.9), (100, 67.5),
    ]
    private static let side = [
        (18.8, 14), (69.7, 0), (100, 22.4), (100, 31.3), (98.9, 41.6), (96.7, 51.8), (93.4, 61.8), (89.1, 71.6), (83.8, 80.9), (77.6, 89.9), (71.4, 97.1), (31.4, 100), (0, 63.2),
    ]
    private static let bottom = [
        (74.6, 0), (100, 49), (87.4, 90.8), (79.3, 94.5), (69.7, 97.5), (59.9, 99.4), (50, 100), (40.1, 99.4), (30.3, 97.5), (20.7, 94.5), (12.6, 90.8), (0, 49), (25.4, 0),
    ]
}

struct Outline: Shape {
    /// In hundredths of the box.
    let points: [(Double, Double)]
    var mirrored = false

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines(points.map { CGPoint(x: rect.minX + (mirrored ? 100 - $0.0 : $0.0) / 100 * rect.width, y: rect.minY + $0.1 / 100 * rect.height) })
        path.closeSubpath()
        return path
    }
}

/// The site's `turn-clue`: the white tile, seen edge on, turns into the clue.
struct TurningClue<Tile: Shape>: Transition {
    let tile: Tile
    /// What the tile becomes.
    var color = Color.white.opacity(0)

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .background(phase.isIdentity ? color : .white, in: tile)
            // Not 90: SwiftUI ignores a rotation that leaves nothing to see.
            .rotation3DEffect(.degrees(phase.isIdentity ? 0 : 89), axis: (x: 1, y: 0, z: 0), perspective: 0)
    }
}
