import SwiftUI

/// The panel of one shirt; it closes itself once the shirt is guessed or revealed.
struct GuessSheet: View {
    let state: GameState
    let player: Challenge.Player
    @Environment(\.dismiss) private var dismiss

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
                GuessView(state: state, player: player)
            }
            .padding()
        }
        // Rest on the keyboard: the spare room goes above the shirt, not between the field and the keys.
        .defaultScrollAnchor(.bottom)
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
    @FocusState private var focused: Bool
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
                // No placeholder on screen, but VoiceOver still names the field.
                TextField("", text: $input)
                    .accessibilityLabel("Il tuo tentativo")
                    .focused($focused)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .keyboardType(.asciiCapable)
                    .submitLabel(.go)
                    .onSubmit { send(player) }
                    .onChange(of: input) {
                        state.edit(player, to: input)
                        input = state.draft(of: player)
                    }
                    .disabled(state.outcome(of: player) != nil)
                    .font(.system(size: 18))
                    .tracking(3.6)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 48)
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
        .onAppear { input = state.draft(of: player); focused = state.outcome(of: player) == nil }
    }

    private func send(_ player: Challenge.Player) {
        guard state.canSubmit(player) else { return }
        Task { await state.submit(player, animated: !reduceMotion) }
        focused = true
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
private struct LetterTile: View {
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

private extension Feedback {
    var color: Color {
        switch self {
        case .correct: Color(hex: "#28644d")
        case .present: Color(hex: "#8a6013")
        case .absent: Color(hex: "#536176")
        }
    }
}
