import SwiftUI

/// The panel of one shirt; it closes itself once the shirt is guessed or revealed.
struct GuessSheet: View {
    let state: GameState
    let player: Challenge.Player
    // A shirt already closed when the panel opens gets no keyboard and a locked field; one closing under the keyboard keeps both.
    @State private var closedOnOpen: Bool
    // The keyboard's height, kept from the panels that raise it, so a closed shirt rests where the keys would be.
    @AppStorage("missing-xi:altezza-tastiera") private var keyboardHeight = 0.0
    // The panel's own bottom inset, the home indicator's, which the keyboard covers when it is up.
    @State private var bottomInset = 0.0
    @Environment(\.dismiss) private var dismiss

    init(state: GameState, player: Challenge.Player) {
        self.state = state
        self.player = player
        _closedOnOpen = State(initialValue: state.outcome(of: player) != nil)
    }

    private var role: String { state.challenge.lines.first { $0.players.contains { $0.id == player.id } }?.role ?? "" }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    ShirtView(jersey: player.jersey, shirt: state.challenge.shirt, goalkeeper: role == "portiere")
                        .scaleEffect(1.6)
                        .frame(width: 52 * 1.6, height: 48 * 1.6)
                    Text(role.capitalized).font(.title3.bold())
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Maglia \(player.jersey), \(role)")
                .accessibilityAddTraits(.isHeader)
                GuessView(state: state, player: player, locked: closedOnOpen)
            }
            .padding()
        }
        // Rest on the keyboard: the spare room goes above the shirt, not between the field and the keys.
        // A closed shirt gets no keyboard but keeps its room, so it sits where it did while played; at the top before any keyboard was seen.
        .defaultScrollAnchor(closedOnOpen && keyboardHeight == 0 ? .top : .bottom)
        .safeAreaPadding(.bottom, closedOnOpen ? max(0, keyboardHeight - bottomInset) : 0)
        .onGeometryChange(for: Double.self) { $0.safeAreaInsets.bottom } action: { bottomInset = $0 }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { note in
            if let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect { keyboardHeight = frame.height }
        }
        // Pinned to the panel's corner, not to the content resting on the keyboard.
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 30))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.muted)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Chiudi")
            .padding()
        }
        .background(Color.page)
        .foregroundStyle(Color.ink)
        .presentationDragIndicator(.visible)
        .onChange(of: state.visibleOutcome(of: player)) { _, outcome in
            guard outcome != nil else { return }
            // A beat to see the last row before the name lands on the pitch.
            Task { try? await Task.sleep(for: .seconds(0.6)); dismiss() }
        }
    }
}

/// The input, the six rows of a shirt and the send button.
struct GuessView: View {
    @Bindable var state: GameState
    let player: Challenge.Player
    let locked: Bool
    // The field edits its own text and is rewritten with the normalised draft; a transforming Binding does not redraw it.
    @State private var input = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 6) {
                ForEach(0..<GameState.maxAttempts, id: \.self) { row in
                    GuessRow(state: state, player: player, row: row)
                }
            }
            HStack(spacing: 8) {
                GuessField(text: $input) { field in
                    field.autocapitalizationType = .allCharacters
                    field.keyboardType = .asciiCapable
                    field.returnKeyType = .go
                    field.defaultTextAttributes = [.font: UIFont.systemFont(ofSize: 18), .kern: 3.6, .foregroundColor: UIColor(Color.ink)]
                    // No placeholder on screen, but VoiceOver still names the field.
                    field.accessibilityLabel = "Il tuo tentativo"
                } onSubmit: { send(player) }
                    .onChange(of: input) {
                        state.edit(player, to: input)
                        input = state.draft(of: player)
                    }
                    .disabled(locked)
                    .padding(.horizontal, 12)
                    // A UIKit field hugs its text; stretch it like the SwiftUI one did.
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(.white, in: .rect(cornerRadius: 4))
                    .overlay { RoundedRectangle(cornerRadius: 4).stroke(Color(hex: "#8898ac")) }
                // A square the field's height.
                Button { send(player) } label: {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(state.canSubmit(player) ? Color(hex: "#234e9d") : Color.muted.opacity(0.35), in: .rect(cornerRadius: 4))
                }
                .disabled(!state.canSubmit(player))
                .accessibilityLabel("Invia")
            }
        }
        .onChange(of: state.draft(of: player)) { input = state.draft(of: player) }
        .onAppear { input = state.draft(of: player) }
    }

    private func send(_ player: Challenge.Player) {
        guard state.canSubmit(player) else { return }
        // Only a right name unlocks trophies, or the last shirt, which can raise the streak's record even when wrong.
        let unlocks = state.draft(of: player) == state.answer(player) || state.remaining == 1
        Task {
            // They show once its letters have turned.
            let before = unlocks ? Trophies.current : nil
            await state.submit(player, animated: !reduceMotion)
            if let before { TrophyPopup.shared.show(Trophies.current.new(since: before)) }
        }
    }
}

/// A UIKit field: SwiftUI's ends the editing on Return, so the keyboard dropped and came back after every guess.
struct GuessField: UIViewRepresentable {
    @Binding var text: String
    var editing: Binding<Bool> = .constant(false)
    /// What each game's field has of its own.
    let setUp: (KeepFocusField) -> Void
    let onSubmit: () -> Void

    func makeUIView(context: Context) -> KeepFocusField {
        let field = KeepFocusField()
        field.delegate = context.coordinator
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed), for: .editingChanged)
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        // SwiftUI sets the control's isEnabled from .disabled only later, so read it here for the first focus.
        field.focusOnShow = context.environment.isEnabled
        setUp(field)
        return field
    }

    func updateUIView(_ field: KeepFocusField, context: Context) {
        context.coordinator.parent = self
        if field.text != text { field.text = text }
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: GuessField
        init(parent: GuessField) { self.parent = parent }

        @objc func changed(_ field: UITextField) { parent.text = field.text ?? "" }

        func textFieldDidBeginEditing(_ field: UITextField) { parent.editing.wrappedValue = true }
        func textFieldDidEndEditing(_ field: UITextField) { parent.editing.wrappedValue = false }

        // Send but keep editing, so the keyboard stays up.
        func textFieldShouldReturn(_ field: UITextField) -> Bool {
            parent.onSubmit()
            return false
        }
    }

    /// Takes the keyboard as soon as the panel shows it, unless the shirt was already closed.
    final class KeepFocusField: UITextField {
        var focusOnShow = true

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil, focusOnShow { becomeFirstResponder() }
        }
    }
}

private struct GuessRow: View {
    let state: GameState
    let player: Challenge.Player
    let row: Int

    var body: some View {
        let tries = state.attempts(of: player)
        let text = Array(row < tries.count ? tries[row] : row == tries.count ? state.draft(of: player) : "")
        let feedback = row < tries.count ? evaluateGuess(answer: state.answer(player), guess: tries[row]) : []
        let revealing = state.revealing == player.id && row == tries.count - 1
        // The position of each letter cell in the answer; spaces get nil.
        let positions = player.grid.reduce(into: (cells: [Int?](), next: 0)) { result, character in
            result.cells.append(character == " " ? nil : result.next)
            if character != " " { result.next += 1 }
        }.cells
        HStack(spacing: 3) {
            ForEach(Array(positions.enumerated()), id: \.offset) { _, cell in
                if let position = cell {
                    LetterTile(
                        letter: position < text.count ? String(text[position]) : nil,
                        feedback: position < feedback.count ? feedback[position] : nil,
                        delay: Double(position) * GameState.stagger(letters: state.answer(player).count) / 1000,
                        revealing: revealing)
                } else {
                    Color.clear.frame(width: 6).accessibilityElement().accessibilityLabel("Spazio")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Tentativo \(row + 1)")
    }
}

/// One cell; while its row reveals it stays blank until its turn, then takes the colour and lifts 2 pt.
struct LetterTile: View {
    let letter: String?
    let feedback: Feedback?
    let delay: Double
    let revealing: Bool
    @State private var flipped = false
    @State private var lifted = false

    private var shown: Feedback? { revealing && !flipped ? nil : feedback }

    var body: some View {
        Text(letter ?? "")
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(shown == nil ? Color.ink : .white)
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(shown.map(\.color) ?? .white, in: .rect(cornerRadius: 4))
            .overlay { RoundedRectangle(cornerRadius: 4).stroke(shown?.color ?? Color(hex: "#d0d8e1")) }
            .overlay(alignment: .bottomTrailing) {
                if let shown { Text(shown.symbol).font(.system(size: 12)).foregroundStyle(.white).padding(.trailing, 4) }
            }
            .offset(y: lifted ? -2 : 0)
            // A tap per flip, heavier on the right letters like the ding.
            .sensoryFeedback(trigger: flipped) { _, now in now ? .impact(weight: feedback == .correct ? .heavy : .light) : nil }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(feedback.map { "\(letter ?? ""): \($0.label)" } ?? letter ?? "Casella vuota")
            .task(id: revealing) {
                guard revealing else { return }
                try? await Task.sleep(for: .seconds(delay))
                // Cut short, as when the sheet closes, the tiles still to come neither flip nor buzz all at once.
                guard !Task.isCancelled else { return }
                flipped = true
                withAnimation(.easeOut(duration: 0.065)) { lifted = true }
                try? await Task.sleep(for: .seconds(0.065))
                withAnimation(.easeOut(duration: 0.065)) { lifted = false }
            }
    }
}

extension Feedback {
    var color: Color {
        switch self {
        case .correct: Color(hex: "#28644d")
        case .present: Color(hex: "#8a6013")
        case .absent: Color(hex: "#536176")
        }
    }
}
