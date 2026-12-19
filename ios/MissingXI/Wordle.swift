import Foundation

enum Feedback: String, Codable {
    case correct, present, absent

    var label: String {
        switch self {
        case .correct: "posizione corretta"
        case .present: "presente altrove"
        case .absent: "assente"
        }
    }

    var symbol: String {
        switch self {
        case .correct: "✓"
        case .present: "↔"
        case .absent: "×"
        }
    }
}

/// Port of `evaluateGuess` in `src/wordle.ts`; the shared cases live in `tests/fixtures/evaluate-guess.json`.
func evaluateGuess(answer: String, guess: String) -> [Feedback] {
    let answer = Array(answer), guess = Array(guess)
    var remaining: [Character: Int] = [:]
    var feedback = guess.indices.map { index -> Feedback in
        if index < answer.count, guess[index] == answer[index] { return .correct }
        if index < answer.count { remaining[answer[index], default: 0] += 1 }
        return .absent
    }
    for index in guess.indices where feedback[index] != .correct {
        guard let count = remaining[guess[index]], count > 0 else { continue }
        remaining[guess[index]] = count - 1
        feedback[index] = .present
    }
    return feedback
}

/// Port of `letters` in `src/challenge.ts`: uppercase A–Z only, accents dropped.
func letters(_ text: String) -> String {
    String(String.UnicodeScalarView(text.decomposedStringWithCanonicalMapping.uppercased().unicodeScalars.filter { ("A"..."Z").contains($0) }))
}
