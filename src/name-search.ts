import { letters } from './letters'

// Accents go first: once decomposed, their marks would split a word.
const words = (name: string) => name.normalize('NFD').replace(/\p{M}/gu, '').split(/\P{L}+/u).map(letters)

// From each word to the end of the name: «RAFAELLEAO» and «LEAO».
const endings = (name: string) => words(name).map((_, start, all) => all.slice(start).join(''))

export function suggestions(text: string, names: string[]): string[] {
  const query = letters(text)
  if (query.length < 2) return []
  const found = names.filter(name => endings(name).some(ending => ending.startsWith(query)))
  // A surname written in full comes first, or «david» would show five Davide and not Jonathan David.
  const inFull = (name: string) => endings(name).includes(query)
  return [...found.filter(inFull), ...found.filter(name => !inFull(name))].slice(0, 5)
}

export function matchingName(text: string, names: string[]): string | undefined {
  const query = letters(text)
  return names.find(name => letters(name) === query)
}
