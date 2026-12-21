import SwiftUI

/// The icon's three tiles dropping in, once per cold launch: iOS keeps its own launch screen still.
struct SplashView: View {
    let done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = false

    var body: some View {
        // Cut from AppIcon.png with their margins, so side by side they sit as in the icon.
        HStack(spacing: 0) {
            tile("TileG", lean: -24, order: 0)
            tile("TileBall", lean: 12, order: 1)
            tile("TileL", lean: -16, order: 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.navy)
        .ignoresSafeArea()
        .accessibilityHidden(true)
        // Done when the tiles are down, not after a set time: the first frame of a cold launch can be late.
        .onAppear { withAnimation { landed = true } completion: { done() } }
    }

    /// `lean` is the extra turn, in degrees, the tile loses as it falls.
    private func tile(_ image: String, lean: Double, order: Double) -> some View {
        let down = landed || reduceMotion
        return Image(image)
            .rotationEffect(.degrees(down ? 0 : lean))
            .offset(y: down ? 0 : -600)
            .animation(.spring(duration: 0.55, bounce: 0.35).delay(order * 0.12), value: landed)
    }
}
