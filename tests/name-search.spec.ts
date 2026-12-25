import { expect, test } from '@playwright/test'
import cases from './fixtures/name-search.json' with { type: 'json' }
import { matchingName, suggestions } from '../src/name-search'

// The same file is read by the iOS tests, so the two implementations cannot diverge.
for (const { text, found } of cases.suggestions) {
  test(`suggestions: «${text}»`, ({ isMobile }) => {
    test.skip(isMobile, 'La logica non dipende dal dispositivo')
    expect(suggestions(text, cases.names)).toEqual(found)
  })
}

for (const { text, name } of cases.matches) {
  test(`matchingName: «${text}»`, ({ isMobile }) => {
    test.skip(isMobile, 'La logica non dipende dal dispositivo')
    expect(matchingName(text, cases.names) ?? null).toBe(name)
  })
}
