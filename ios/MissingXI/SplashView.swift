import SwiftUI

/// The icon's three tiles dropping in, once per cold launch: iOS keeps its own launch screen still.
struct SplashView: View {
    let done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = false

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
        // Done when the tiles are down, not after a set time: the first frame of a cold launch can be late.
        .onAppear { withAnimation { landed = true } completion: { done() } }
    }

    private func tile(_ symbol: some View, _ ink: Color, on face: String, edge: String, tilt: Double, order: Double) -> some View {
        let down = landed || reduceMotion
        return symbol
            .font(.system(size: 52, weight: .heavy))
            .foregroundStyle(ink)
            .frame(width: 84, height: 84)
            .background(Color(hex: face), in: .rect(cornerRadius: 14))
            .background(Color(hex: edge), in: .rect(cornerRadius: 14).offset(y: 8))
            .rotationEffect(.degrees(down ? tilt : tilt * 5))
            .offset(y: down ? 0 : -600)
            .animation(.spring(duration: 0.55, bounce: 0.35).delay(order * 0.12), value: landed)
    }
}
