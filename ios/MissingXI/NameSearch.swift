/// Port of `suggestions` in `src/name-search.ts`; the shared cases live in `tests/fixtures/name-search.json`.
func suggestions(_ text: String, in names: [String]) -> [String] {
    let query = letters(text)
    guard query.count >= 2 else { return [] }
    return Array(names.lazy.filter { name in
        let words = name.split { !$0.isLetter }
        return words.indices.contains { letters(words[$0...].joined()).hasPrefix(query) }
    }.prefix(5))
}

/// The name written in full, whatever its capitals, accents and spaces. Port of `matchingName`.
func matchingName(_ text: String, in names: [String]) -> String? {
    let query = letters(text)
    return names.first { letters($0) == query }
}
