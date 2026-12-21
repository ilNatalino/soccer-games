import SwiftUI

/// The icon's three tiles turning over one by one, once per cold launch: iOS keeps its own launch screen still.
struct SplashView: View {
    let done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turned = false

    var body: some View {
        HStack(spacing: 10) {
            tile(Text("G"), .white, on: "#009246", edge: "#006b32", tilt: -6, order: 0)
            tile(Image(systemName: "soccerball"), .navy, on: "#ffffff", edge: "#c9d1df", tilt: 3, order: 1)
            tile(Text("L"), .white, on: "#ce2b37", edge: "#9b1f28", tilt: -4, order: 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.navy)
        .ignoresSafeArea()
        .accessibilityHidden(true)
        // Done when the tiles are turned, not after a set time: the first frame of a cold launch can be late.
        .onAppear { withAnimation { turned = true } completion: { done() } }
    }

    private func tile(_ symbol: some View, _ ink: Color, on face: String, edge: String, tilt: Double, order: Double) -> some View {
        FlipTile(symbol: symbol.foregroundStyle(ink), face: face, edge: edge, angle: turned || reduceMotion ? 180 : 0)
            .animation(.easeInOut(duration: 0.45).delay(0.3 + order * 0.15), value: turned)
            .rotationEffect(.degrees(tilt))
    }
}

/// Blank like the game's empty cells, then the icon's face from halfway round.
private struct FlipTile<Symbol: View>: View, Animatable {
    let symbol: Symbol
    let face: String
    let edge: String
    var angle: Double
    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        let shown = angle > 90
        symbol
            .font(.system(size: 52, weight: .heavy))
            .opacity(shown ? 1 : 0)
            .frame(width: 84, height: 84)
            .background(Color(hex: shown ? face : "#ffffff"), in: .rect(cornerRadius: 14))
            .background(Color(hex: shown ? edge : "#c9d1df"), in: .rect(cornerRadius: 14).offset(y: 8))
            // The new face comes up from the other side, or it would land upside down.
            .rotation3DEffect(.degrees(shown ? angle - 180 : angle), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
    }
}
