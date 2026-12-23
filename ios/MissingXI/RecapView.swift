import SwiftUI

/// The recap of a concluded challenge (see .scratch/riepilogo/spec.md): its pennant among the numbers, how it went and the last seven challenges.
struct RecapView: View {
    let state: GameState
    /// The calendar's days, today first.
    let days: [String]
    @State private var landed: Bool
    /// The results in the row, by date.
    @State private var games: [String: GameState] = [:]
    // The size of the chosen mockup (variant 6D), growing with the text.
    @ScaledMetric(relativeTo: .title) private var headlineSize = 26.0
    /// Holds «primo colpo» on either side, so the pennant stays in the middle and narrows as the text grows.
    @ScaledMetric(relativeTo: .footnote) private var side = 72.0

    private static let muted = Color(hex: "#bfe0da")

    /// `arriving`: it lands like the site's `.arriving`, only at the moment of an 11/11 win.
    init(state: GameState, days: [String], arriving: Bool) {
        self.state = state
        self.days = days
        _landed = State(initialValue: !arriving)
    }

    /// The last seven days, today at the end.
    var week: [String] { days.prefix(7).reversed() }

    /// «oggi», or the day of the week.
    func name(_ date: String, _ width: Date.FormatStyle.Symbol.Weekday) -> String {
        guard date != days.first, let day = try? Date(date, strategy: .iso8601.year().month().day()) else { return "oggi" }
        return day.formatted(Date.FormatStyle(locale: Locale(identifier: "it_IT"), timeZone: .gmt).weekday(width))
    }

    var body: some View {
        let recap = state.recap
        VStack(spacing: 0) {
            result
            if state.challenge.date == days.first, Streak.shared.earnedJoker {
                Text("Hai un jolly in più: salva la streak se salti un giorno.")
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 8)
            }
            Group {
                Text(recap.headline)
                    .font(.system(size: headlineSize, weight: .heavy))
                    .tracking(-0.8)
                    .padding(.top, 8)
                    .accessibilityLabel("Sfida conclusa: \(recap.headline)")
                    .accessibilityAddTraits(.isHeader)
                Text(recap.quote)
                    .font(.callout)
                    .foregroundStyle(Color(hex: "#ffe08a"))
            }
            .multilineTextAlignment(.center)
            // VoiceOver says how it went before the numbers.
            .accessibilitySortPriority(1)
            VStack(alignment: .leading, spacing: 4) {
                Text("Ultime sette sfide")
                    .font(.subheadline.bold())
                    .accessibilityAddTraits(.isHeader)
                HStack(spacing: 0) { ForEach(week, id: \.self) { day($0) } }
                    // Seven days in a row have no room for larger names.
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
            .padding(.top, 14)
            .overlay(alignment: .top) { Color.white.opacity(0.18).frame(height: 1) }
            .padding(.top, 18)
        }
        .padding(.top, 18)
        .padding([.horizontal, .bottom], 16)
        .foregroundStyle(.white)
        .background(Color(hex: "#10403d"), in: .rect(cornerRadius: 8))
        .accessibilityElement(children: .contain)
        .opacity(landed ? 1 : 0)
        .scaleEffect(landed ? 1 : 0.97)
        .rotationEffect(.degrees(landed ? 0 : -2.5))
        .offset(y: landed ? 0 : 18)
        .onAppear {
            guard !landed else { return }
            // The site's 0.45 s, after the 0.6 s that the guess panel waits before going down.
            withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.65).delay(1.05)) { landed = true }
        }
        // Also when a new day comes with the recap on screen.
        .onChange(of: days, initial: true) { games = GameState.concluded(on: week) }
    }

    /// The pennant between the numbers, or above them when large text leaves it too little room.
    private var result: some View {
        let streak = Streak.shared
        let pennant = PennantView(state).frame(minWidth: 88, idealWidth: 88, maxWidth: 164)
        let tries = BigNumber("\(state.totalAttempts)", state.totalAttempts == 1 ? "tentativo" : "tentativi")
        let first = BigNumber("\(state.firstTries)", "primo colpo")
        let current = BigNumber("\(streak.current)", "streak")
        let record = BigNumber("\(streak.record)", "record")
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                VStack(spacing: 24) { tries; first }.padding(.top, 6).frame(minWidth: side)
                pennant.layoutPriority(1)
                VStack(spacing: 24) { current; record }.padding(.top, 6).frame(minWidth: side)
            }
            VStack(spacing: 0) {
                pennant
                Grid(horizontalSpacing: 8, verticalSpacing: 24) {
                    GridRow(alignment: .firstTextBaseline) { tries; current }
                    GridRow(alignment: .firstTextBaseline) { first; record }
                }
                .padding(.vertical, 8)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(state.guessedCount) su \(state.players.count) indovinati, \(GameState.attemptsLabel(state.totalAttempts)), \(state.firstTries) al primo colpo. Streak: \(Streak.daysLabel(streak.current)). Record: \(Streak.daysLabel(streak.record)).")
    }

    private func day(_ date: String) -> some View {
        let game = games[date], shown = date == state.challenge.date
        return VStack(spacing: 0) {
            PennantView(game, bare: true)
            Text(name(date, .abbreviated))
                .font(.footnote.weight(shown ? .heavy : .regular))
                .foregroundStyle(shown ? .white : Self.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name(date, .wide)): \(game.map { "\($0.guessedCount) su \($0.players.count)" } ?? "non conclusa")")
    }
}

/// A large number over its name, in the recap and on the trophy wall.
struct BigNumber: View {
    let value: String
    let label: String
    // The size of the recap's mockup, growing with the text.
    @ScaledMetric(relativeTo: .title) private var size = 30.0

    init(_ value: String, _ label: String) {
        self.value = value
        self.label = label
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(value).font(.system(size: size, weight: .heavy)).tracking(-0.8)
            Text(label).font(.footnote).foregroundStyle(Color(hex: "#bfe0da"))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity)
    }
}
