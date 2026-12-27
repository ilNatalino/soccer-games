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
    @AppStorage(Game.lastKey) private var game = Game.missingXI
    @State private var today = ChallengeFiles.today()
    @State private var missingXI = GameDay { ChallengeFiles.saved($0) }
    @State private var player = GameDay { ChallengeFiles.savedPlayer($0) }
    @State private var splash = true
    // Not `!splash`, which turns true while the animation is still fading out.
    @State private var opened = false
    @State private var explaining = false
    @State private var explainingPlayer = false

    var body: some View {
        TabView(selection: $game) {
            GameScreen(name: "Missing XI", wordmark: ("MISSING ", "XI"), leading: trophiesLink, today: today, day: $missingXI) { challenge in
                ChallengeView(challenge: challenge, days: ChallengeFiles.days()) { explaining = true }.id(challenge.date)
            }
            .tabItem { Label("Missing XI", systemImage: "tshirt.fill") }
            .tag(Game.missingXI)
            GameScreen(name: "Identikit", wordmark: ("IDENTI", "KIT"), dark: true, leading: StreakBadge(streak: .player), today: today, day: $player) { challenge in
                PlayerChallengeView(challenge: challenge) { explainingPlayer = true }.id(challenge.date)
            }
            // iOS 17 and 18 follow the scheme only while the background of the bar is in view.
            .toolbarBackground(Color.navy, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarColorScheme(.dark, for: .tabBar)
            .tabItem { Label("Identikit", systemImage: "person.fill.questionmark") }
            .tag(Game.player)
        }
        .overlay {
            if splash {
                SplashView {
                    withAnimation(.easeOut(duration: 0.25).delay(0.4)) { splash = false } completion: {
                        opened = true
                        explainIfNeeded()
                    }
                }
            }
        }
        // Seen once closed, also by dragging it down.
        .sheet(isPresented: $explaining, onDismiss: { HowToPlayView.markSeen() }) { HowToPlayView() }
        .sheet(isPresented: $explainingPlayer, onDismiss: { PlayerHowToPlayView.markSeen() }) { PlayerHowToPlayView() }
        .onChange(of: game) { if opened { explainIfNeeded() } }
        // On every opening and return to the foreground: a new day, then the saved file at once, then the download.
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            refreshToday()
            missingXI.index = await ChallengeFiles.sync()
            missingXI.synced = true
            missingXI.refresh(today)
            // The files of the days away, and those the reminder names, may have just arrived.
            Streak.shared.refresh()
            Reminder.reschedule()
        }
        // A task of its own, so that neither game waits for the other's download.
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            player.index = await ChallengeFiles.sync(PlayerChallenge.self, in: ChallengeFiles.playerFolder)
            player.synced = true
            player.refresh(today)
            Streak.player.refresh()
        }
        // Also on the way out: iOS may refuse the notices written in the instant after the permission.
        .onChange(of: scenePhase) { if scenePhase == .background { Reminder.reschedule() } }
        .onChange(of: missingXI.selected) { missingXI.refresh(today) }
        .onChange(of: player.selected) { player.refresh(today) }
        // The notice names today's match, and the app may have been left on another day.
        .onChange(of: NoticeTap.shared.count) {
            missingXI.selected = nil
            explaining = false
            explainingPlayer = false
        }
        // While the app stays open, «Oggi» moves on at Rome's midnight.
        .task(id: today) {
            try? await Task.sleep(for: .seconds(ChallengeFiles.nextMidnight().timeIntervalSinceNow))
            refreshToday()
        }
    }

    /// The panel of the game on screen, if its player has never closed it.
    private func explainIfNeeded() {
        switch game {
        case .missingXI: explaining = HowToPlayView.isNeeded()
        case .player: explainingPlayer = PlayerHowToPlayView.isNeeded()
        }
    }

    private var trophiesLink: some View {
        NavigationLink { TrophiesView() } label: { StreakBadge() }
            .accessibilityHint("Apre streak e trofei")
    }

    private func refreshToday() {
        today = ChallengeFiles.today()
        GameState.settle(today)
        Streak.shared.refresh()
        Streak.player.refresh()
        missingXI.refresh(today)
        player.refresh(today)
    }
}

/// The days in a row; the flame fills once today's challenge counts, and turns blue when everything is guessed: eleven out of eleven, or the footballer at the first attempt.
struct StreakBadge: View {
    var streak = Streak.shared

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
    var dark = false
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
        .foregroundStyle(date == nil ? (dark ? Color.white : .muted).opacity(0.35) : dark ? .white : .navy)
        .disabled(date == nil)
        .accessibilityLabel(label)
    }
}

extension Color {
    static let navy = Color(hex: "#112238")
    /// The blue of the main button.
    static let action = Color(hex: "#234e9d")
    static let ink = Color(hex: "#172333")
    static let muted = Color(hex: "#53647a")
    static let page = Color(hex: "#f4f6f8")
    /// On the navy page of Identikit: the clues found and the button, then the quieter texts.
    static let sky = Color(hex: "#8fb7ff"), mist = Color(hex: "#c9d5e6")

    /// A `#RRGGBB` colour from the challenge files or the site's stylesheet.
    init(hex: String) {
        let value = UInt32(hex.dropFirst(), radix: 16) ?? 0
        self.init(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }
}
