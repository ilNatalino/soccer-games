import SwiftUI

/// The input, the six rows of the selected shirt and the send button.
struct GuessView: View {
    @Bindable var state: GameState
    @FocusState private var focused: Bool
    // The field edits its own text and is rewritten with the normalised draft; a transforming Binding does not redraw it.
    @State private var input = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let player = state.selected.flatMap(state.player) {
            VStack(spacing: 12) {
                VStack(spacing: 6) {
                    ForEach(0..<GameState.maxAttempts, id: \.self) { row in
                        GuessRow(state: state, player: player, row: row)
                    }
                }
                HStack(spacing: 8) {
                    TextField("Il tuo tentativo", text: $input)
                        .focused($focused)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                        .submitLabel(.send)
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
                    Button("Invia") { send(player) }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(hex: "#234e9d"))
                        .disabled(!state.canSubmit(player))
                        .frame(minHeight: 48)
                }
            }
            .id(player.id)
            .onChange(of: state.draft(of: player)) { input = state.draft(of: player) }
            .onAppear { input = state.draft(of: player); focused = state.outcome(of: player) == nil }
            .onChange(of: state.selected) { focused = state.selected.flatMap(state.player).map { state.outcome(of: $0) == nil } ?? false }
        } else {
            Text("Seleziona la maglia sul campo e scrivi il nome. Ogni lettera è un indizio.")
                .frame(maxWidth: .infinity, alignment: .leading)
        }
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
            .font(.system(size: 18, weight: .bold))
            .foregroundStyle(shown == nil ? Color.ink : .white)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(shown.map(\.color) ?? .white, in: .rect(cornerRadius: 4))
            .overlay { RoundedRectangle(cornerRadius: 4).stroke(shown?.color ?? Color(hex: "#d0d8e1")) }
            .overlay(alignment: .bottomTrailing) {
                if let shown { Text(shown.symbol).font(.system(size: 12)).foregroundStyle(.white).padding(.trailing, 4) }
            }
            .offset(y: lifted ? -2 : 0)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(feedback.map { "\(letter ?? ""): \($0.label)" } ?? letter ?? "Casella vuota")
            .task(id: revealing) {
                guard revealing else { return }
                try? await Task.sleep(for: .seconds(delay))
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
