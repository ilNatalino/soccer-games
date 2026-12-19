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
    private enum Load {
        case loading, loaded(Challenge), unavailable
    }

    @State private var load = Load.loading

    var body: some View {
        NavigationStack {
            Group {
                switch load {
                case .loading:
                    ProgressView()
                case .loaded(let challenge):
                    ChallengeView(challenge: challenge)
                case .unavailable:
                    Text("Sfida non disponibile")
                        .font(.title2.bold())
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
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
        .task {
            // shortcut: any download error reads as unavailable; ticket 04 adds saved files and the offline message.
            let challenge = try? await ChallengeFiles.challenge(for: ChallengeFiles.today())
            load = challenge.map(Load.loaded) ?? .unavailable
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
