import SwiftUI

struct ChallengeView: View {
    let challenge: Challenge
    /// The calendar's days, today first.
    let days: [String]
    let howToPlay: () -> Void
    @State private var state: GameState
    @State private var confirming = false
    @State private var concluding = false
    @State private var offering = false
    @State private var editing: Challenge.Player?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let reminder = Reminder()

    init(challenge: Challenge, days: [String], howToPlay: @escaping () -> Void) {
        self.challenge = challenge
        self.days = days
        self.howToPlay = howToPlay
        _state = State(initialValue: GameState(challenge: challenge))
    }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(spacing: 24) {
                if challenge.date == days.first, let notice = Streak.shared.jokerNotice {
                    Text(notice)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(.white, in: .rect(cornerRadius: 8))
                }
                VStack(spacing: 8) {
                    Text("SERIE A")
                        .font(.caption.bold())
                        .tracking(1.2)
                        .foregroundStyle(Color.muted)
                    HStack(spacing: 10) {
                        Text(challenge.home.name)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .multilineTextAlignment(.trailing)
                        Text("\(challenge.home.score)-\(challenge.away.score)")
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
                    PitchView(state: state) { editing = $0 }
                    if state.finished {
                        RecapView(state: state, days: days, arriving: state.justWon && !reduceMotion).id("recap")
                    } else {
                        // The site's red for «Termina»: it ends the challenge.
                        Button { confirming = true } label: {
                            Text("Concludi")
                                .fontWeight(.semibold)
                                .foregroundStyle(Color(hex: "#991b1b"))
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(.white, in: .rect(cornerRadius: 8))
                                .overlay { RoundedRectangle(cornerRadius: 8).stroke(Color(hex: "#b91c1c")) }
                        }
                    }
                }
                // In a column when large text leaves no room for the row.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 20) { links }
                    VStack(spacing: 12) { links }
                }
                .font(.footnote)
                .tint(Color.muted)
            }
            .padding()
        }
        // Reveal once the panel is down, so the shirts turn in view and the reminder's alert is not dropped.
        .sheet(isPresented: $confirming, onDismiss: {
            guard concluding else { return }
            concluding = false
            // The day counts, so the streak's record can grow.
            let before = Trophies.current
            state.concludeEarly()
            TrophyPopup.shared.show(Trophies.current.new(since: before))
        }) {
            ConcludeSheet(remaining: state.remaining) { concluding = true }
        }
        .sheet(item: $editing) { GuessSheet(state: state, player: $0) }
        // Once the last shirt's panel is down: an alert over the panel would be dropped.
        .onChange(of: state.finished && editing == nil) { _, concluded in
            guard concluded else { return }
            // From its top: with very large text the recap is taller than the screen.
            withAnimation { proxy.scrollTo("recap", anchor: .top) }
            if reminder.shouldAsk() { offering = true }
        }
        .alert("Vuoi un promemoria per la sfida di domani?", isPresented: $offering) {
            Button("No", role: .cancel) {}
            Button("Sì") { Task { await reminder.accept() } }
        }
        }
    }

    // App Review wants the privacy policy reachable from inside the app.
    @ViewBuilder private var links: some View {
        Button("Come si gioca", action: howToPlay)
        Link("Supporto", destination: ChallengeFiles.baseURL.appending(path: "supporto.html"))
        Link("Privacy", destination: ChallengeFiles.baseURL.appending(path: "privacy.html"))
    }
}

/// The site's «Termina» dialog as a panel the height of its content.
private struct ConcludeSheet: View {
    let remaining: Int
    let conclude: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var height: CGFloat = 220

    var body: some View {
        VStack(spacing: 20) {
            Text(remaining == 1 ? "Vuoi rivelare 1 titolare rimasto?" : "Vuoi rivelare i \(remaining) titolari rimasti?")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 8) {
                // The red of «Concludi», filled: this is the step that ends the challenge.
                Button { conclude(); dismiss() } label: {
                    Text("Rivela e concludi")
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Color(hex: "#b91c1c"), in: .rect(cornerRadius: 4))
                }
                // Like the site's `.secondary`.
                Button { dismiss() } label: {
                    Text("Continua a giocare")
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(.white, in: .rect(cornerRadius: 4))
                        .overlay { RoundedRectangle(cornerRadius: 4).stroke(Color(hex: "#8898ac")) }
                }
            }
        }
        .padding(24)
        .foregroundStyle(Color.ink)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.page)
    }
}
