import SwiftUI

/// The footballer of the day: the card, the clues and, while there are attempts left, the bar to write a name.
struct PlayerChallengeView: View {
    @State private var game: PlayerGame
    @State private var text = ""
    @State private var editing = false
    /// The text as a name just chosen left it: the suggestions stay away until it changes.
    @State private var chosen = ""
    /// The room a tried name needs, growing with the text.
    @ScaledMetric private var nameWidth = 150.0
    @AccessibilityFocusState private var fieldFocused: Bool
    @AccessibilityFocusState private var endingFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize

    private static let line = Color(hex: "#dce2e9"), border = Color(hex: "#8898ac")

    let howToPlay: () -> Void

    init(challenge: PlayerChallenge, howToPlay: @escaping () -> Void) {
        _game = State(initialValue: PlayerGame(challenge: challenge))
        self.howToPlay = howToPlay
    }

    private var options: [String] { editing && text != chosen ? suggestions(text, in: game.names) : [] }
    private var validName: String? { matchingName(text, in: game.names) }
    private var lastAttempt: Bool { game.attempts.count == PlayerGame.maxAttempts - 1 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 24) {
                    if game.finished { ending }
                    PlayerCard(challenge: game.challenge, revealed: game.finished)
                    clues
                    if !game.wrongNames.isEmpty { triedNames }
                    GameLinks(howToPlay: howToPlay)
                }
                .padding()
                .id("top")
                // Or VoiceOver, touching a suggestion, would find what the list covers.
                .accessibilityHidden(!options.isEmpty)
            }
            .scrollDismissesKeyboard(.immediately)
            .overlay(alignment: .bottom) {
                if !options.isEmpty { suggestionList.dynamicTypeSize(...DynamicTypeSize.accessibility2) }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                // Capped, or the largest texts would leave no room for the suggestions above the keyboard.
                if !game.finished { playBar.dynamicTypeSize(...DynamicTypeSize.accessibility2) }
            }
            .onChange(of: game.attempts.count) {
                if game.finished {
                    proxy.scrollTo("top", anchor: .top)
                    endingFocused = true
                } else {
                    withAnimation(reduceMotion ? nil : .default) { proxy.scrollTo(game.challenge.clues[game.discovered - 1].label) }
                    // VoiceOver is still speaking of the button just pressed, and would cut off any other priority.
                    var outcome = AttributedString(game.spokenOutcome)
                    outcome.accessibilitySpeechAnnouncementPriority = .high
                    AccessibilityNotification.Announcement(outcome).post()
                }
            }
        }
    }

    private var ending: some View {
        VStack(spacing: 8) {
            Text(game.ending.title).font(.title.weight(.heavy)).tracking(-0.8)
            Text(game.ending.sentence)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($endingFocused)
    }

    private var clues: some View {
        // The value under its name when a very large text would break the words.
        let row = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout())
        return VStack(spacing: 0) {
            ForEach(Array(game.challenge.clues.enumerated()), id: \.offset) { index, clue in
                if index > 0 { Self.line.frame(height: 1) }
                row {
                    Text(clue.label)
                    Spacer()
                    if index < game.discovered {
                        Text(clue.value)
                            .fontWeight(.bold)
                            .multilineTextAlignment(textSize.isAccessibilitySize ? .leading : .trailing)
                            .frame(minHeight: 36)
                            .transition(TurningTile().animation(reduceMotion ? nil : .easeOut(duration: 0.25)))
                    } else {
                        CoveredClue().transition(.identity)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
                .id(clue.label)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(index < game.discovered ? "\(clue.label): \(clue.value)" : "\(clue.label): da scoprire")
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 20)
        .background(.white, in: .rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).stroke(Self.line) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Indizi")
    }

    private var triedNames: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: nameWidth), alignment: .leading)], alignment: .leading, spacing: 4) {
            ForEach(game.wrongNames, id: \.self) { name in
                Text("\(Text("×").bold().foregroundStyle(Color(hex: "#a32d2d"))) \(name)").accessibilityLabel(name)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Nomi già provati")
    }

    private var suggestionList: some View {
        let names = VStack(spacing: 0) {
            ForEach(options, id: \.self) { name in
                Button { choose(name) } label: {
                    Text(name)
                        .multilineTextAlignment(.leading)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(.rect)
                }
            }
        }
        return ViewThatFits(in: .vertical) {
            names
            // Without the keyboard the list would close, and by default a scroll may dismiss it.
            ScrollView { names }.scrollDismissesKeyboard(.never)
        }
        // Back to its top when the names change.
        .id(options)
        .background(.white.shadow(.drop(color: .navy.opacity(0.2), radius: 12, y: 8)), in: .rect(cornerRadius: 4))
        .overlay { RoundedRectangle(cornerRadius: 4).stroke(Self.border) }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Suggerimenti")
    }

    private var playBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                GuessField(text: $text, editing: $editing) { field in
                    field.autocapitalizationType = .words
                    field.inlinePredictionType = .no
                    field.returnKeyType = .send
                    field.font = .preferredFont(forTextStyle: .body)
                    field.adjustsFontForContentSizeCategory = true
                    field.textColor = UIColor(Color.ink)
                    field.accessibilityLabel = "Chi è?"
                    field.focusOnShow = false
                    // Or a long text would widen the field, and the whole page with it.
                    field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
                    // The space at the sides is inside the field, so that a tap there opens the keyboard too.
                    field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 0))
                    field.leftView?.isUserInteractionEnabled = false
                    field.leftViewMode = .always
                    field.rightView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 0))
                    field.rightView?.isUserInteractionEnabled = false
                    field.rightViewMode = .always
                } onSubmit: {
                    if let validName { play(validName) } else if options.count == 1 { choose(options[0]) }
                }
                .accessibilityFocused($fieldFocused)
                .frame(height: 48)
                // Not the field's own placeholder, which VoiceOver would say after the same name.
                .background(alignment: .leading) {
                    if text.isEmpty { Text("Chi è?").foregroundStyle(Color.muted).padding(.leading, 12).accessibilityHidden(true) }
                }
                .background(.white, in: .rect(cornerRadius: 4))
                .overlay { RoundedRectangle(cornerRadius: 4).stroke(Self.border) }
                Button { if let validName { play(validName) } } label: {
                    Text("Invia")
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(minWidth: 80, minHeight: 48)
                        .background(validName == nil ? Color.muted.opacity(0.35) : Color.action, in: .rect(cornerRadius: 4))
                }
                .disabled(validName == nil)
            }
            HStack(spacing: 12) {
                Text("Tentativo \(game.attempts.count + 1) di \(PlayerGame.maxAttempts)")
                Spacer()
                Button { play(nil) } label: {
                    Text(lastAttempt ? "Mostra il nome" : "Passa")
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, 14)
                        .frame(minWidth: 80, minHeight: 44)
                        .background(.white, in: .rect(cornerRadius: 4))
                        .overlay { RoundedRectangle(cornerRadius: 4).stroke(Self.border) }
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        // Down to the edge of the screen: nothing shows through around the tab bar and the keyboard.
        .background { Color.page.ignoresSafeArea(edges: .bottom) }
        .overlay(alignment: .top) { Self.line.frame(height: 1) }
    }

    private func choose(_ name: String) {
        text = name
        chosen = name
        // VoiceOver was on the suggestion, which goes away.
        fieldFocused = true
    }

    /// Sends a name, or passes without one.
    private func play(_ name: String?) {
        // First of all: once the ending takes the field away, the keyboard would vanish instead of sliding down.
        if lastAttempt || name == game.challenge.name {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        if let name { game.submit(name, animated: !reduceMotion) } else { game.pass(animated: !reduceMotion) }
        text = ""
    }
}

/// The tile of a clue still to find.
struct CoveredClue: View {
    var body: some View {
        Text("?")
            .fontWeight(.bold)
            .foregroundStyle(.white)
            .frame(minWidth: 44, minHeight: 36)
            .background(Feedback.absent.color, in: .rect(cornerRadius: 4))
    }
}

/// The site's `turn-clue`: the tile, seen edge on, turns into the value.
private struct TurningTile: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .foregroundStyle(phase.isIdentity ? Color.ink : .white)
            .background(Feedback.absent.color.opacity(phase.isIdentity ? 0 : 1), in: .rect(cornerRadius: 4))
            // Not 90: SwiftUI ignores a rotation that leaves nothing to see.
            .rotation3DEffect(.degrees(phase.isIdentity ? 0 : 89), axis: (x: 1, y: 0, z: 0), perspective: 0)
    }
}
