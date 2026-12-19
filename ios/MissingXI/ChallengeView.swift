import SwiftUI

struct ChallengeView: View {
    let challenge: Challenge

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("SERIE A")
                        .font(.caption.bold())
                        .tracking(1.2)
                        .foregroundStyle(Color.muted)
                    HStack(spacing: 10) {
                        Text(challenge.home.name)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .multilineTextAlignment(.trailing)
                        Text("\(challenge.home.score)–\(challenge.away.score)")
                            .monospacedDigit()
                            .padding(.horizontal, 6)
                            .foregroundStyle(.white)
                            .background(Color.navy, in: .rect(cornerRadius: 4))
                        Text(challenge.away.name)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(.title2.bold())
                    .tracking(-0.8)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                    Text(challenge.matchDateLabel)
                        .font(.headline)
                        .foregroundStyle(Color.muted)
                }

                VStack(spacing: 12) {
                    HStack {
                        Text(challenge.quizTeam.name)
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Text(challenge.formation)
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(Color.muted)
                    }
                    PitchView(challenge: challenge)
                }
            }
            .padding()
        }
    }
}
