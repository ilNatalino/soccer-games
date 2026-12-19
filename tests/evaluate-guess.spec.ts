import { expect, test } from '@playwright/test'
import cases from './fixtures/evaluate-guess.json' with { type: 'json' }
import { evaluateGuess } from '../src/wordle'

// The same file is read by the iOS tests, so the two implementations cannot diverge.
for (const { answer, guess, feedback } of cases) {
  test(`evaluateGuess: ${guess} contro ${answer}`, ({ isMobile }) => {
    test.skip(isMobile, 'La logica non dipende dal dispositivo')
    expect(evaluateGuess(answer, guess)).toEqual(feedback)
  })
}
