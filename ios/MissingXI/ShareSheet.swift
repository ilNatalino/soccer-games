import SwiftUI

/// What a friend will see in the chat, and the two ways to send it (see .scratch/identikit-condividi/spec.md).
struct ShareSheet: View {
    let challenge: PlayerChallenge
    // The panel is as tall as its content, or as the screen with large text: then it scrolls.
    @State private var height: CGFloat = 330
    /// When the link was last copied: the button says so for two seconds.
    @State private var copied: Date?
    @ScaledMetric(relativeTo: .title) private var titleSize = 24.0
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize

    /// From iOS 26 the panel floats, and only the system's corners follow those of the screen.
    private var corners: CGFloat? { if #available(iOS 26, *) { nil } else { 20 } }

    var body: some View {
        let buttons = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Vediamo se lo sa un amico")
                    .font(.system(size: titleSize, weight: .heavy))
                    .tracking(-0.7)
                    .accessibilityAddTraits(.isHeader)
                AsyncImage(url: challenge.picture) { $0.resizable() } placeholder: { Color.navy }
                    .aspectRatio(1200 / 630, contentMode: .fit)
                    .clipShape(.rect(cornerRadius: 12))
                    .accessibilityElement()
                    .accessibilityLabel("\(challenge.spokenCard(revealed: false)) Chi è?")
                    .accessibilityAddTraits(.isImage)
                    .padding(.top, 8)
                    .padding(.bottom, 14)
                buttons {
                    ShareLink(item: challenge.link) { Label("Condividi", systemImage: "square.and.arrow.up").shareLook(width: .infinity) }
                    Button(action: copy) {
                        Text(copied == nil ? "Copia il link" : "Copiato")
                            .shareLook(.white, width: .infinity)
                            .overlay { RoundedRectangle(cornerRadius: 8).stroke(Color(hex: "#8898ac")) }
                    }
                }
            }
            .padding(20)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .foregroundStyle(Color.ink)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
        .presentationCornerRadius(corners)
        // Pressed again, it starts over.
        .task(id: copied) {
            guard copied != nil, (try? await Task.sleep(for: .seconds(2))) != nil else { return }
            copied = nil
        }
        .onChange(of: NoticeTap.shared.count) { dismiss() }
    }

    private func copy() {
        UIPasteboard.general.url = challenge.link
        copied = .now
        // VoiceOver is still speaking of the button just pressed, and would cut off any other priority.
        var done = AttributedString("Copiato")
        done.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(done).post()
    }
}

extension View {
    /// The look of «Invia», for the buttons that share.
    func shareLook(_ color: Color = .sky, width: CGFloat? = nil) -> some View {
        fontWeight(.bold)
            // Never a word broken in two: the largest texts get smaller instead.
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .foregroundStyle(Color.navy)
            .padding(.horizontal, 14)
            .frame(maxWidth: width, minHeight: 48)
            .background(color, in: .rect(cornerRadius: 8))
    }
}
