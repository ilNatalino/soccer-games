import SwiftUI

/// The footballer of the day: the card and the clues, still covered.
struct PlayerChallengeView: View {
    let challenge: PlayerChallenge

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                PlayerCard(challenge: challenge)
                VStack(spacing: 0) {
                    ForEach(Array(challenge.clues.enumerated()), id: \.offset) { index, clue in
                        if index > 0 { Color(hex: "#dce2e9").frame(height: 1) }
                        HStack {
                            Text(clue.label)
                            Spacer()
                            Text("?")
                                .fontWeight(.bold)
                                .foregroundStyle(.white)
                                .frame(minWidth: 44, minHeight: 36)
                                .background(Feedback.absent.color, in: .rect(cornerRadius: 4))
                        }
                        .padding(.vertical, 8)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(clue.label): da scoprire")
                    }
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 20)
                .background(.white, in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).stroke(Color(hex: "#dce2e9")) }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Indizi")
                GameLinks()
            }
            .padding()
        }
    }
}
