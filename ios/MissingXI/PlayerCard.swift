import SwiftUI

/// A footballer's season in numbers, on the page like the site's `.player-card`.
struct PlayerCard: View {
    let challenge: PlayerChallenge
    let revealed: Bool
    /// The season next to the title in any case: the size of the ball must not depend on the role.
    var onOneLine = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // On one line, or the season under the title when they do not fit.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    title.fixedSize()
                    Spacer(minLength: 8)
                    season.lineLimit(1)
                }
                if !onOneLine {
                    VStack(alignment: .leading, spacing: 2) {
                        title
                        season
                    }
                }
            }
            // The largest numbers that fit. With the accessibility sizes they are in two columns, or in one when the labels are too wide.
            ViewThatFits(in: .horizontal) {
                if !textSize.isAccessibilitySize {
                    ForEach([42, 39, 36, 33], id: \.self) { numbers(4, $0) }
                    numbers(4, 30, labels: .caption)
                }
                numbers(2, 58)
                numbers(1, 58)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Color.mist)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(challenge.spokenCard(revealed: revealed))
    }

    private var title: some View {
        let title = challenge.title(revealed: revealed)
        return Text(title)
            .font(.title.weight(.heavy))
            .tracking(-1)
            .foregroundStyle(.white)
            // Never a word broken in two: the largest texts get smaller instead.
            .lineLimit(title.split(separator: " ").count)
            .minimumScaleFactor(0.5)
    }

    private var season: some View { Text("Stagione \(challenge.season)").font(.callout) }

    /// In columns as wide as what they hold: four go from side to side, fewer stay near each other.
    private func numbers(_ columns: Int, _ size: CGFloat, labels: Font = .footnote) -> some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(0..<columns, id: \.self) { column in
                if column > 0 { Spacer(minLength: 8).frame(maxWidth: columns == 4 ? .infinity : 56) }
                VStack(alignment: .leading, spacing: columns == 4 ? 12 : 20) {
                    ForEach(Array(stride(from: column, to: 8, by: columns)), id: \.self) { cell($0, size) }
                }
                // Or the spaces would take their share, and «da titolare» go on two lines.
                .fixedSize()
            }
        }
        .font(labels)
    }

    @ViewBuilder private func cell(_ index: Int, _ size: CGFloat) -> some View {
        switch index {
        case 0: number("\(challenge.appearances)", "presenze", size)
        case 1: number("\(challenge.starts)", "da titolare", size)
        case 2: number("\(challenge.goals)", "gol", size)
        case 3: number("\(challenge.penaltiesScored)", "su rigore", size)
        case 4: number("\(challenge.assists)", "assist", size)
        case 5:
            HStack(spacing: size * 0.18) {
                booking(challenge.yellowCards, "gialli", .navy, Color(hex: "#ffcf33"), size)
                booking(challenge.redCards, "rossi", .white, Color(hex: "#ce2b37"), size)
            }
        case 6: number(challenge.bonusLabel, "bonus", size)
        default: number(challenge.bonusPerGameLabel, "a partita", size)
        }
    }

    private func number(_ value: String, _ label: String, _ size: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .font(.system(size: size, weight: .heavy))
                .tracking(size * -0.045)
                .foregroundStyle(.white)
                // As high as the digits need: a line of text would take a fifth more, away from the ball.
                .frame(height: size)
            Text(label)
        }
    }

    /// A yellow or red card, in the same height as a number.
    private func booking(_ count: Int, _ label: String, _ ink: Color, _ card: Color, _ size: CGFloat) -> some View {
        VStack(spacing: 0) {
            Text("\(count)")
                .font(.system(size: size * (count > 9 ? 0.46 : 0.56), weight: .heavy))
                .foregroundStyle(ink)
                .frame(width: size * 0.68, height: size * 0.86)
                .background(card, in: .rect(cornerRadius: size * 0.1))
                .padding(.top, size * 0.05)
                .padding(.bottom, size * 0.09)
            Text(label)
        }
    }
}
