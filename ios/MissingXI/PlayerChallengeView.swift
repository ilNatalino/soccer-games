import StoreKit
import SwiftUI

/// The footballer of the day: the ball with the clues, the card and the bar to write a name, where the ending goes too.
struct PlayerChallengeView: View {
    @State private var game: PlayerGame
    @State private var text = ""
    @State private var editing = false
    /// The text as a name just chosen left it: the suggestions stay away until it changes.
    @State private var chosen = ""
    /// What card and bar leave to the ball, the same for the whole challenge.
    @State private var room = CGSize.zero
    @State private var sharing = false
    /// The room a tried name needs, growing with the text.
    @ScaledMetric private var nameWidth = 150.0
    @AccessibilityFocusState private var fieldFocused: Bool
    @AccessibilityFocusState private var endingFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.requestReview) private var requestReview

    let howToPlay: () -> Void

    init(challenge: PlayerChallenge, howToPlay: @escaping () -> Void) {
        _game = State(initialValue: PlayerGame(challenge: challenge))
        self.howToPlay = howToPlay
    }

    private var options: [String] { editing && text != chosen ? suggestions(text, in: game.names) : [] }
    private var validName: String? { matchingName(text, in: game.names) }
    /// Why there are no suggestions and «Invia» is off.
    private var alreadyTried: Bool { !suggestions(text, in: game.attempts).isEmpty && suggestions(text, in: game.names).isEmpty }
    /// Where the smallest ball would push the numbers out of view.
    private var cardFirst: Bool { textSize.isAccessibilitySize || room.height < 293 }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    jokerNotice
                    if cardFirst { card.padding(.top, 4).padding(.bottom, 14) }
                    if textSize.isAccessibilitySize {
                        clues
                    } else {
                        PlayerBall(game: game, radius: PlayerBall.radius(in: room))
                    }
                    if !cardFirst { card.padding(.top, 2) }
                    if !game.wrongNames.isEmpty { triedNames.padding(.top, 8) }
                    GameLinks(howToPlay: howToPlay).foregroundStyle(Color.mist).padding(.top, 12)
                }
                .padding(.bottom)
                .id("top")
                // Or VoiceOver, touching a suggestion, would find what the list covers.
                .accessibilityHidden(!options.isEmpty)
            }
            .scrollDismissesKeyboard(.immediately)
            .overlay(alignment: .bottom) {
                if !options.isEmpty { suggestionList.dynamicTypeSize(...DynamicTypeSize.accessibility2) }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Group { if game.finished { ending } else { playBar } }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 6)
                    // Down to the edge of the screen: nothing shows through around the tab bar and the keyboard.
                    .background {
                        Color.navy.ignoresSafeArea(edges: .bottom)
                        // Only the ending, not under the tab bar: its light texts could not be read there.
                        if game.finished { Color.white }
                    }
                    // Capped, or the largest texts would leave no room for the suggestions above the keyboard.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            }
            .background {
                // Card and bar as they are while playing, with the keyboard closed: the rest is for the ball.
                VStack(spacing: 0) {
                    jokerNotice
                    Color.clear.onGeometryChange(for: CGSize.self) { $0.size } action: { room = $0 }
                    PlayerCard(challenge: game.challenge, revealed: false, onOneLine: true).padding(.horizontal, 20)
                    Text("Tentativo").font(.callout).padding(.top, 64).padding(.bottom, 6)
                }
                .hidden()
                .ignoresSafeArea(.keyboard)
            }
            .onChange(of: game.attempts.count) {
                if game.finished {
                    proxy.scrollTo("top", anchor: .top)
                    endingFocused = true
                    if game.guessed {
                        Task {
                            // Time to read name and ending. Apple decides whether it shows, three times a year at most.
                            try? await Task.sleep(for: .seconds(3))
                            if !sharing { requestReview() }
                        }
                    }
                } else {
                    withAnimation(reduceMotion ? nil : .default) { proxy.scrollTo(game.challenge.clues[game.discovered - 1].label) }
                    // VoiceOver is still speaking of the button just pressed, and would cut off any other priority.
                    var outcome = AttributedString(game.spokenOutcome)
                    outcome.accessibilitySpeechAnnouncementPriority = .high
                    AccessibilityNotification.Announcement(outcome).post()
                }
            }
        }
        .sheet(isPresented: $sharing) { ShareSheet(challenge: game.challenge) }
    }

    /// The button beside the sentence, or below when they do not fit.
    private var ending: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                sentence
                Spacer(minLength: 14)
                shareButton
            }
            VStack(alignment: .leading, spacing: 10) {
                sentence
                shareButton
            }
        }
        // As high as field and counter, whose place it takes.
        .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
    }

    private var sentence: some View {
        EndingText(text: game.ending)
            .foregroundStyle(Color.ink)
            .accessibilityLabel(game.guessed ? game.ending : "\(game.ending). Era \(game.challenge.name)")
            .accessibilityAddTraits(.isHeader)
            .accessibilityFocused($endingFocused)
    }

    private var shareButton: some View {
        Button { sharing = true } label: { Label("Condividi", systemImage: "square.and.arrow.up").shareLook() }
    }

    /// Above today's challenge only: a joker used, until it is concluded, or the one it has just brought.
    @ViewBuilder private var jokerNotice: some View {
        let streak = Streak.player
        if game.challenge.date == ChallengeFiles.today(), let notice = streak.jokerNotice ?? streak.earnedNotice {
            // Small and without a box, or the numbers would no longer fit under the ball.
            Text(notice)
                .font(.footnote.weight(.semibold))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
                .accessibilitySortPriority(2)
        }
    }

    /// Its place is before the clues, also when it is under the ball.
    private var card: some View {
        PlayerCard(challenge: game.challenge, revealed: game.finished).padding(.horizontal, 20).accessibilitySortPriority(1)
    }

    /// Instead of the ball, when the texts are too large for its panels.
    private var clues: some View {
        VStack(spacing: 0) {
            ForEach(Array(game.challenge.clues.enumerated()), id: \.offset) { index, clue in
                if index > 0 { Color(hex: "#5b7296").frame(height: 1) }
                VStack(alignment: .leading, spacing: 0) {
                    Text(clue.label)
                    if index < game.discovered {
                        Text(clue.text)
                            .fontWeight(.bold)
                            .foregroundStyle(Color.sky)
                            .frame(minHeight: 36)
                            .transition(TurningClue(tile: .rect(cornerRadius: 4)).animation(reduceMotion ? nil : .easeOut(duration: 0.25)))
                    } else {
                        Text("?")
                            .fontWeight(.bold)
                            .foregroundStyle(Color.navy)
                            .frame(minWidth: 44, minHeight: 36)
                            .background(.white, in: .rect(cornerRadius: 4))
                            .transition(.identity)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
                .id(clue.label)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(clue.heard(discovered: index < game.discovered))
            }
        }
        .padding(.horizontal, 20)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Indizi")
    }

    private var triedNames: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: nameWidth), alignment: .leading)], alignment: .leading, spacing: 4) {
            ForEach(game.wrongNames, id: \.self) { name in
                Text("\(Text("×").fontWeight(.heavy).foregroundStyle(Color(hex: "#ff9d9d"))) \(name)").accessibilityLabel(name)
            }
        }
        .font(.callout)
        .foregroundStyle(Color.mist)
        .padding(.horizontal, 20)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Nomi già provati")
    }

    private var suggestionList: some View {
        let names = VStack(spacing: 0) {
            ForEach(options, id: \.self) { name in
                Button { choose(name) } label: {
                    Text(name)
                        .multilineTextAlignment(.leading)
                        .padding(.horizontal, 14)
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
        .foregroundStyle(Color.ink)
        .background(.white.shadow(.drop(color: .navy.opacity(0.2), radius: 12, y: 8)), in: .rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).stroke(Color(hex: "#8898ac")) }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Suggerimenti")
    }

    private var playBar: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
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
                    field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 0))
                    field.leftView?.isUserInteractionEnabled = false
                    field.leftViewMode = .always
                    field.rightView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 0))
                    field.rightView?.isUserInteractionEnabled = false
                    field.rightViewMode = .always
                } onSubmit: {
                    if let validName { play(validName) } else if options.count == 1 { choose(options[0]) }
                }
                .accessibilityFocused($fieldFocused)
                .frame(height: 48)
                // Not the field's own placeholder, which VoiceOver would say after the same name.
                .background(alignment: .leading) {
                    if text.isEmpty { Text("Chi è?").foregroundStyle(Color.muted).padding(.leading, 14).accessibilityHidden(true) }
                }
                .background(.white, in: .rect(cornerRadius: 8))
                Button { if let validName { play(validName) } } label: {
                    Text("Invia")
                        .fontWeight(.bold)
                        .foregroundStyle(validName == nil ? Color.mist : .navy)
                        .padding(.horizontal, 14)
                        .frame(minWidth: 80, minHeight: 48)
                        .background(validName == nil ? Color(hex: "#2c4060") : .sky, in: .rect(cornerRadius: 8))
                }
                .disabled(validName == nil)
            }
            HStack(spacing: 10) {
                Text("Tentativo \(game.attempts.count + 1)/\(PlayerGame.maxAttempts)")
                    .fixedSize()
                    // VoiceOver would call 1/6 a sixth.
                    .accessibilityLabel("Tentativo \(game.attempts.count + 1) di \(PlayerGame.maxAttempts)")
                Spacer(minLength: 0)
                if alreadyTried {
                    // On one line also with large texts: the bar must not grow while writing.
                    Text("Già provato").fontWeight(.bold).foregroundStyle(Color(hex: "#ff9d9d")).lineLimit(1).minimumScaleFactor(0.5)
                }
            }
            .font(.callout)
        }
        .onChange(of: alreadyTried) {
            // VoiceOver is still speaking of the letter just typed, and would cut off any other priority.
            var notice = AttributedString("Già provato")
            notice.accessibilitySpeechAnnouncementPriority = .high
            if alreadyTried { AccessibilityNotification.Announcement(notice).post() }
        }
    }

    private func choose(_ name: String) {
        text = name
        chosen = name
        // VoiceOver was on the suggestion, which goes away.
        fieldFocused = true
    }

    private func play(_ name: String) {
        // First of all: once the ending takes the field away, the keyboard would vanish instead of sliding down.
        if game.attempts.count == PlayerGame.maxAttempts - 1 || name == game.challenge.name {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        game.submit(name, animated: !reduceMotion)
        text = ""
    }
}

/// The sentence at the end. A view of its own, or its size would not stop growing with the bar.
private struct EndingText: View {
    let text: String
    @ScaledMetric(relativeTo: .title) private var size = 23.0

    var body: some View {
        // A true line break: ViewThatFits measures on one line a text that may wrap, and would always put the button below.
        Text(text.replacing(" al ", with: "\nal ")).font(.system(size: size, weight: .heavy)).tracking(-0.7)
    }
}
