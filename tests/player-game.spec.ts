import { expect, test, type Locator, type Page } from '@playwright/test'

const retegui = {
  player_id: '554903',
  name: 'Mateo Retegui',
  season: '2024-25',
  role: 'attaccante',
  appearances: 36,
  // Not the 32 of the jersey, which has to stay hidden.
  starts: 34,
  goals: 25,
  penalties_scored: 4,
  assists: 8,
  yellow_cards: 2,
  red_cards: 0,
  bonus: 82,
  bonus_per_game: 2.28,
  foot: 'destro',
  age: 25,
  birth_year: 1999,
  nationality: 'Italia',
  jersey: '32',
  team: { team_id: '105', name: 'Atalanta' },
}
const oneOfEach = {
  ...retegui,
  player_id: '270001',
  name: 'Domen Črnigoj',
  role: 'centrocampista',
  appearances: 25,
  starts: 1,
  goals: 1,
  penalties_scored: 0,
  assists: 1,
  yellow_cards: 1,
  red_cards: 1,
  bonus: 2.5,
  bonus_per_game: 0.1,
  nationality: 'Bosnia ed Erzegovina',
  jersey: '33',
  team: { team_id: 'senza-colori', name: 'Venezia' },
}
const files = {
  calendar: { '2026-11-20': 'sparita', '2026-11-21': 'oneOfEach', '2026-11-22': 'retegui' },
  challenges: { oneOfEach, retegui },
  names: [
    'Ademola Lookman', 'Domen Črnigoj', 'Marcus Thuram', 'Mario Pašalić', 'Marko Arnautović',
    'Mateo Retegui', 'Matías Soulé', 'Mattia Zaccagni', 'Moise Kean', 'Rafael Leão',
  ],
}
const wrong = ['Moise Kean', 'Ademola Lookman', 'Marcus Thuram', 'Rafael Leão', 'Matías Soulé', 'Mattia Zaccagni']
const clues = ['Piede', 'Età', 'Nazionalità', 'Numero di maglia', 'Squadra']
const values = ['destro', '25 anni (1999)', 'Italia', '32', 'Atalanta']
const saveKey = 'giocatore:554903:2024-25:v1'

test.use({ timezoneId: 'America/New_York' })

test.beforeEach(async ({ context }) => {
  for (const [name, content] of Object.entries(files)) {
    await context.route(url => url.pathname === `/src/players/${name}.json`, route => route.fulfill({
      contentType: 'text/javascript',
      body: `export default ${JSON.stringify(content)}`,
    }))
  }
})

async function open(page: Page, address = '/identikit/') {
  await page.clock.setFixedTime(new Date('2026-11-22T12:00:00Z'))
  await page.goto(address)
}

async function resume(page: Page, saved: string) {
  await open(page)
  await page.evaluate(([key, value]) => localStorage.setItem(key!, value!), [saveKey, saved])
  await page.reload()
}

async function guess(page: Page, ...names: string[]) {
  for (const name of names) {
    await field(page).fill(name)
    await button(page, 'Invia').click()
  }
}

// The real module, except that each sound is written down instead of played.
async function noteSounds(page: Page) {
  await page.route(url => url.pathname === '/src/sound.ts' && !url.searchParams.has('original'), route => route.fulfill({
    contentType: 'text/javascript',
    body: `
      export * from '/src/sound.ts?original'
      window.sounds = []
      const note = name => (...input) => { window.sounds.push([name, ...input]) }
      export const flips = note('flips')
      export const cheer = note('cheer')
      export const groan = note('groan')
      export const finalWhistle = note('finalWhistle')
    `,
  }))
  return () => page.evaluate(() => (window as unknown as { sounds: unknown[] }).sounds)
}

const field = (page: Page) => page.getByRole('combobox', { name: 'Chi è?' })
const button = (page: Page, name: string) => page.getByRole('button', { name, exact: true })
const suggested = (page: Page) => page.getByRole('option')
const highlighted = (page: Page) => page.getByRole('option', { selected: true })
const attempt = (page: Page, number: number) => page.getByText(`Tentativo ${number} di 6`, { exact: true })
const clueRows = (page: Page) => page.getByRole('list', { name: 'Indizi' }).getByRole('listitem')
const clueTexts = (discovered: number) => clues.map((clue, index) => `${clue} ${index < discovered ? values[index] : '?'}`)
const triedNames = (page: Page) => page.getByRole('list', { name: 'Nomi già provati' }).getByRole('listitem')
const turningClues = (page: Page) => clueRows(page).evaluateAll(rows => rows.flatMap(row =>
  Array.from(row.children, child => getComputedStyle(child))
    .filter(style => style.animationName !== 'none')
    .map(style => ({ clue: row.firstElementChild!.textContent, seconds: parseFloat(style.animationDuration) }))))
const playerCard = (page: Page) => page.getByRole('img', { name: /, stagione 2024-25\./ })
const fitsTheScreen = (page: Page) => page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)

test('mostra la regola, la figurina e i cinque indizi coperti', async ({ page, isMobile }) => {
  await open(page)
  await expect(page).toHaveTitle('Identikit')
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Identikit')
  await expect(page.getByText('Indovina il calciatore dai numeri della sua stagione. A ogni errore arriva un indizio.', { exact: true })).toBeVisible()

  const list = page.getByRole('list', { name: 'Indizi' })
  await expect(list.getByRole('listitem')).toHaveText(clues.map(clue => `${clue} ?`), { useInnerText: true })
  for (const [index, clue] of clues.entries()) {
    await expect(list.getByRole('img').nth(index)).toHaveAccessibleName(`${clue}: da scoprire`)
  }
  expect(await page.getByRole('main').innerHTML()).not.toMatch(/Retegui|destro|25 anni|1999|Italia|32|Atalanta/)

  const card = (await playerCard(page).boundingBox())!
  const { x, y } = (await list.boundingBox())!
  if (isMobile) expect(y).toBeGreaterThan(card.y + card.height)
  else expect(x).toBeGreaterThan(card.x + card.width)
})

test('la figurina ha la virgola nei mezzi punti e i rigori segnati solo se ce ne sono', async ({ page }) => {
  await open(page)
  const card = playerCard(page)
  await expect(card).toHaveText('? Attaccante Stagione 2024-25 36 presenze 25 gol 4 su rigore 8 assist 2 gialli 0 rossi 34 da titolare Bonus e malus +82 · 2,28 a partita', { useInnerText: true })
  await expect(card.locator('.shirt')).toHaveCSS('background-color', 'rgb(83, 97, 118)')

  await open(page, '/identikit/?giorno=2026-11-21')
  await expect(card).toHaveText('? Centrocampista Stagione 2024-25 25 presenze 1 gol 1 assist 1 gialli 1 rossi 1 da titolare Bonus e malus +2,5 · 0,1 a partita', { useInnerText: true })
})

test('un lettore di schermo sente la figurina in una frase, con i singolari giusti', async ({ page }) => {
  await open(page)
  await expect(playerCard(page)).toHaveAccessibleName('Attaccante, stagione 2024-25. 36 presenze, 25 gol di cui 4 su rigore, 8 assist, 2 gialli, 0 rossi, 34 partite da titolare. Bonus e malus: più 82, 2,28 a partita.')

  await open(page, '/identikit/?giorno=2026-11-21')
  await expect(playerCard(page)).toHaveAccessibleName('Centrocampista, stagione 2024-25. 25 presenze, 1 gol, 1 assist, 1 giallo, 1 rosso, 1 partita da titolare. Bonus e malus: più 2,5, 0,1 a partita.')
})

test('la figurina scoperta ha il nome, il numero e i colori della squadra', async ({ page }) => {
  await open(page)
  await guess(page, retegui.name)
  const card = playerCard(page)
  const shirt = card.locator('.shirt')
  await expect(card).toContainText('32 Mateo Retegui Stagione 2024-25 36 presenze', { useInnerText: true })
  await expect(card).toHaveAccessibleName(/^Mateo Retegui, stagione 2024-25\. 36 presenze, /)
  await expect(shirt).toHaveCSS('background-color', 'rgb(17, 87, 191)')
  await expect(shirt).toHaveAttribute('data-pattern', 'stripes')

  await open(page, '/identikit/?giorno=2026-11-21')
  await guess(page, oneOfEach.name)
  await expect(shirt).toHaveText('33')
  await expect(shirt).toHaveCSS('background-color', 'rgb(83, 97, 118)')
})

test('i suggerimenti compaiono dalla seconda lettera e toccandone uno il nome va nel campo', async ({ page, isMobile }) => {
  await open(page)
  await expect(field(page)).not.toBeFocused()
  await expect(button(page, 'Invia')).toBeDisabled()

  await field(page).pressSequentially('m')
  await expect(suggested(page)).toHaveCount(0)
  await field(page).pressSequentially('a')
  await expect(suggested(page)).toHaveText(['Marcus Thuram', 'Mario Pašalić', 'Marko Arnautović', 'Mateo Retegui', 'Matías Soulé'])
  await expect(button(page, 'Invia')).toBeDisabled()

  const last = suggested(page).last()
  if (isMobile) await last.tap()
  else await last.click()
  await expect(field(page)).toHaveValue('Matías Soulé')
  await expect(suggested(page)).toHaveCount(0)
  await expect(button(page, 'Invia')).toBeEnabled()
  await expect(attempt(page, 1)).toBeVisible()

  // The list comes back when the text changes, and leaves with the focus.
  await field(page).press('Backspace')
  await expect(suggested(page)).toHaveText(['Matías Soulé'])
  await expect(button(page, 'Invia')).toBeDisabled()
  await field(page).blur()
  await expect(suggested(page)).toHaveCount(0)
  await expect(field(page)).toHaveValue('Matías Soul')
})

test('i suggerimenti si scorrono in cerchio con le frecce, si scelgono con invio e si chiudono con esc', async ({ page }) => {
  await open(page)
  await expect(field(page)).toHaveAttribute('aria-expanded', 'false')
  await field(page).pressSequentially('ma')
  await expect(field(page)).toHaveAttribute('aria-expanded', 'true')
  await expect(highlighted(page)).toHaveCount(0)
  for (const [key, name] of [
    ['ArrowUp', 'Matías Soulé'], ['ArrowDown', 'Marcus Thuram'], ['ArrowDown', 'Mario Pašalić'],
    ['ArrowUp', 'Marcus Thuram'], ['ArrowUp', 'Matías Soulé'],
  ] as const) {
    await field(page).press(key)
    await expect(highlighted(page)).toHaveText(name)
    await expect(field(page)).toHaveAttribute('aria-activedescendant', (await highlighted(page).getAttribute('id'))!)
  }
  await field(page).press('Enter')
  await expect(field(page)).toHaveValue('Matías Soulé')
  await expect(field(page)).toHaveAttribute('aria-expanded', 'false')
  await expect(field(page)).not.toHaveAttribute('aria-activedescendant')
  await expect(attempt(page, 1)).toBeVisible()

  await field(page).fill('ma')
  await field(page).press('ArrowDown')
  await field(page).press('Escape')
  await expect(suggested(page)).toHaveCount(0)
  await field(page).press('Enter')
  await expect(field(page)).toHaveValue('ma')
  await expect(attempt(page, 1)).toBeVisible()
})

test('l’elenco chiuso si riapre con la freccia giù e tornando nel campo, non dopo Invia', async ({ page }) => {
  await open(page)
  await field(page).pressSequentially('ma')
  for (const [close, reopen] of [['Escape', 'ArrowDown'], ['Tab', 'Shift+Tab']] as const) {
    await page.keyboard.press('ArrowDown')
    await expect(highlighted(page)).toHaveText('Marcus Thuram')
    await page.keyboard.press(close)
    await expect(suggested(page)).toHaveCount(0)
    await page.keyboard.press(reopen)
    await expect(suggested(page)).toHaveCount(5)
    await expect(highlighted(page)).toHaveCount(0)
  }

  await field(page).fill('moise kean')
  await page.keyboard.press('Tab')
  await page.keyboard.press('Enter')
  await expect(attempt(page, 2)).toBeVisible()
  await expect(field(page)).toBeFocused()
  await expect(suggested(page)).toHaveCount(0)
})

test('invio manda un nome intero, completa l’unico suggerimento e altrimenti non fa niente', async ({ page }) => {
  await open(page)
  for (const text of ['m', 'ma', 'xyz']) {
    await field(page).fill(text)
    await field(page).press('Enter')
    await expect(field(page)).toHaveValue(text)
  }
  await field(page).fill('kea')
  await field(page).press('Enter')
  await expect(field(page)).toHaveValue('Moise Kean')
  await expect(attempt(page, 1)).toBeVisible()
  await field(page).press('Enter')
  await expect(triedNames(page)).toHaveText(['× Moise Kean'])

  await field(page).fill(' rafael  leao ')
  await field(page).press('Enter')
  await expect(triedNames(page)).toHaveText(['× Moise Kean', '× Rafael Leão'])
  await expect(attempt(page, 3)).toBeVisible()
})

test('si gioca con la sola tastiera, e da Invia si torna al campo', async ({ page }) => {
  await open(page)
  await field(page).focus()
  await page.keyboard.type('moise kean')
  await page.keyboard.press('Tab')
  await expect(button(page, 'Invia')).toBeFocused()
  await page.keyboard.press('Enter')
  await expect(field(page)).toBeFocused()
  await page.keyboard.press('Tab')
  await expect(button(page, 'Passa')).toBeFocused()
  await page.keyboard.press('Enter')
  await expect(attempt(page, 3)).toBeVisible()
  await expect(button(page, 'Passa')).toBeFocused()
  await page.keyboard.press('Shift+Tab')
  await page.keyboard.type('retegui')
  await page.keyboard.press('Enter')
  await page.keyboard.press('Enter')
  await expect(page.getByRole('heading', { name: 'Occhio da osservatore' })).toBeFocused()
})

test('ogni errore aggiunge il nome ai già provati e scopre un indizio, sempre nello stesso ordine', async ({ page }) => {
  await open(page)
  await expect(page.getByRole('list', { name: 'Nomi già provati' })).toHaveCount(0)
  for (const [index, name] of wrong.slice(0, 5).entries()) {
    await expect(attempt(page, index + 1)).toBeVisible()
    await guess(page, name)
    await expect(clueRows(page)).toHaveText(clueTexts(index + 1), { useInnerText: true })
    await expect(triedNames(page)).toHaveText(wrong.slice(0, index + 1).map(tried => `× ${tried}`))
    await expect(field(page)).toHaveValue('')
    await expect(field(page)).toBeFocused()
  }
  await expect(playerCard(page)).toHaveAccessibleName(/^Attaccante, /)
})

test('un nome già provato non si ripropone, lascia il posto a un altro e non si può inviare', async ({ page }) => {
  await open(page)
  await guess(page, 'Marcus Thuram')
  await field(page).fill('ma')
  await expect(suggested(page)).toHaveText(['Mario Pašalić', 'Marko Arnautović', 'Mateo Retegui', 'Matías Soulé', 'Mattia Zaccagni'])
  await field(page).fill('marcus thuram')
  await expect(suggested(page)).toHaveCount(0)
  await expect(button(page, 'Invia')).toBeDisabled()
  await field(page).press('Enter')
  await expect(attempt(page, 2)).toBeVisible()
})

for (const [errors, title, sentence, sound] of [
  [0, 'Al primo colpo!', 'Ti sono bastati i numeri.', ['finalWhistle', true]],
  [1, 'Occhio da osservatore', 'Indovinato al 2° tentativo.', ['cheer']],
  [2, 'Occhio da osservatore', 'Indovinato al 3° tentativo.', ['cheer']],
  [3, 'Ci sei arrivato', 'Indovinato al 4° tentativo.', ['cheer']],
  [4, 'Ci sei arrivato', 'Indovinato al 5° tentativo.', ['cheer']],
  [5, 'Ci sei arrivato', 'Indovinato al 6° tentativo.', ['cheer']],
] as const) {
  test(`indovinato al ${errors + 1}° tentativo: «${title}»`, async ({ page }) => {
    const sounds = await noteSounds(page)
    await open(page)
    await guess(page, ...wrong.slice(0, errors), retegui.name)

    const heading = page.getByRole('heading', { name: title, exact: true })
    await expect(heading).toBeFocused()
    await expect(heading).toHaveAccessibleDescription(sentence)
    await expect(page.getByText(sentence, { exact: true })).toBeVisible()
    await expect(playerCard(page)).toHaveAccessibleName(/^Mateo Retegui, /)
    await expect(clueRows(page)).toHaveText(clueTexts(5), { useInnerText: true })
    await expect(triedNames(page)).toHaveCount(errors)
    await expect(page.getByRole('main').locator('input, button')).toHaveCount(0)
    expect(await sounds()).toEqual([...Array<unknown>(errors).fill(['flips', ['absent'], 0]), sound])
  })
}

test('al sesto errore la sfida finisce e il nome viene rivelato', async ({ page }) => {
  const sounds = await noteSounds(page)
  await open(page)
  await guess(page, ...wrong)
  const heading = page.getByRole('heading', { name: 'Ti è sfuggito', exact: true })
  await expect(heading).toBeFocused()
  await expect(heading).toHaveAccessibleDescription('Era Mateo Retegui.')
  await expect(playerCard(page)).toHaveAccessibleName(/^Mateo Retegui, /)
  await expect(clueRows(page)).toHaveText(clueTexts(5), { useInnerText: true })
  await expect(triedNames(page)).toHaveText(wrong.map(name => `× ${name}`))
  expect(await sounds()).toEqual([...Array<unknown>(5).fill(['flips', ['absent'], 0]), ['groan']])
})

test('Passa scopre gli indizi senza aggiungere nomi, e all’ultimo tentativo Mostra il nome chiude la sfida', async ({ page }) => {
  const sounds = await noteSounds(page)
  await open(page)
  await field(page).fill('ma')
  for (const number of [1, 2, 3, 4, 5]) {
    await expect(attempt(page, number)).toBeVisible()
    await button(page, 'Passa').click()
    await expect(clueRows(page)).toHaveText(clueTexts(number), { useInnerText: true })
    await expect(field(page)).toHaveValue('')
    await expect(suggested(page)).toHaveCount(0)
  }
  await expect(attempt(page, 6)).toBeVisible()
  await expect(button(page, 'Passa')).toHaveCount(0)
  await button(page, 'Mostra il nome').click()
  await expect(page.getByRole('heading', { name: 'Ti è sfuggito' })).toBeFocused()
  await expect(page.getByText('Era Mateo Retegui.', { exact: true })).toBeVisible()
  await expect(page.getByRole('list', { name: 'Nomi già provati' })).toHaveCount(0)
  expect(await sounds()).toEqual([...Array<unknown>(5).fill(['flips', ['absent'], 0]), ['groan']])
})

test('una sfida iniziata riprende da dove era rimasta, in silenzio', async ({ page }) => {
  const sounds = await noteSounds(page)
  await open(page)
  await guess(page, 'Moise Kean')
  await button(page, 'Passa').click()
  await expect(attempt(page, 3)).toBeVisible()
  expect(await page.evaluate(key => localStorage.getItem(key), saveKey)).toBe('{"attempts":["Moise Kean",null],"guessed":false}')

  await page.reload()
  await expect(attempt(page, 3)).toBeVisible()
  await expect(clueRows(page)).toHaveText(clueTexts(2), { useInnerText: true })
  await expect(triedNames(page)).toHaveText(['× Moise Kean'])
  await expect(field(page)).not.toBeFocused()
  expect(await turningClues(page)).toEqual([])
  expect(await sounds()).toEqual([])
})

test('una sfida conclusa resta conclusa e si riapre in silenzio', async ({ page }) => {
  const sounds = await noteSounds(page)
  await open(page)
  await guess(page, 'Moise Kean', retegui.name)
  await page.reload()

  const heading = page.getByRole('heading', { name: 'Occhio da osservatore' })
  await expect(heading).toBeVisible()
  await expect(heading).not.toBeFocused()
  await expect(page.getByText('Indovinato al 2° tentativo.', { exact: true })).toBeVisible()
  await expect(playerCard(page)).toHaveAccessibleName(/^Mateo Retegui, /)
  await expect(clueRows(page)).toHaveText(clueTexts(5), { useInnerText: true })
  await expect(triedNames(page)).toHaveText(['× Moise Kean'])
  await expect(field(page)).toHaveCount(0)
  expect(await turningClues(page)).toEqual([])
  expect(await sounds()).toEqual([])
})

test('due schede aperte sulla stessa sfida non perdono tentativi', async ({ context, page }) => {
  const other = await context.newPage()
  await open(page)
  await open(other)
  await guess(page, 'Moise Kean')
  await guess(other, 'Ademola Lookman')
  await expect(triedNames(other)).toHaveText(['× Moise Kean', '× Ademola Lookman'])
  await expect(clueRows(other)).toHaveText(clueTexts(2), { useInnerText: true })

  // Already tried in the other tab: it shows up, and costs nothing.
  await guess(page, 'Ademola Lookman')
  await expect(triedNames(page)).toHaveText(['× Moise Kean', '× Ademola Lookman'])
  await expect(attempt(page, 3)).toBeVisible()

  await guess(page, retegui.name)
  await guess(other, 'Marcus Thuram')
  await expect(other.getByRole('heading', { name: 'Occhio da osservatore' })).toBeFocused()
  await expect(other.getByText('Indovinato al 3° tentativo.', { exact: true })).toBeVisible()
  await expect(triedNames(other)).toHaveCount(2)
})

test('un Passa su una scheda rimasta indietro mostra gli indizi scoperti nell’altra e non costa niente', async ({ context, page }) => {
  const other = await context.newPage()
  await open(page)
  await open(other)
  for (const number of [1, 2, 3, 4, 5]) {
    await expect(attempt(page, number)).toBeVisible()
    await button(page, 'Passa').click()
  }
  await expect(attempt(page, 6)).toBeVisible()

  await button(other, 'Passa').click()
  await expect(clueRows(other)).toHaveText(clueTexts(5), { useInnerText: true })
  await expect(attempt(other, 6)).toBeVisible()
  await button(other, 'Mostra il nome').click()
  await expect(other.getByRole('heading', { name: 'Ti è sfuggito' })).toBeFocused()
})

test('se dopo una vittoria il nome viene corretto nei dati, la sfida resta vinta', async ({ page }) => {
  await resume(page, '{"attempts":["Moise Kean","Matteo Reteguì"],"guessed":true}')
  await expect(page.getByRole('heading', { name: 'Occhio da osservatore' })).toBeVisible()
  await expect(page.getByText('Indovinato al 2° tentativo.', { exact: true })).toBeVisible()
  await expect(playerCard(page)).toHaveAccessibleName(/^Mateo Retegui, /)
  await expect(triedNames(page)).toHaveText(['× Moise Kean'])
})

test('un nome provato che non è più nell’elenco si legge ancora e la sfida riprende', async ({ page }) => {
  await resume(page, '{"attempts":["Paulo Dybala"],"guessed":false}')
  await expect(triedNames(page)).toHaveText(['× Paulo Dybala'])
  await expect(clueRows(page)).toHaveText(clueTexts(1), { useInnerText: true })
  await guess(page, 'Moise Kean')
  await expect(triedNames(page)).toHaveText(['× Paulo Dybala', '× Moise Kean'])
  await expect(attempt(page, 3)).toBeVisible()
})

test('un salvataggio rotto si ignora e la sfida comincia da capo', async ({ page }) => {
  for (const saved of [
    'Moise Kean',
    'null',
    '[]',
    '{"attempts":["Moise Kean"]}',
    '{"attempts":"Moise Kean","guessed":false}',
    '{"attempts":["Moise Kean",7],"guessed":false}',
    '{"attempts":["Moise Kean"],"guessed":"no"}',
    '{"attempts":[],"guessed":true}',
    '{"attempts":[null,null,null,null,null,null,null],"guessed":false}',
  ]) {
    await resume(page, saved)
    await expect(attempt(page, 1), saved).toBeVisible()
    await expect(clueRows(page)).toHaveText(clueTexts(0), { useInnerText: true })
  }
  await guess(page, 'Moise Kean')
  await expect(attempt(page, 2)).toBeVisible()
  await page.reload()
  await expect(attempt(page, 2)).toBeVisible()
})

test('un browser che non permette di salvare non ferma il gioco', async ({ page }) => {
  await page.addInitScript(() => Object.defineProperty(window, 'localStorage', {
    get() { throw new DOMException('Denied', 'SecurityError') },
  }))
  await open(page)
  await guess(page, 'Moise Kean', retegui.name)
  await expect(page.getByText('Indovinato al 2° tentativo.', { exact: true })).toBeVisible()
})

test('se lo spazio per salvare finisce a metà sfida, i tentativi non tornano indietro', async ({ page }) => {
  await open(page)
  await guess(page, 'Moise Kean')
  await expect(attempt(page, 2)).toBeVisible()
  await page.evaluate(() => {
    Storage.prototype.setItem = () => { throw new DOMException('Full', 'QuotaExceededError') }
  })
  await guess(page, 'Ademola Lookman', 'Marcus Thuram')
  await expect(triedNames(page)).toHaveText(['× Moise Kean', '× Ademola Lookman', '× Marcus Thuram'])
  await expect(attempt(page, 4)).toBeVisible()
})

test('a mezzanotte il testo che si sta scrivendo non finisce nella sfida nuova', async ({ page }) => {
  await page.clock.install({ time: new Date('2026-11-21T22:59:50Z') })
  await page.clock.pauseAt(new Date('2026-11-21T22:59:59Z'))
  await page.goto('/identikit/')
  await guess(page, 'Moise Kean')
  await field(page).fill('ma')
  await expect(suggested(page)).toHaveCount(5)

  await page.clock.runFor(1000)
  await expect(playerCard(page)).toHaveAccessibleName(/^Attaccante, /)
  await expect(field(page)).toHaveValue('')
  await expect(suggested(page)).toHaveCount(0)
  await expect(attempt(page, 1)).toBeVisible()
  await expect(clueRows(page)).toHaveText(clueTexts(0), { useInnerText: true })
})

test('un lettore di schermo sente l’esito di ogni tentativo e rilegge indizi e nomi già provati', async ({ page }) => {
  await open(page)
  const outcome = page.locator('[aria-live="polite"]')
  await expect(outcome).toHaveText('')
  await guess(page, 'Moise Kean')
  await expect(outcome).toHaveText('Non è Moise Kean. Indizio: piede destro.')
  await button(page, 'Passa').click()
  await expect(outcome).toHaveText('Indizio: età 25 anni, nato nel 1999.')
  await button(page, 'Passa').click()
  await expect(outcome).toHaveText('Indizio: nazionalità Italia.')
  await guess(page, 'Rafael Leão')
  await expect(outcome).toHaveText('Non è Rafael Leão. Indizio: numero di maglia 32.')

  await expect(page.getByRole('main')).toMatchAriaSnapshot(`
    - list "Indizi":
      - listitem: Piede destro
      - listitem: Età 25 anni (1999)
      - listitem: Nazionalità Italia
      - listitem: Numero di maglia 32
      - listitem:
        - 'img "Squadra: da scoprire"'
    - list "Nomi già provati":
      - listitem: Moise Kean
      - listitem: Rafael Leão
  `)
  await button(page, 'Passa').click()
  await expect(outcome).toHaveText('Indizio: squadra Atalanta.')
})

test('un indizio appena scoperto gira, ma non con il movimento ridotto', async ({ page }) => {
  await open(page)
  await button(page, 'Passa').click()
  await button(page, 'Passa').click()
  await page.reload()
  await button(page, 'Passa').click()
  await expect(attempt(page, 4)).toBeVisible()
  const [turning, ...others] = await turningClues(page)
  expect(others).toEqual([])
  expect(turning).toMatchObject({ clue: 'Nazionalità' })
  expect(turning!.seconds).toBeGreaterThanOrEqual(.2)
  expect(turning!.seconds).toBeLessThanOrEqual(.3)

  await page.emulateMedia({ reducedMotion: 'reduce' })
  await button(page, 'Passa').click()
  await expect(clueRows(page)).toHaveText(clueTexts(4), { useInnerText: true })
  expect(await turningClues(page)).toEqual([])
})

test('con il movimento ridotto un indizio scoperto non suona, la fine della sfida sì', async ({ page }) => {
  const sounds = await noteSounds(page)
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await open(page)
  for (const [names, sound] of [
    [[retegui.name], ['finalWhistle', true]],
    [['Moise Kean', retegui.name], ['cheer']],
    [wrong.slice(0, 5), ['groan']],
  ] as const) {
    await page.evaluate(() => localStorage.clear())
    await page.reload()
    await guess(page, ...names)
    if (sound[0] === 'groan') await button(page, 'Mostra il nome').click()
    await expect(page.locator('h2')).toBeFocused()
    expect(await sounds()).toEqual([sound])
  }
})

test('scegliere un nome, Invia e Passa non chiudono la tastiera del telefono', async ({ page, isMobile }) => {
  await open(page)
  // The keyboard closes as soon as the field loses the focus, even for a moment.
  await field(page).evaluate(input => input.addEventListener('blur', () => { input.dataset.left = 'yes' }))
  const press = (target: Locator) => isMobile ? target.tap() : target.click()
  await field(page).pressSequentially('kea')
  await press(suggested(page).first())
  await press(button(page, 'Invia'))
  await expect(attempt(page, 2)).toBeVisible()
  await press(button(page, 'Passa'))
  await expect(attempt(page, 3)).toBeVisible()
  await expect(field(page)).toBeFocused()
  await expect(field(page)).not.toHaveAttribute('data-left')
})

for (const [width, height] of [[375, 812], [320, 640]] as const) {
  test(`a ${width}×${height} il campo si vede senza scorrere e l’elenco si apre sopra, dentro lo schermo`, async ({ page }) => {
    await page.setViewportSize({ width, height })
    await open(page)
    const position = await field(page).boundingBox()
    for (const control of [field(page), button(page, 'Invia'), button(page, 'Passa'), attempt(page, 1)]) {
      await expect(control).toBeInViewport({ ratio: 1 })
    }
    expect(parseFloat(await field(page).evaluate(input => getComputedStyle(input).fontSize))).toBeGreaterThanOrEqual(16)

    await field(page).pressSequentially('ma')
    await expect(suggested(page)).toHaveCount(5)
    for (const option of await suggested(page).all()) {
      await expect(option).toBeInViewport({ ratio: 1 })
      expect((await option.boundingBox())!.height).toBeGreaterThanOrEqual(44)
    }
    const last = (await suggested(page).last().boundingBox())!
    expect(last.y + last.height).toBeLessThanOrEqual(position!.y)
    expect(await field(page).boundingBox()).toEqual(position)
    expect(await fitsTheScreen(page)).toBe(true)
  })

  test(`a ${width}×${height} si legge ogni indizio appena scoperto, e scorrendo anche i nomi già provati`, async ({ page }) => {
    await page.setViewportSize({ width, height })
    await open(page)
    const playArea = page.locator('form')
    const position = await playArea.boundingBox()
    const { height: cluesHeight } = (await page.getByRole('list', { name: 'Indizi' }).boundingBox())!
    for (const [index, name] of wrong.slice(0, 5).entries()) {
      await guess(page, name)
      await expect(attempt(page, index + 2)).toBeVisible()
      const clue = (await clueRows(page).nth(index).boundingBox())!
      expect(clue.y).toBeGreaterThanOrEqual(0)
      expect(clue.y + clue.height).toBeLessThan(position!.y + 1)
    }
    expect((await page.getByRole('list', { name: 'Indizi' }).boundingBox())!.height).toBe(cluesHeight)
    await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight))
    const lastName = (await triedNames(page).last().boundingBox())!
    expect(lastName.y + lastName.height).toBeLessThanOrEqual(position!.y)
    expect((await playArea.boundingBox())!.y).toBeCloseTo(position!.y, 0)
    expect(await fitsTheScreen(page)).toBe(true)
  })
}

test('con la tastiera dell’iPhone aperta ogni indizio appena scoperto resta sopra la zona per giocare', async ({ page }) => {
  await page.setViewportSize({ width: 402, height: 874 })
  await open(page)
  // Safari lifts the play area above the keyboard, but still scrolls as if the keyboard were not there.
  await page.addStyleTag({ content: 'body { padding-bottom: 401px } .player-play { bottom: 401px }' })
  for (const [index, name] of wrong.slice(0, 5).entries()) {
    await guess(page, name)
    await expect(attempt(page, index + 2)).toBeVisible()
    const clue = (await clueRows(page).nth(index).boundingBox())!
    expect(clue.y).toBeGreaterThanOrEqual(0)
    expect(clue.y + clue.height).toBeLessThan((await page.locator('form').boundingBox())!.y + 1)
  }
})

// A window of 1280×800 zoomed in to 300% and to 400%.
for (const [width, height] of [[426, 266], [320, 200]] as const) {
  test(`a ${width}×${height} la zona per giocare non copre la pagina e si gioca lo stesso`, async ({ page }) => {
    await page.setViewportSize({ width, height: 320 })
    await open(page)
    await playerCard(page).evaluate(card => card.scrollIntoView())
    await expect(page.locator('form')).toBeInViewport({ ratio: 1 })
    await page.setViewportSize({ width, height })
    await expect(page.locator('form')).not.toBeInViewport()

    await field(page).pressSequentially('moi')
    await suggested(page).first().click()
    await button(page, 'Invia').click()
    await expect(triedNames(page)).toHaveText(['× Moise Kean'])
    await expect(clueRows(page).first()).toBeInViewport({ ratio: .9 })
  })
}

for (const [width, height] of [[375, 812], [320, 640]] as const) {
  test(`a ${width}×${height} la fine si legge dal titolo in giù, anche partendo dal fondo della pagina`, async ({ page }) => {
    await page.setViewportSize({ width, height })
    await open(page)
    await guess(page, ...wrong.slice(0, 5))
    await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight))
    await button(page, 'Mostra il nome').click()
    const heading = page.getByRole('heading', { name: 'Ti è sfuggito' })
    await expect(heading).toBeFocused()
    const title = (await heading.boundingBox())!
    const sentence = (await page.getByText('Era Mateo Retegui.', { exact: true }).boundingBox())!
    // Room for the focus ring, which is 7px wide with its gap.
    expect(title.y).toBeGreaterThanOrEqual(7)
    expect(title.y).toBeLessThan(40)
    expect(sentence.y - title.y - title.height).toBeGreaterThanOrEqual(7)
  })
}

test('titolo e frase stanno in cima sul telefono, e al posto della zona per giocare sul computer', async ({ page }) => {
  for (const width of [375, 1280]) {
    await page.setViewportSize({ width, height: 800 })
    await open(page)
    await page.evaluate(() => localStorage.clear())
    await page.reload()
    const playArea = (await page.locator('form').boundingBox())!
    await guess(page, retegui.name)
    const heading = page.getByRole('heading', { name: 'Al primo colpo!' })
    await expect(heading).toBeInViewport({ ratio: 1 })
    const title = (await heading.boundingBox())!
    const card = (await playerCard(page).boundingBox())!
    if (width === 375) expect(title.y + title.height).toBeLessThan(card.y)
    else {
      expect(playArea.x).toBeGreaterThan(card.x + card.width)
      expect(playArea.y).toBeCloseTo(card.y, 0)
      expect(title.x).toBeGreaterThan(card.x + card.width)
      expect(title.y).toBeLessThan((await page.getByRole('list', { name: 'Indizi' }).boundingBox())!.y)
    }
  }
})

test('sul computer l’elenco si apre sotto il campo e copre gli indizi senza spostarli', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 800 })
  await open(page)
  const list = page.getByRole('list', { name: 'Indizi' })
  const position = (await list.boundingBox())!
  await field(page).pressSequentially('ma')
  const input = (await field(page).boundingBox())!
  const first = (await suggested(page).first().boundingBox())!
  const last = (await suggested(page).last().boundingBox())!
  expect(first.y).toBeGreaterThanOrEqual(input.y + input.height)
  expect(last.y + last.height).toBeGreaterThan(position.y)
  expect(await list.boundingBox()).toEqual(position)
  await suggested(page).last().click()
  await expect(field(page)).toHaveValue('Matías Soulé')
})

// Vercel also serves the page without the final slash.
for (const address of ['/identikit/', '/identikit']) {
  test(`dal calendario di ${address} si resta in Identikit`, async ({ page, isMobile }) => {
    await page.route(url => url.pathname === '/identikit', async route => route.fulfill({
      response: await route.fetch({ url: route.request().url().replace('/identikit', '/identikit/') }),
    }))
    await open(page, address)
    const calendar = page.getByRole('navigation', { name: 'Calendario delle sfide' })
    await calendar.getByRole('link', { name: isMobile ? 'Giorno precedente' : 'sab 21 nov' }).click()
    await expect(page).toHaveURL(`${address}?giorno=2026-11-21`)
    await expect(playerCard(page)).toHaveAccessibleName(/^Centrocampista/)

    await calendar.getByRole('link', { name: isMobile ? 'Giorno successivo' : 'Oggi' }).click()
    await expect(page).toHaveURL(address)
    await expect(playerCard(page)).toHaveAccessibleName(/^Attaccante/)
  })
}

for (const [name, date] of [['senza sfida', '2026-11-19'], ['con una sfida che non c’è più', '2026-11-20']] as const) {
  test(`una data ${name} lo dice e lascia il calendario`, async ({ page }) => {
    await open(page, `/identikit/?giorno=${date}`)
    await expect(page.getByRole('heading', { name: 'Sfida non disponibile' })).toBeVisible()
    await expect(page.getByRole('heading', { level: 1 })).toHaveCount(1)
    await expect(page.locator('[aria-current="page"] time')).toHaveAttribute('datetime', date)
    await expect(playerCard(page)).toHaveCount(0)
    await expect(page.getByRole('list', { name: 'Indizi' })).toHaveCount(0)
  })
}

test('a mezzanotte italiana Oggi passa alla sfida nuova', async ({ page }) => {
  await page.clock.install({ time: new Date('2026-11-21T22:59:50Z') })
  await page.clock.pauseAt(new Date('2026-11-21T22:59:59Z'))
  await page.goto('/identikit/')
  const activeDate = page.locator('[aria-current="page"] time')
  const dayBefore = page.getByLabel('Giorno precedente')
  await expect(activeDate).toHaveAttribute('datetime', '2026-11-21')
  await expect(dayBefore).toHaveAttribute('href', '?giorno=2026-11-20')
  await expect(playerCard(page)).toHaveAccessibleName(/^Centrocampista/)

  await page.clock.runFor(1000)
  await expect(activeDate).toHaveAttribute('datetime', '2026-11-22')
  await expect(activeDate).toHaveText('Oggi')
  await expect(dayBefore).toHaveAttribute('href', '?giorno=2026-11-21')
  await expect(playerCard(page)).toHaveAccessibleName(/^Attaccante/)
})

test('a mezzanotte la sfida demo di Missing XI resta com’è', async ({ page }) => {
  await page.clock.install({ time: new Date('2026-11-21T22:59:50Z') })
  await page.clock.pauseAt(new Date('2026-11-21T22:59:59Z'))
  await page.goto('/?partita=demo')
  await page.getByRole('button', { name: 'Inizia', exact: true }).press('Enter')
  await expect(page.locator('.pitch')).toBeVisible()

  await page.clock.runFor(1000)
  await expect(page.locator('.pitch')).toBeVisible()
})

test('dall’intestazione si passa da un gioco all’altro, anche in uno schermo largo 320 punti', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 640 })
  await open(page, '/')
  const header = page.getByRole('banner')
  const missingXI = header.getByRole('navigation', { name: 'Giochi' }).getByRole('link', { name: 'Missing XI, inizio' })
  const identikit = header.getByRole('navigation', { name: 'Giochi' }).getByRole('link', { name: 'Identikit, inizio' })

  for (const [address, current, other] of [['/', missingXI, identikit], ['/identikit/', identikit, missingXI]] as const) {
    await expect(page).toHaveURL(address)
    await expect(current).toHaveAttribute('aria-current', 'page')
    await expect(current).toHaveCSS('opacity', '1')
    await expect(other).not.toHaveAttribute('aria-current')
    await expect(other).not.toHaveCSS('opacity', '1')

    const controls = await header.locator('a, button').evaluateAll(elements => elements.map(element => {
      const { left, right, top, bottom } = element.getBoundingClientRect()
      return { left, right, middle: (top + bottom) / 2 }
    }))
    expect(controls).toHaveLength(3)
    for (const [index, { right, middle }] of controls.entries()) {
      expect(right).toBeLessThan(controls[index + 1]?.left ?? 320)
      expect(middle).toBeCloseTo(controls[0]!.middle, 0)
    }
    expect(await fitsTheScreen(page)).toBe(true)
    await other.click()
  }
  await expect(page).toHaveURL('/')
})

for (const width of [320, 375]) {
  test(`in uno schermo largo ${width} punti i nomi dei giochi crescono con il testo`, async ({ page }) => {
    await page.setViewportSize({ width, height: 640 })
    await open(page)
    const name = page.getByRole('link', { name: 'Missing XI, inizio' })
    const { width: normal } = (await name.boundingBox())!
    await page.addStyleTag({ content: ':root { font-size: 125% }' })
    expect((await name.boundingBox())!.width).toBeGreaterThan(normal)
    await page.addStyleTag({ content: ':root { font-size: 200% }' })
    expect((await name.boundingBox())!.width).toBeGreaterThan(normal * 1.5)
    expect(await fitsTheScreen(page)).toBe(true)
  })
}

test('con il testo molto grande i numeri della figurina vanno in colonna e niente resta tagliato', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 640 })
  await open(page, '/identikit/?giorno=2026-11-21')
  const columns = () => page.locator('.player-stats > *').evaluateAll(stats =>
    new Set(stats.map(stat => stat.getBoundingClientRect().x)).size)
  expect(await columns()).toBe(3)

  await page.addStyleTag({ content: ':root { font-size: 200% }' })
  expect(await columns()).toBe(1)
  expect(await fitsTheScreen(page)).toBe(true)
  const cut = () => page.locator('.player-card, .clues, .clues *, form, form *:not(.visually-hidden)').evaluateAll(boxes =>
    boxes.filter(box => box.scrollWidth > box.clientWidth || box.scrollHeight > box.clientHeight).map(box => box.outerHTML))
  expect(await cut()).toEqual([])
  await field(page).fill('ma')
  await expect(suggested(page)).toHaveCount(5)
  await expect(suggested(page).first()).toBeInViewport({ ratio: 1 })
  expect(await cut()).toEqual([])

  await guess(page, oneOfEach.name)
  await expect(clueRows(page)).toHaveText(['Piede destro', 'Età 25 anni (1999)', 'Nazionalità Bosnia ed Erzegovina', 'Numero di maglia 33', 'Squadra Venezia'], { useInnerText: true })
  expect(await cut()).toEqual([])
  expect(await fitsTheScreen(page)).toBe(true)
})

test('non scarica le partite di Missing XI', async ({ page }) => {
  const requests: string[] = []
  page.on('request', request => requests.push(new URL(request.url()).pathname))
  await open(page)
  await expect(page.getByRole('heading', { level: 1 })).toHaveCount(1)
  await page.waitForLoadState('networkidle')
  expect(requests.filter(path => /\/strikerapi(\.ts|\/game-)/.test(path))).toEqual([])
})
