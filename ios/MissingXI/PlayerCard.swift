import SwiftUI

/// A footballer's season in numbers, drawn like the site's `.player-card`.
struct PlayerCard: View {
    let challenge: PlayerChallenge
    let revealed: Bool
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(spacing: 0) {
            // Beside the shirt, or under it when a very large text would not fit.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { identity }
                VStack(alignment: .leading, spacing: 8) { identity }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding([.top, .horizontal], 20)
            LazyVGrid(columns: Array(repeating: GridItem(spacing: 8, alignment: .top), count: textSize.isAccessibilitySize ? 1 : 3), spacing: 20) {
                number(challenge.appearances, "presenze")
                number(challenge.goals, "gol", challenge.penaltiesLabel)
                number(challenge.assists, "assist")
                number(challenge.yellowCards, "gialli")
                number(challenge.redCards, "rossi")
                number(challenge.penaltiesMissed, "rigori sbagliati")
            }
            .padding(.vertical, 24)
            .padding(.horizontal, 20)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) {
                    Text("Bonus e malus")
                    Spacer(minLength: 8)
                    bonus
                }
                VStack(alignment: .leading) {
                    Text("Bonus e malus")
                    bonus
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .foregroundStyle(.white)
            .background(Color.navy)
        }
        .foregroundStyle(Color.muted)
        .background(.white)
        .clipShape(.rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).stroke(Color(hex: "#dce2e9")) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(challenge.spokenCard(revealed: revealed))
    }

    @ViewBuilder private var identity: some View {
        ShirtView(jersey: revealed ? challenge.jersey : "?", shirt: revealed ? challenge.shirt : nil, goalkeeper: false)
            // The site's outline, for a white shirt on the white card.
            .shadow(color: .muted, radius: 1)
        VStack(alignment: .leading, spacing: 0) {
            Text(challenge.title(revealed: revealed)).font(.title3.bold()).foregroundStyle(Color.ink)
            Text("Stagione \(challenge.season)")
        }
    }

    private var bonus: some View {
        Text("\(Text(challenge.bonusLabel).bold().foregroundStyle(Color(hex: "#8fb7ff"))) · \(challenge.bonusPerGameLabel)")
    }

    private func number(_ value: Int, _ label: String, _ detail: String? = nil) -> some View {
        VStack(spacing: 0) {
            Text("\(value)").font(.largeTitle.weight(.heavy)).tracking(-1).foregroundStyle(Color.ink)
            Text(label)
            if let detail { Text(detail) }
        }
        .font(.footnote)
        .multilineTextAlignment(.center)
    }
}
