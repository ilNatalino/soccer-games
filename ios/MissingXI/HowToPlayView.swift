import SwiftUI

/// The rules in one panel (see .scratch/come-si-gioca/spec.md): up by itself the first time, then from the link under the challenge.
struct HowToPlayView: View {
    // Common surnames: real players appear only in the challenges.
    private static let answer = "RUSSO", guess = "ROSSI"

    /// Every key of the game starts like this, so an update does not explain the game to those who already play it.
    static func isNeeded(_ defaults: UserDefaults = .standard) -> Bool {
        !defaults.dictionaryRepresentation().keys.contains { $0.hasPrefix("missing-xi:") }
    }

    static func markSeen(_ defaults: UserDefaults = .standard) { defaults.set(true, forKey: "missing-xi:come-si-gioca") }

    var body: some View {
        HowToPlayPanel {
            HowToPlayStep("Ogni giorno una partita storica. Indovina gli undici titolari di una delle due squadre.") {
                ShirtView(jersey: "?", shirt: .init(color: "#234e9d", textColor: nil, accentColor: nil, pattern: nil, bandColors: nil), goalkeeper: false)
            }
            HowToPlayStep("Tocca una maglia e scrivi il nome del titolare, di solito il cognome. Hai sei tentativi per maglia.") {
                Image(systemName: "hand.tap.fill").howToPlayIcon()
            }
            VStack(alignment: .leading, spacing: 12) {
                Text("Se il titolare è \(Self.answer) e scrivi \(Self.guess):")
                HStack(spacing: 3) {
                    ForEach(Array(zip(Self.guess, evaluateGuess(answer: Self.answer, guess: Self.guess)).enumerated()), id: \.offset) { _, tile in
                        LetterTile(letter: String(tile.0), feedback: tile.1, delay: 0, revealing: false)
                    }
                }
                // VoiceOver has just read the same on every tile.
                VStack(alignment: .leading, spacing: 8) {
                    meaning(.correct, "al posto giusto")
                    meaning(.present, "nel nome, ma altrove")
                    meaning(.absent, "non c'è")
                }
                .accessibilityHidden(true)
            }
        }
    }

    private func meaning(_ feedback: Feedback, _ text: String) -> some View {
        HStack(spacing: 10) {
            Text(feedback.symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(feedback.color, in: .rect(cornerRadius: 4))
            Text(text)
        }
    }
}

/// What the panels of the two games share: the title, the rules that scroll and «Gioca», which stays.
struct HowToPlayPanel<Rules: View>: View {
    @ViewBuilder let rules: Rules
    @Environment(\.dismiss) private var dismiss
    // The panel is as tall as these two, or as the screen with large text: then the rules scroll and the button stays.
    @State private var rulesHeight: CGFloat = 440
    @State private var button: CGFloat = 72

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Come si gioca")
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)
                rules
            }
            .padding(24)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rulesHeight = $0 }
        }
        .safeAreaInset(edge: .bottom) {
            Button { dismiss() } label: {
                Text("Gioca")
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Color.action, in: .rect(cornerRadius: 4))
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.page)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { button = $0 }
        }
        .foregroundStyle(Color.ink)
        .presentationDetents([.height(rulesHeight + button)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.page)
    }
}

/// A rule beside its icon.
struct HowToPlayStep<Icon: View>: View {
    private let text: String
    private let icon: Icon

    init(_ text: String, @ViewBuilder icon: () -> Icon) {
        self.text = text
        self.icon = icon()
    }

    var body: some View {
        HStack(spacing: 16) {
            icon.frame(width: 52).accessibilityHidden(true)
            Text(text)
        }
    }
}

extension Image {
    func howToPlayIcon() -> some View {
        font(.system(size: 34)).foregroundStyle(Color.action)
    }
}
