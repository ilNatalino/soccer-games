import SwiftUI
import UserNotifications

@main
struct MissingXIApp: App {
    // Set any later, iOS would not tell of the tap that opens the app.
    init() { UNUserNotificationCenter.current().delegate = NoticeTap.shared }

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
    @State private var splash = true
    @State private var explaining = false

    private var date: String { selected ?? today }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                CalendarView(days: ChallengeFiles.days().reversed(), today: today, selected: date) { selected = $0 == today ? nil : $0 }
                Group {
                    if let challenge {
                        ChallengeView(challenge: challenge, days: ChallengeFiles.days()) { explaining = true }.id(challenge.date)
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
                // Only the icon: iOS 26 puts a glass capsule behind bar buttons.
                if #available(iOS 26, *) {
                    ToolbarItem(placement: .topBarLeading) { trophiesLink }.sharedBackgroundVisibility(.hidden)
                    ToolbarItem(placement: .topBarTrailing) { soundButton }.sharedBackgroundVisibility(.hidden)
                } else {
                    ToolbarItem(placement: .topBarLeading) { trophiesLink }
                    ToolbarItem(placement: .topBarTrailing) { soundButton }
                }
            }
            .toolbarBackground(Color.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .overlay {
            if splash {
                SplashView {
                    withAnimation(.easeOut(duration: 0.25).delay(0.4)) { splash = false } completion: { explaining = HowToPlayView.isNeeded() }
                }
            }
        }
        // Seen once closed, also by dragging it down.
        .sheet(isPresented: $explaining, onDismiss: { HowToPlayView.markSeen() }) { HowToPlayView() }
        // On every opening and return to the foreground: a new day, then the saved file at once, then the download.
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            refreshToday()
            index = await ChallengeFiles.sync()
            synced = true
            challenge = ChallengeFiles.saved(date)
            // The files of the days away, and those the reminder names, may have just arrived.
            Streak.shared.refresh()
            Reminder.reschedule()
        }
        // Also on the way out: iOS may refuse the notices written in the instant after the permission.
        .onChange(of: scenePhase) { if scenePhase == .background { Reminder.reschedule() } }
        .onChange(of: selected) { challenge = ChallengeFiles.saved(date) }
        // The notice names today's match, and the app may have been left on another day.
        .onChange(of: NoticeTap.shared.count) {
            selected = nil
            explaining = false
        }
        // While the app stays open, «Oggi» moves on at Rome's midnight.
        .task(id: today) {
            try? await Task.sleep(for: .seconds(ChallengeFiles.nextMidnight().timeIntervalSinceNow))
            refreshToday()
        }
    }

    private var trophiesLink: some View {
        NavigationLink { TrophiesView() } label: { StreakBadge() }
            .accessibilityHint("Apre streak e trofei")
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

    private func refreshToday() {
        today = ChallengeFiles.today()
        GameState.settle(today)
        Streak.shared.refresh()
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

/// The days in a row; the flame fills once today's challenge counts, and turns blue with eleven out of eleven.
struct StreakBadge: View {
    private let streak = Streak.shared

    // Not the tricolour of the pennants: a tricolour flame is a political symbol.
    var flame: (symbol: String, color: Color) {
        switch streak.day {
        case .open, .empty: ("flame", .white)
        case .done: ("flame.fill", Color(hex: "#ffb02e"))
        case .perfect: ("flame.fill", Color(hex: "#8fb7ff"))
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: flame.symbol).foregroundStyle(flame.color)
            Text("\(streak.current)")
                .font(.headline)
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .fixedSize()
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(streak.spokenLabel)
    }
}

/// The chosen day of the last eight (oldest first), between arrows to the day before and after.
struct CalendarView: View {
    let days: [String]
    let today: String
    let selected: String
    let choose: (String) -> Void

    private var index: Int? { days.firstIndex(of: selected) }
    var previous: String? { index.flatMap { $0 > 0 ? days[$0 - 1] : nil } }
    var next: String? { index.flatMap { $0 < days.count - 1 ? days[$0 + 1] : nil } }

    private func label(_ date: String) -> String {
        guard date != today, let day = try? Date(date, strategy: .iso8601.year().month().day()) else { return "Oggi" }
        return day.formatted(Date.FormatStyle(locale: Locale(identifier: "it_IT"), timeZone: .gmt).weekday(.abbreviated).day().month(.abbreviated))
    }

    var body: some View {
        HStack {
            arrow("chevron.left", "Giorno precedente", to: previous)
            Text(label(selected))
                .font(.headline)
                .frame(maxWidth: .infinity)
            arrow("chevron.right", "Giorno successivo", to: next)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }

    private func arrow(_ symbol: String, _ label: String, to date: String?) -> some View {
        Button { date.map(choose) } label: {
            Image(systemName: symbol).font(.headline).frame(width: 44, height: 44)
        }
        // The page's ink would hide the disabled look.
        .foregroundStyle(date == nil ? Color.muted.opacity(0.35) : Color.navy)
        .disabled(date == nil)
        .accessibilityLabel(label)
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
