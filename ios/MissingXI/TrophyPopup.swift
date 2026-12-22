import SwiftUI

/// Shows each trophy the moment it is won, like a console does. It has its own window: an overlay would stay under the guess panel.
@MainActor @Observable final class TrophyPopup {
    static let shared = TrophyPopup()

    fileprivate private(set) var queue: [Trophies.Won] = []
    @ObservationIgnored private var window: UIWindow?

    func show(_ won: [Trophies.Won]) {
        queue += won
        guard window == nil, !queue.isEmpty, let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        let host = UIHostingController(rootView: PopupStage(popup: self))
        host.view.backgroundColor = .clear
        let window = UIWindow(windowScene: scene)
        // Only the top of the screen: a full window would also decide the colour of the status bar.
        window.frame = CGRect(x: 0, y: 0, width: scene.screen.bounds.width, height: 320)
        window.windowLevel = .alert + 1
        window.backgroundColor = .clear
        // The game goes on underneath, and VoiceOver gets an announcement instead.
        window.isUserInteractionEnabled = false
        window.accessibilityElementsHidden = true
        window.rootViewController = host
        window.isHidden = false
        self.window = window
    }

    fileprivate func next() {
        queue.removeFirst()
        if queue.isEmpty { window = nil }
    }
}

private struct PopupStage: View {
    let popup: TrophyPopup

    var body: some View {
        VStack {
            if let won = popup.queue.first {
                PopupCard(won: won, hold: popup.queue.count > 1 ? 1.8 : 3) { popup.next() }.id(won.id)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 12)
    }
}

/// A disc with the pennant drops in, widens to say what was won, then closes and leaves.
private struct PopupCard: View {
    let won: Trophies.Won
    let hold: Double
    let done: () -> Void
    @State private var shown = false
    @State private var open = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 14) {
            PennantView(won)
                .frame(width: 50)
                // Just hung on its nail: it swings and comes to rest.
                .keyframeAnimator(initialValue: 0.0, trigger: shown && !reduceMotion) { view, angle in
                    view.rotationEffect(.degrees(angle), anchor: .top)
                } keyframes: { _ in
                    KeyframeTrack {
                        CubicKeyframe(16, duration: 0.18)
                        CubicKeyframe(-12, duration: 0.3)
                        CubicKeyframe(8, duration: 0.3)
                        CubicKeyframe(-4, duration: 0.3)
                        CubicKeyframe(0, duration: 0.3)
                    }
                }
            if open {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Nuovo gagliardetto").font(.footnote.weight(.semibold)).foregroundStyle(Color(hex: "#ffe08a"))
                    Text(won.name).font(.headline)
                }
                .foregroundStyle(.white)
                .padding(.trailing, 14)
                .transition(.opacity)
            }
        }
        .padding(.vertical, 11)
        .padding(.horizontal, 17)
        .background(Color(hex: "#10403d"), in: .rect(cornerRadius: 42))
        .clipShape(.rect(cornerRadius: 42))
        .overlay { RoundedRectangle(cornerRadius: 42).stroke(.white.opacity(0.22)) }
        .shadow(color: .black.opacity(0.35), radius: 12, y: 5)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .scaleEffect(shown || reduceMotion ? 1 : 0.4, anchor: .top)
        .offset(y: shown || reduceMotion ? 0 : -150)
        .opacity(shown || !reduceMotion ? 1 : 0)
        .task { await play() }
    }

    private func play() async {
        AccessibilityNotification.Announcement("Nuovo gagliardetto: \(won.name)").post()
        func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
        // With «Riduci movimento» the whole card only fades.
        if reduceMotion { open = true }
        withAnimation(reduceMotion ? .easeOut(duration: 0.3) : .spring(duration: 0.5, bounce: 0.35)) { shown = true }
        await pause(0.45)
        Sounds.shared.play(.trophy)
        if !reduceMotion { withAnimation(.spring(duration: 0.45, bounce: 0.2)) { open = true } }
        await pause(hold)
        if !reduceMotion {
            withAnimation(.easeInOut(duration: 0.3)) { open = false }
            await pause(0.3)
        }
        withAnimation(.easeIn(duration: 0.25)) { shown = false }
        await pause(0.3)
        done()
    }
}
