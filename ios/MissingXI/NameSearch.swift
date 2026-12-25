/// Port of `suggestions` in `src/name-search.ts`; the shared cases live in `tests/fixtures/name-search.json`.
@MainActor func suggestions(_ text: String, in names: [String]) -> [String] {
    let query = letters(text)
    guard query.count >= 2 else { return [] }
    let found = names.filter { endings($0).contains { $0.hasPrefix(query) } }
    // A surname written in full comes first, or «david» would show five Davide and not Jonathan David.
    let inFull = { (name: String) in endings(name).contains(query) }
    return Array((found.filter(inFull) + found.filter { !inFull($0) }).prefix(5))
}

/// The name written in full, whatever its capitals, accents and spaces. Port of `matchingName`.
@MainActor func matchingName(_ text: String, in names: [String]) -> String? {
    let query = letters(text)
    return names.first { endings($0).first == query }
}

/// The endings already worked out: doing it again for 2,500 names would slow down every letter typed.
@MainActor private var knownEndings: [String: [String]] = [:]

/// From each word to the end of the name: «RAFAELLEAO» and «LEAO».
@MainActor private func endings(_ name: String) -> [String] {
    if let known = knownEndings[name] { return known }
    let words = name.split { !$0.isLetter }
    let endings = words.indices.map { letters(words[$0...].joined()) }
    knownEndings[name] = endings
    return endings
}
