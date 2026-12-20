import SwiftUI

struct ChallengeView: View {
    let challenge: Challenge
    @State private var state: GameState
    @State private var confirming = false
    @State private var offering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let reminder = Reminder()

    init(challenge: Challenge) {
        self.challenge = challenge
        _state = State(initialValue: GameState(challenge: challenge))
    }

    var body: some View {
        ScrollViewReader { proxy in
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
                    PitchView(state: state)
                    if state.finished {
                        FrontPageView(state: state, arriving: state.justWon && !reduceMotion).id("guess")
                    } else {
                        GuessView(state: state).id("guess")
                        Button("Concludi") { confirming = true }
                            .buttonStyle(.bordered)
                            .tint(Color(hex: "#234e9d"))
                    }
                }
                // App Review wants the privacy policy reachable from inside the app.
                HStack(spacing: 20) {
                    Link("Supporto", destination: ChallengeFiles.baseURL.appending(path: "supporto.html"))
                    Link("Privacy", destination: ChallengeFiles.baseURL.appending(path: "privacy.html"))
                }
                .font(.footnote)
                .tint(Color.muted)
            }
            .padding()
        }
        .alert(state.remaining == 1 ? "Vuoi rivelare 1 titolare rimasto?" : "Vuoi rivelare i \(state.remaining) titolari rimasti?", isPresented: $confirming) {
            Button("Continua a giocare", role: .cancel) {}
            Button("Rivela e concludi") { state.concludeEarly() }
        }
        .onChange(of: state.finished) { _, finished in
            guard finished else { return }
            withAnimation { proxy.scrollTo("guess", anchor: .bottom) }
            if reminder.shouldAsk() { offering = true }
        }
        .alert("Vuoi un promemoria per la sfida di domani?", isPresented: $offering) {
            Button("No", role: .cancel) {}
            Button("Sì") { Task { await reminder.accept() } }
        }
        // Bring the rows into view above the keyboard once it is up.
        .onChange(of: state.selected) {
            Task { try? await Task.sleep(for: .milliseconds(400)); withAnimation { proxy.scrollTo("guess", anchor: .bottom) } }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
            withAnimation { proxy.scrollTo("guess", anchor: .bottom) }
        }
        }
    }
}
