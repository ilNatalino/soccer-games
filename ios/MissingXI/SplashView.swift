import SwiftUI

/// The icon's three tiles turning over one by one, once per cold launch: iOS keeps its own launch screen still.
struct SplashView: View {
    let done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turned = false

    var body: some View {
        // Cut from AppIcon.png with their margins, so side by side they sit as in the icon.
        HStack(spacing: 0) {
            tile("TileG", tilt: -6, order: 0)
            tile("TileBall", tilt: 3, order: 1)
            tile("TileL", tilt: -4, order: 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.navy)
        .ignoresSafeArea()
        .accessibilityHidden(true)
        // Done when the tiles are turned, not after a set time: the first frame of a cold launch can be late.
        .onAppear { withAnimation { turned = true } completion: { done() } }
    }

    private func tile(_ image: String, tilt: Double, order: Double) -> some View {
        FlipTile(image: image, tilt: tilt, angle: turned || reduceMotion ? 180 : 0)
            .animation(.easeInOut(duration: 0.45).delay(0.3 + order * 0.15), value: turned)
    }
}

/// Blank like the game's empty cells, then the icon's face from halfway round.
private struct FlipTile: View, Animatable {
    let image: String
    /// The degrees the tile leans in the image: it turns around its own axis, not the screen's.
    let tilt: Double
    var angle: Double
    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        let shown = angle > 90
        Image(shown ? image : image + "Blank")
            // The new face comes up from the other side, or it would land upside down.
            .rotation3DEffect(
                .degrees(shown ? angle - 180 : angle),
                axis: (x: cos(tilt * .pi / 180), y: sin(tilt * .pi / 180), z: 0), perspective: 0.5)
    }
}
