import { letters } from './letters'

// Accents go first: once decomposed, their marks would split a word.
const words = (name: string) => name.normalize('NFD').replace(/\p{M}/gu, '').split(/\P{L}+/u).map(letters)

export function suggestions(text: string, names: string[]): string[] {
  const query = letters(text)
  if (query.length < 2) return []
  return names
    .filter(name => words(name).some((_, start, all) => all.slice(start).join('').startsWith(query)))
    .slice(0, 5)
}

export function matchingName(text: string, names: string[]): string | undefined {
  const query = letters(text)
  return names.find(name => letters(name) === query)
}
