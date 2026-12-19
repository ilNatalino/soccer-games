import SwiftUI

@main
struct MissingXIApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var today = ChallengeFiles.today()
    @State private var selected: String?
    @State private var challenge: Challenge?
    /// What the last download found: nil until it ends, or when there is no network.
    @State private var index: ChallengeIndex?
    @State private var synced = false

    private var date: String { selected ?? today }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                CalendarView(days: ChallengeFiles.days().reversed(), today: today, selected: date) { selected = $0 == today ? nil : $0 }
                Group {
                    if let challenge {
                        ChallengeView(challenge: challenge).id(challenge.date)
                    } else if !synced {
                        ProgressView()
                    } else {
                        VStack(spacing: 8) {
                            Text("Sfida non disponibile")
                                .font(.title2.bold())
                            if let message = unavailableReason {
                                Text(message).foregroundStyle(Color.muted)
                            }
                        }
                        .multilineTextAlignment(.center)
                        .padding()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.page)
            .foregroundStyle(Color.ink)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("MISSING \(Text("XI").foregroundStyle(Color(hex: "#8fb7ff")))")
                        .font(.title2.weight(.heavy))
                        .tracking(-1)
                        .foregroundStyle(.white)
                        .accessibilityLabel("Missing XI")
                        .accessibilityAddTraits(.isHeader)
                }
            }
            .toolbarBackground(Color.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        // On every opening and return to the foreground: a new day, then the saved file at once, then the download.
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            refreshToday()
            index = await ChallengeFiles.sync()
            synced = true
            challenge = ChallengeFiles.saved(date)
        }
        .onChange(of: selected) { challenge = ChallengeFiles.saved(date) }
        // While the app stays open, «Oggi» moves on at Rome's midnight.
        .task(id: today) {
            try? await Task.sleep(for: .seconds(ChallengeFiles.nextMidnight().timeIntervalSinceNow))
            refreshToday()
        }
    }

    private func refreshToday() {
        today = ChallengeFiles.today()
        if let selected, !ChallengeFiles.days().contains(selected) { self.selected = nil }
        challenge = ChallengeFiles.saved(date)
    }

    /// Why the chosen day has no file: a newer app is needed, or the download is still to be made.
    private var unavailableReason: String? {
        if let index, index.schemaVersion > ChallengeFiles.supportedSchema { return "Aggiorna l'app per giocare le nuove sfide" }
        if index == nil || index?.dates.contains(date) == true { return "Serve la connessione a Internet per scaricarla." }
        return nil
    }
}

/// The last eight days, oldest first, scrolled to the chosen one.
struct CalendarView: View {
    let days: [String]
    let today: String
    let selected: String
    let choose: (String) -> Void

    private func label(_ date: String) -> String {
        guard date != today, let day = try? Date(date, strategy: .iso8601.year().month().day()) else { return "Oggi" }
        return day.formatted(Date.FormatStyle(locale: Locale(identifier: "it_IT"), timeZone: .gmt).weekday(.abbreviated).day().month(.abbreviated))
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(days, id: \.self) { date in
                        Button(label(date)) { choose(date) }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .foregroundStyle(date == selected ? .white : Color.ink)
                            .background(date == selected ? Color.navy : .white, in: .rect(cornerRadius: 4))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(date == selected ? Color.navy : Color(hex: "#8898ac")))
                            .accessibilityAddTraits(date == selected ? .isSelected : [])
                            .id(date)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Calendario delle sfide")
            }
            .onAppear { proxy.scrollTo(selected, anchor: .trailing) }
            .onChange(of: today) { proxy.scrollTo(selected, anchor: .trailing) }
        }
    }
}

extension Color {
    static let navy = Color(hex: "#112238")
    static let ink = Color(hex: "#172333")
    static let muted = Color(hex: "#53647a")
    static let page = Color(hex: "#f4f6f8")

    /// A `#RRGGBB` colour from the challenge files or the site's stylesheet.
    init(hex: String) {
        let value = UInt32(hex.dropFirst(), radix: 16) ?? 0
        self.init(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }
}
