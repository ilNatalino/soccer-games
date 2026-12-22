import SwiftUI

/// The site's front page of a concluded challenge: a newspaper whose headline and quote depend on the guessed starters.
struct FrontPageView: View {
    let state: GameState
    @State private var landed: Bool
    /// The trophies just won and the nearest one.
    @State private var news: [String] = []

    private static let ink = Color(hex: "#1a1a1a")
    private static let rule = Color(hex: "#e5b3c0")

    /// `arriving`: it lands like the site's `.arriving`, only at the moment of an 11/11 win.
    init(state: GameState, arriving: Bool) {
        self.state = state
        _landed = State(initialValue: !arriving)
    }

    private var editionDate: String {
        guard let date = try? Date(state.challenge.matchDate, strategy: .iso8601.year().month().day()) else { return state.challenge.matchDate }
        return date.formatted(Date.FormatStyle(locale: Locale(identifier: "it_IT"), timeZone: .gmt).weekday(.wide).day().month(.wide).year())
    }

    var body: some View {
        let page = state.frontPage
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 6) {
                Text("Il Corriere dell’XI")
                    .font(.custom("Didot", size: 24, relativeTo: .title2).bold())
                    .frame(maxWidth: .infinity)
                // Like the site on phones, the dateline keeps only the date.
                Text(editionDate)
                    .font(.system(size: 10))
                    .tracking(1)
                    .textCase(.uppercase)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 3)
                    .overlay(alignment: .top) { Self.ink.frame(height: 1) }
                    .overlay(alignment: .bottom) { Self.ink.frame(height: 1) }
            }
            .padding(.top, 14)
            .accessibilityHidden(true)

            Text(page.headline)
                .font(.system(size: 30, weight: .black))
                .tracking(-0.6)
                .textCase(.uppercase)
                .padding(.top, 12)
                .accessibilityLabel("Sfida conclusa: \(page.headline)")
                .accessibilityAddTraits(.isHeader)
            Text("di Missing XI · \(state.guessedCount) su \(state.players.count) indovinati · \(GameState.attemptsLabel(state.totalAttempts))")
                .font(.system(size: 11))
                .tracking(1.3)
                .textCase(.uppercase)
                .foregroundStyle(Color(hex: "#5a4045"))
                .padding(.top, 8)
            // A past challenge neither adds to the streak nor breaks it.
            if state.challenge.date == ChallengeFiles.today() {
                Text("Streak \(Streak.daysLabel(Streak.shared.current)) · Record \(Streak.shared.record)")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.3)
                    .textCase(.uppercase)
                    .padding(.top, 4)
            }
            if !news.isEmpty {
                NavigationLink { TrophiesView() } label: {
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(news, id: \.self) { Text($0) }
                        }
                        .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.caption.bold()).accessibilityHidden(true)
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.vertical, 8)
                    .frame(minHeight: 44)
                    .overlay(alignment: .top) { Self.ink.opacity(0.27).frame(height: 1) }
                    .overlay(alignment: .bottom) { Self.ink.opacity(0.27).frame(height: 1) }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Apre i trofei")
                .padding(.top, 12)
            }
            Text("«\(page.quote)»")
                .font(.custom("Bodoni 72", size: 22, relativeTo: .title3).italic())
                .padding(.top, 10)

            // Goalkeeper first, six rows down the left column and the rest on the right, like the site.
            HStack(alignment: .top, spacing: 18) {
                report(state.players.prefix(6))
                report(state.players.dropFirst(6))
            }
            .background { Self.ink.opacity(0.27).frame(width: 1) }
            .padding(.vertical, 14)
        }
        .padding(.horizontal, 20)
        .foregroundStyle(Self.ink)
        .fontDesign(.serif)
        .background {
            // The horizontal crease of a folded newspaper.
            LinearGradient(stops: [
                .init(color: Color(hex: "#f7d7df"), location: 0.48), .init(color: Color(hex: "#e9bfcb"), location: 0.5),
                .init(color: Color(hex: "#fbe3e9"), location: 0.515), .init(color: Color(hex: "#f7d7df"), location: 0.56),
            ], startPoint: .top, endPoint: .bottom)
        }
        .overlay(alignment: .topTrailing) {
            Text("€ 1,50")
                .font(.system(size: 10, weight: .heavy))
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .overlay { Rectangle().stroke(Self.ink) }
                .padding(12)
                .accessibilityHidden(true)
        }
        .clipShape(.rect(cornerRadius: 4))
        .opacity(landed ? 1 : 0)
        .scaleEffect(landed ? 1 : 0.97)
        .rotationEffect(.degrees(landed ? 0 : -2.5))
        .offset(y: landed ? 0 : 18)
        .onAppear {
            let trophies = Trophies.concluded(state)
            news = trophies.new.map { "Nuovo gagliardetto: \($0)" }
            if let nearest = trophies.nearest, let missing = nearest.missing { news.append("Ci sei quasi: \(nearest.name), \(missing)") }
            guard !landed else { return }
            withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.65).delay(0.45)) { landed = true }
        }
    }

    private func report(_ players: ArraySlice<Challenge.Player>) -> some View {
        VStack(spacing: 0) {
            ForEach(players) { player in
                let tries = state.attempts(of: player).count
                let guessed = state.outcome(of: player) == .guessed
                HStack(spacing: 6) {
                    Text(player.name)
                        .font(.system(size: 14))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer(minLength: 0)
                    HStack(spacing: 2) {
                        ForEach(0..<tries, id: \.self) { attempt in
                            Rectangle()
                                .fill(guessed && attempt == tries - 1 ? Self.ink : Color(hex: "#e3a9b8"))
                                .frame(width: 9, height: 9)
                        }
                        if !guessed {
                            Text("×").font(.system(size: 14, design: .default)).foregroundStyle(Color(hex: "#a32d2d")).padding(.leading, 2)
                        }
                    }
                }
                .frame(minHeight: 28)
                .overlay(alignment: .bottom) { Self.rule.frame(height: 1) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(player.name), \(guessed ? "Indovinato" : "Rivelato"), \(GameState.attemptsLabel(tries))")
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }
}
