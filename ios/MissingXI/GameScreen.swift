import SwiftUI

/// The games of the app, each with its own tab.
enum Game: String {
    case missingXI = "missing-xi"
    case player = "giocatore"

    /// Where the phone keeps the last one used, which the app opens on.
    static let lastKey = "ultimo-gioco"
}

/// What a game has of its own: the day chosen in its calendar, the challenge of that day and how its download went.
struct GameDay<T> {
    let saved: (String) -> T?
    var selected: String?
    private(set) var challenge: T?
    /// What the last download found: nil until it ends, or when there is no network.
    var index: ChallengeIndex?
    var synced = false

    init(saved: @escaping (String) -> T?) { self.saved = saved }

    /// Reads the saved file again; a chosen day that has left the calendar gives way to today.
    mutating func refresh(_ today: String) {
        if let selected, !ChallengeFiles.days().contains(selected) { self.selected = nil }
        challenge = saved(selected ?? today)
    }
}

/// What the games share: the bar with the sounds, the calendar and the reason why a day has no challenge.
struct GameScreen<T, Leading: View, Content: View>: View {
    let name: String
    /// The name in the bar, its second part in light blue.
    let wordmark: (String, String)
    /// The page as blue as the bar, with light colours on it.
    var dark = false
    let leading: Leading
    let today: String
    @Binding var day: GameDay<T>
    @ViewBuilder let content: (T) -> Content

    private var date: String { day.selected ?? today }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                CalendarView(days: ChallengeFiles.days().reversed(), today: today, selected: date, dark: dark) { day.selected = $0 == today ? nil : $0 }
                Group {
                    if let challenge = day.challenge {
                        content(challenge)
                    } else if !day.synced {
                        ProgressView().tint(dark ? .white : nil)
                    } else {
                        VStack(spacing: 8) {
                            Text("Sfida non disponibile")
                                .font(.title2.bold())
                            if let message = unavailableReason {
                                Text(message).foregroundStyle(dark ? Color.mist : .muted)
                            }
                        }
                        .multilineTextAlignment(.center)
                        .padding()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(dark ? Color.navy : .page)
            .foregroundStyle(dark ? Color.white : .ink)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("\(wordmark.0)\(Text(wordmark.1).foregroundStyle(Color.sky))")
                        .font(.title2.weight(.heavy))
                        .tracking(-1)
                        .foregroundStyle(.white)
                        .accessibilityLabel(name)
                        .accessibilityAddTraits(.isHeader)
                }
                // Only the icon: iOS 26 puts a glass capsule behind bar buttons.
                if #available(iOS 26, *) {
                    ToolbarItem(placement: .topBarLeading) { leading }.sharedBackgroundVisibility(.hidden)
                    ToolbarItem(placement: .topBarTrailing) { soundButton }.sharedBackgroundVisibility(.hidden)
                } else {
                    ToolbarItem(placement: .topBarLeading) { leading }
                    ToolbarItem(placement: .topBarTrailing) { soundButton }
                }
            }
            .toolbarBackground(Color.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private var soundButton: some View {
        let sounds = Sounds.shared
        return Button { sounds.toggle() } label: {
            Image(systemName: sounds.on ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .tint(.white)
        .accessibilityLabel(sounds.on ? "Disattiva suoni" : "Attiva suoni")
    }

    /// Why the chosen day has no file: a newer app is needed, or the download is still to be made.
    private var unavailableReason: String? {
        if let index = day.index, index.schemaVersion > ChallengeFiles.supportedSchema { return "Aggiorna l'app per giocare le nuove sfide." }
        if day.index == nil || day.index?.dates.contains(date) == true { return "Serve la connessione a Internet per scaricarla." }
        return nil
    }
}

/// The links at the bottom of every game, in a column when large text leaves no room for the row.
struct GameLinks: View {
    let howToPlay: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 20) { links }
            VStack(spacing: 12) { links }
        }
        .font(.footnote)
        .tint(Color.muted)
    }

    // App Review wants the privacy policy reachable from inside the app.
    @ViewBuilder private var links: some View {
        Button("Come si gioca", action: howToPlay)
        Link("Supporto", destination: ChallengeFiles.baseURL.appending(path: "supporto.html"))
        Link("Privacy", destination: ChallengeFiles.baseURL.appending(path: "privacy.html"))
    }
}
