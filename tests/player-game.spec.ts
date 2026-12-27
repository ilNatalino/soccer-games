import { expect, test, type Locator, type Page } from '@playwright/test'
import everyChallenge from '../src/players/challenges.json' with { type: 'json' }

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

// In the place of the browser's menu and clipboard: each link they receive is written down, and with a refusal goes nowhere.
async function noteLinks(page: Page) {
  await page.addInitScript(() => {
    const notes = Object.assign(window, { links: [] as unknown[], refusal: '' })
    const receive = async (link: unknown) => {
      notes.links.push(link)
      if (notes.refusal) throw new DOMException('', notes.refusal)
    }
    navigator.share = receive
    Object.defineProperty(navigator, 'clipboard', { value: { writeText: receive }, configurable: true })
  })
  return () => page.evaluate(() => (window as unknown as { links: unknown[] }).links)
}
const refuseLinks = (page: Page, refusal: string) => page.evaluate(refusal => { Object.assign(window, { refusal }) }, refusal)

const field = (page: Page) => page.getByRole('combobox', { name: 'Chi è?' })
const button = (place: Page | Locator, name: string) => place.getByRole('button', { name, exact: true })
const suggested = (page: Page) => page.getByRole('option')
const highlighted = (page: Page) => page.getByRole('option', { selected: true })
const attempt = (page: Page, number: number) => page.getByText(`Tentativo ${number}/6`, { exact: true })
const clueRows = (page: Page) => page.getByRole('list', { name: 'Indizi' }).getByRole('listitem')
const clueTexts = (discovered: number) => clues.map((clue, index) => `${clue} ${index < discovered ? values[index] : '?'}`)
const triedNames = (page: Page) => page.getByRole('list', { name: 'Nomi già provati' }).getByRole('listitem')
const turningClues = (page: Page) => clueRows(page).evaluateAll(rows => rows.flatMap(row =>
  Array.from(row.querySelectorAll('*'), element => getComputedStyle(element))
    .filter(style => style.animationName !== 'none')
    .map(style => ({ clue: row.querySelector('span')!.textContent, seconds: parseFloat(style.animationDuration) }))))
const ball = (page: Page) => page.getByRole('list', { name: 'Indizi' })
// Twice the radius: the bounding box would count the tilt too.
const ballSize = (page: Page) => ball(page).first().evaluate(list => (list as HTMLElement).offsetWidth)
// The text of the whole browser, as a reader sets it: a style on the page would leave the media queries as they are.
async function setTextSize(page: Page, percent: number) {
  await (await page.context().newCDPSession(page)).send('Page.setFontSizes', { fontSizes: { standard: 16 * percent / 100 } })
}
// What takes the place of the field when the challenge is over.
const ending = (page: Page) => page.locator('.player-ending')
const sentence = (page: Page) => ending(page).getByRole('heading')
const sheet = (page: Page) => page.getByRole('dialog')
async function openSheet(page: Page) {
  await button(ending(page), 'Condividi').click()
  await expect(sheet(page)).toBeVisible()
}
const playerCard = (page: Page) => page.getByRole('img', { name: /, stagione 2024-25\./ })
const fitsTheScreen = (page: Page) => page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)
// The texts of the game with a contrast under 4.5 with what lies behind them.
const faintTexts = (page: Page) => page.getByRole('main').locator('*:visible:not(.visually-hidden)').evaluateAll(elements => {
  const light = (color: string) => {
    const [red, green, blue] = color.match(/[\d.]+/g)!.map(part => (Number(part) / 255 + .055) / 1.055).map(part => part ** 2.4)
    return .2126 * red! + .7152 * green! + .0722 * blue! + .05
  }
  return elements.filter(element => {
    if (![...element.childNodes].some(node => node.nodeType === Node.TEXT_NODE && node.textContent!.trim())) return false
    let behind = element
    while (getComputedStyle(behind).backgroundColor === 'rgba(0, 0, 0, 0)' && behind.parentElement) behind = behind.parentElement
    const [dark, bright] = [light(getComputedStyle(element).color), light(getComputedStyle(behind).backgroundColor)].sort((a, b) => a - b)
    return bright! / dark! < 4.5
  }).map(element => element.textContent)
})

// The real component, once for each set of properties, at the end of the page.
const mountAll = (page: Page, file: string, all: object[]) => page.evaluate(async ([file, all]) => {
  const source = await (await fetch(file)).text()
  const { createApp } = await import(source.match(/"([^"]*\/deps\/vue\.js[^"]*)"/)![1]!)
  const { default: component } = await import(file)
  for (const properties of all) createApp(component, properties).mount(document.body.appendChild(document.createElement('div')))
}, [file, all] as const)

test('mostra la figurina e i cinque indizi coperti', async ({ page, isMobile }) => {
  await open(page)
  await expect(page).toHaveTitle('Identikit')
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Identikit')

  const list = page.getByRole('list', { name: 'Indizi' })
  await expect(list.getByRole('listitem')).toHaveText(clues.map(clue => `${clue} ?`), { useInnerText: true })
  for (const [index, clue] of clues.entries()) {
    await expect(list.getByRole('img').nth(index)).toHaveAccessibleName(`${clue}: da scoprire`)
  }
  expect(await page.getByRole('main').innerHTML()).not.toMatch(/Retegui|destro|25 anni|1999|Italia|32|Atalanta/)

  const card = (await playerCard(page).boundingBox())!
  const { x, y, width, height } = (await list.boundingBox())!
  if (isMobile) expect(y + height).toBeLessThan(card.y)
  else expect(x + width).toBeLessThan(card.x)
})

test('ogni errore colora un pannello del pallone, in senso orario dall’alto a sinistra', async ({ page }) => {
  await open(page)
  const { x, y, width, height } = (await ball(page).boundingBox())!
  const turns: number[] = []
  for (const panel of await clueRows(page).all()) {
    const box = (await panel.boundingBox())!
    // Clockwise, from straight up on the left of the first panel.
    const angle = Math.atan2(box.y + box.height / 2 - y - height / 2, box.x + box.width / 2 - x - width / 2) * 180 / Math.PI
    turns.push(Math.round((angle + 180) % 360))
  }
  expect(turns).toEqual([...turns].sort((a, b) => a - b))
  expect(turns[0]).toBeGreaterThan(30)
  expect(turns[0]).toBeLessThan(80)

  const colors = () => clueRows(page).evaluateAll(panels => panels.map(panel => getComputedStyle(panel.firstElementChild!).backgroundColor))
  const [white, blue] = ['rgb(255, 255, 255)', 'rgb(143, 183, 255)']
  expect(await colors()).toEqual(Array(5).fill(white))
  for (const [index, name] of wrong.slice(0, 5).entries()) {
    await guess(page, name)
    await expect.poll(colors).toEqual(clues.map((_, clue) => clue <= index ? blue : white))
  }
})

test('ogni scritta sta nel suo pannello, con il pallone più piccolo e con il più grande', async ({ page, isMobile }) => {
  test.skip(isMobile, 'Le misure provate sono le stesse')
  await open(page)
  const all = Object.values(everyChallenge)
  const every = [
    all.map(({ foot }) => foot), all.map(({ age }) => `${age}\u00a0anni`), all.map(({ nationality }) => nationality),
    all.map(({ jersey }) => jersey), all.map(({ team }) => team.name),
  ].map(list => [...new Set(list)])
  const balls = Array.from({ length: Math.max(...every.map(list => list.length)) }, (_, index) => ({
    clues: clues.map((label, clue) => ({ label, value: every[clue]![index % every[clue]!.length], note: label === 'Età' ? '(1999)' : undefined })),
    discovered: 5,
    known: 5,
  }))
  await mountAll(page, '/src/PlayerBall.vue', [...balls, { ...balls[0]!, discovered: 0 }])
  await expect(page.locator('.player-ball')).toHaveCount(balls.length + 2)
  await page.addStyleTag({ content: '.tile { transform: none !important }' })

  for (const [width, height, radius] of [[320, 568, 114], [430, 932, 145], [1280, 800, 200]] as const) {
    await page.setViewportSize({ width, height })
    expect(await ballSize(page)).toBe(radius * 2)
    const texts = await page.locator('.player-ball').evaluateAll(balls => balls.slice(1).flatMap(ball => {
      ball.scrollIntoView({ block: 'center' })
      return Array.from(ball.querySelectorAll('.panel'), panel => Array.from(panel.querySelectorAll('span, b, small')).filter(text => !text.children.length).flatMap(text => {
        const size = parseFloat(getComputedStyle(text).fontSize)
        const range = document.createRange()
        range.selectNodeContents(text)
        return Array.from(range.getClientRects(), ({ left, right, top, bottom }) => ({
          text: text.textContent,
          size,
          // A point out of the outline of the panel does not belong to it. The capitals are a little lower than .72 of the text.
          inside: [left, right].every(x => [-.36, .36].every(side => document.elementsFromPoint(x, (top + bottom) / 2 + side * size).some(element => panel.contains(element)))),
        }))
      })).flat()
    }))
    expect(texts.length).toBeGreaterThan(balls.length * 10)
    expect(texts.filter(({ inside }) => !inside), `raggio ${radius}`).toEqual([])
    expect(Math.min(...texts.map(({ size }) => size))).toBeGreaterThan(10.5)
  }
})

for (const [width, height, radius] of [[390, 664, 114], [402, 714, 124]] as const) {
  test(`a ${width}×${height} il pallone e i numeri si vedono insieme, senza scorrere`, async ({ page }) => {
    await page.setViewportSize({ width, height })
    await open(page)
    expect(await ballSize(page) / 2).toBeCloseTo(radius, 0)
    const tile = (await page.locator('.tile').boundingBox())!
    const card = (await playerCard(page).boundingBox())!
    expect(tile.y).toBeGreaterThan(0)
    expect(tile.y + tile.height).toBeLessThan(card.y)
    expect(card.y + card.height).toBeLessThanOrEqual((await page.locator('form').boundingBox())!.y)
    expect(await fitsTheScreen(page)).toBe(true)
  })
}

test('in uno schermo basso i numeri stanno sopra il pallone, a 14 punti', async ({ page }) => {
  await page.setViewportSize({ width: 375, height: 553 })
  await open(page)
  expect(await ballSize(page)).toBe(228)
  const card = (await playerCard(page).boundingBox())!
  expect((await page.locator('.scene').boundingBox())!.y - card.y - card.height).toBeCloseTo(14, 0)
  expect(card.y + card.height).toBeLessThan((await page.locator('form').boundingBox())!.y)
})

test('a 1280×800 tutto sta nella finestra e il pallone non cambia misura', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 800 })
  await open(page)
  for (const name of [undefined, ...wrong.slice(0, 5)]) {
    if (name) await guess(page, name)
    expect(await ballSize(page)).toBe(400)
    for (const part of [page.locator('.tile'), playerCard(page), page.locator('form')]) await expect(part).toBeInViewport({ ratio: 1 })
  }
  await expect(triedNames(page).last()).toBeInViewport({ ratio: 1 })
  expect(await page.evaluate(() => document.documentElement.scrollHeight)).toBe(800)
})

test('la figurina ha sempre sette numeri in due righe, i rigori accanto ai gol, e niente maglia', async ({ page }) => {
  await open(page)
  const card = playerCard(page)
  await expect(card).toHaveText('Attaccante Stagione 2024-25 36 presenze 34 da titolare 2 0 gialli rossi 25 gol 4 su rigore 8 assist', { useInnerText: true })
  await expect(card.getByText('2', { exact: true })).toHaveCSS('background-color', 'rgb(255, 207, 51)')
  await expect(card.getByText('0', { exact: true })).toHaveCSS('background-color', 'rgb(206, 43, 55)')
  await expect(page.locator('.shirt')).toHaveCount(0)
  const tops = await page.locator('.player-stats > *').evaluateAll(stats => stats.map(stat => stat.getBoundingClientRect().y))
  expect(new Set(tops.slice(0, 3)).size).toBe(1)
  expect(new Set(tops.slice(3)).size).toBe(1)
  expect(tops[3]).toBeGreaterThan(tops[0]!)

  await open(page, '/identikit/?giorno=2026-11-21')
  await expect(card).toHaveText('Centrocampista Stagione 2024-25 25 presenze 1 da titolare 1 1 gialli rossi 1 gol 0 su rigore 1 assist', { useInnerText: true })
})

test('i numeri di ogni sfida stanno nella loro colonna, anche con il testo più grande', async ({ page, isMobile }) => {
  test.skip(isMobile, 'Le larghezze provate sono le stesse')
  await open(page)
  await mountAll(page, '/src/PlayerCard.vue', Object.values(everyChallenge).map(challenge => ({ challenge, revealed: false })))
  await expect(page.locator('.player-card')).toHaveCount(Object.keys(everyChallenge).length + 1)

  const sticking = () => page.locator('.player-card').evaluateAll(([shown, ...cards]) => {
    const { width } = shown!.getBoundingClientRect()
    for (const card of cards) (card as HTMLElement).style.width = `${width}px`
    return cards.filter(card => card.scrollWidth > card.clientWidth).map(card => card.getAttribute('aria-label'))
  })
  for (const [size, widths] of [['100%', [320, 359, 360, 375, 390, 520, 760, 761, 800, 979, 980, 1280]], ['125%', [320, 360, 375, 390, 761]], ['150%', [320, 375, 390, 761]], ['200%', [320, 390, 760, 761, 1280]]] as const) {
    await page.addStyleTag({ content: `:root { font-size: ${size} }` })
    for (const width of widths) {
      await page.setViewportSize({ width, height: 800 })
      expect(await sticking(), `${width}, testo al ${size}`).toEqual([])
    }
  }
})

test('tra 520 e 760 punti dati, nomi e campo stanno in una colonna di 480, al centro', async ({ page }) => {
  await page.setViewportSize({ width: 700, height: 900 })
  await open(page)
  await guess(page, 'Moise Kean')
  const names = page.getByRole('list', { name: 'Nomi già provati' })
  const card = (await playerCard(page).boundingBox())!
  expect(card.width).toBe(480)
  expect(card.x + 240).toBeCloseTo(await page.evaluate(() => document.documentElement.clientWidth / 2), 0)
  expect((await names.boundingBox())!.x).toBe(card.x)
  expect((await field(page).boundingBox())!.x).toBe(card.x)
  const send = (await button(page, 'Invia').boundingBox())!
  expect(send.x + send.width).toBeCloseTo(card.x + 480, 0)
})

test('la regola la sente solo un lettore di schermo, che al posto di 1/6 sente «1 di 6»', async ({ page }) => {
  await open(page)
  await expect(page.getByRole('main')).toMatchAriaSnapshot(`
    - paragraph: Indovina il calciatore dai numeri di una sua stagione. A ogni errore arriva un indizio.
    - paragraph: Tentativo 1 di 6
  `)
  const { width, height } = (await page.getByText('Indovina il calciatore').boundingBox())!
  expect([width, height]).toEqual([1, 1])

  await expect(attempt(page, 1)).toBeVisible()
  await expect(page.getByText('A ogni errore un indizio')).toHaveCount(0)
  await guess(page, 'Moise Kean')
  await expect(attempt(page, 2)).toBeVisible()
  await expect(page.locator('.player-count .visually-hidden')).toHaveText('Tentativo 2 di 6')
})

test('ogni testo si legge sul fondo blu, e sul bianco del risultato e del foglio', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await open(page, '/identikit/?giorno=2026-11-19')
  await expect(page.getByRole('heading', { name: 'Sfida non disponibile' })).toBeVisible()
  expect(await faintTexts(page)).toEqual([])
  await open(page)
  await expect(page.locator('html')).toHaveCSS('background-color', 'rgb(17, 34, 56)')
  await expect(field(page)).toHaveAttribute('placeholder', 'Chi è?')
  await guess(page, 'Moise Kean')
  await expect(triedNames(page)).toHaveCount(1)
  await field(page).fill('ma')
  await field(page).press('ArrowDown')
  await expect(highlighted(page)).toHaveCount(1)
  expect(await faintTexts(page)).toEqual([])
  await guess(page, retegui.name)
  await expect(sentence(page)).toBeFocused()
  expect(await faintTexts(page)).toEqual([])
  await openSheet(page)
  expect(await faintTexts(page)).toEqual([])
})

test('con la tastiera il contorno dell’elemento scelto è azzurro ovunque, anche nell’intestazione', async ({ page }) => {
  await open(page)
  const controls = await page.locator('a[href]:visible, button:enabled, input').count()
  for (let index = 0; index <= controls; index++) {
    // The last one is «Invia», which goes on with a valid name.
    if (index === controls) await page.keyboard.type('moise kean')
    await page.keyboard.press('Tab')
    await expect(page.locator(':focus')).toHaveCSS('outline', '3px solid rgb(143, 183, 255)')
    await expect(page.locator(':focus')).toHaveCSS('outline-offset', '4px')
  }
  await expect(button(page, 'Invia')).toBeFocused()
})

test('Missing XI ha i colori di prima', async ({ page }) => {
  await open(page, '/')
  await expect(page.locator('html')).toHaveCSS('background-color', 'rgb(244, 246, 248)')
  await expect(page.locator('html')).toHaveCSS('color', 'rgb(23, 35, 51)')
  await expect(page.locator('.challenge-picker [aria-current]')).toHaveCSS('background-color', 'rgb(17, 34, 56)')
  await page.keyboard.press('Tab')
  await expect(page.locator(':focus')).toHaveCSS('outline-color', 'rgb(36, 95, 210)')
})

test('un lettore di schermo sente la figurina in una frase, con i singolari giusti', async ({ page }) => {
  await open(page)
  await expect(playerCard(page)).toHaveAccessibleName('Attaccante, stagione 2024-25. 36 presenze, 25 gol di cui 4 su rigore, 8 assist, 2 gialli, 0 rossi, 34 partite da titolare.')

  await open(page, '/identikit/?giorno=2026-11-21')
  await expect(playerCard(page)).toHaveAccessibleName('Centrocampista, stagione 2024-25. 25 presenze, 1 gol, 1 assist, 1 giallo, 1 rosso, 1 partita da titolare.')
})

test('nella figurina scoperta il nome prende il posto del ruolo', async ({ page }) => {
  await open(page)
  await guess(page, retegui.name)
  await expect(playerCard(page)).toContainText('Mateo Retegui Stagione 2024-25 36 presenze', { useInnerText: true })
  await expect(playerCard(page)).toHaveAccessibleName(/^Mateo Retegui, stagione 2024-25\. 36 presenze, /)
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
  await expect(attempt(page, 2)).toBeVisible()
  await expect(field(page)).toBeFocused()
  await page.keyboard.type('retegui')
  await page.keyboard.press('Enter')
  await page.keyboard.press('Enter')
  await expect(page.getByRole('heading', { name: 'Indovinato al 2° tentativo' })).toBeFocused()
})

test('ogni errore aggiunge il nome ai già provati e scopre un indizio, sempre nello stesso ordine', async ({ page }) => {
  await open(page)
  await expect(page.getByRole('list', { name: 'Nomi già provati' })).toHaveCount(0)
  for (const [index, name] of wrong.slice(0, 5).entries()) {
    await expect(attempt(page, index + 1)).toBeVisible()
    await guess(page, name)
    await expect(page.locator('form').getByRole('button')).toHaveText(['Invia'])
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

test('riscrivendo un nome già provato si legge «Già provato», ma non finché l’elenco ne propone altri', async ({ page }) => {
  await open(page)
  const input = (await field(page).boundingBox())!
  const notice = page.getByRole('status')
  await field(page).fill('kean')
  await expect(suggested(page)).toHaveText(['Moise Kean'])
  await expect(notice).toHaveText('')
  await guess(page, 'Moise Kean', 'Marcus Thuram')
  await expect(notice).toHaveText('')
  for (const text of ['kean', 'moise kean']) {
    await field(page).fill(text)
    await expect(notice).toHaveText('Già provato')
    await expect(notice).toBeVisible()
  }
  expect(await field(page).boundingBox()).toEqual(input)
  expect(await faintTexts(page)).toEqual([])
  for (const text of ['ma', 'nessuno così', '']) {
    await field(page).fill(text)
    await expect(notice).toHaveText('')
  }
})

for (const [errors, sound] of [
  [0, ['finalWhistle', true]],
  [1, ['cheer']],
  [2, ['cheer']],
  [3, ['cheer']],
  [4, ['cheer']],
  [5, ['cheer']],
] as const) {
  test(`indovinato al ${errors + 1}° tentativo`, async ({ page }) => {
    const sounds = await noteSounds(page)
    await open(page)
    await guess(page, ...wrong.slice(0, errors), retegui.name)

    await expect(page.getByRole('heading', { name: `Indovinato al ${errors + 1}° tentativo`, exact: true })).toBeFocused()
    await expect(ending(page)).toHaveText(`Indovinato al ${errors + 1}° tentativo Condividi`, { useInnerText: true })
    await expect(playerCard(page)).toHaveAccessibleName(/^Mateo Retegui, /)
    await expect(clueRows(page)).toHaveText(clueTexts(5), { useInnerText: true })
    await expect(triedNames(page)).toHaveCount(errors)
    await expect(page.getByRole('main').locator('form')).toHaveCount(0)
    expect(await sounds()).toEqual([...Array<unknown>(errors).fill(['flips', ['absent'], 0]), sound])
  })
}

test('al sesto errore la sfida finisce e il nome viene rivelato', async ({ page }) => {
  const sounds = await noteSounds(page)
  await open(page)
  await guess(page, ...wrong)
  await expect(sentence(page)).toBeFocused()
  // Browsers put a space before the part that only a screen reader finds.
  await expect(sentence(page)).toHaveAccessibleName(/^Non indovinato ?\. Era Mateo Retegui$/)
  const { width, height } = (await sentence(page).getByText('. Era Mateo Retegui', { exact: true }).boundingBox())!
  expect([width, height]).toEqual([1, 1])
  await expect(playerCard(page)).toHaveAccessibleName(/^Mateo Retegui, /)
  await expect(clueRows(page)).toHaveText(clueTexts(5), { useInnerText: true })
  await expect(triedNames(page)).toHaveText(wrong.map(name => `× ${name}`))
  expect(await sounds()).toEqual([...Array<unknown>(5).fill(['flips', ['absent'], 0]), ['groan']])
})

test('la maglia della squadra compare al centro del pallone, ma solo a sfida finita e senza che un lettore di schermo la legga', async ({ page }) => {
  await open(page)
  await guess(page, ...wrong.slice(0, 5))
  await expect(attempt(page, 6)).toBeVisible()
  // Every clue is discovered, but one attempt is left.
  const shirt = page.locator('.shirt')
  await expect(shirt).toHaveCount(0)

  await guess(page, retegui.name)
  await expect(shirt).toHaveText('32')
  await expect(shirt).toHaveCSS('background-color', 'rgb(17, 87, 191)')
  await expect(shirt).toHaveAttribute('data-pattern', 'stripes')
  expect(await shirt.evaluate(shirt => shirt.closest('[aria-hidden]') !== null)).toBe(true)
  expect(await shirt.evaluate(shirt => (shirt as HTMLElement).offsetWidth) / await ballSize(page)).toBeCloseTo(.2, 2)
  const [middle, center] = await Promise.all([shirt, ball(page)].map(async part => {
    const { x, y, width, height } = (await part.boundingBox())!
    return { x: x + width / 2, y: y + height / 2 }
  }))
  expect(middle!.x).toBeCloseTo(center!.x, 0)
  expect(middle!.y).toBeCloseTo(center!.y, 0)

  await open(page, '/identikit/?giorno=2026-11-21')
  await guess(page, oneOfEach.name)
  await expect(shirt).toHaveText('33')
  await expect(shirt).toHaveCSS('background-color', 'rgb(83, 97, 118)')
})

test('una sfida iniziata riprende da dove era rimasta, in silenzio', async ({ page }) => {
  const sounds = await noteSounds(page)
  await open(page)
  await guess(page, 'Moise Kean', 'Ademola Lookman')
  await expect(attempt(page, 3)).toBeVisible()
  expect(await page.evaluate(key => localStorage.getItem(key), saveKey)).toBe('{"attempts":["Moise Kean","Ademola Lookman"],"guessed":false}')

  await page.reload()
  await expect(attempt(page, 3)).toBeVisible()
  await expect(clueRows(page)).toHaveText(clueTexts(2), { useInnerText: true })
  await expect(triedNames(page)).toHaveText(['× Moise Kean', '× Ademola Lookman'])
  await expect(field(page)).not.toBeFocused()
  expect(await turningClues(page)).toEqual([])
  expect(await sounds()).toEqual([])
})

test('una sfida conclusa resta conclusa e si riapre in silenzio', async ({ page }) => {
  const sounds = await noteSounds(page)
  await open(page)
  await guess(page, 'Moise Kean', retegui.name)
  await page.reload()

  const heading = page.getByRole('heading', { name: 'Indovinato al 2° tentativo' })
  await expect(heading).toBeVisible()
  await expect(heading).not.toBeFocused()
  await expect(playerCard(page)).toHaveAccessibleName(/^Mateo Retegui, /)
  await expect(clueRows(page)).toHaveText(clueTexts(5), { useInnerText: true })
  await expect(page.locator('.shirt')).toBeVisible()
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
  await expect(other.getByRole('heading', { name: 'Indovinato al 3° tentativo' })).toBeFocused()
  await expect(triedNames(other)).toHaveCount(2)
})

test('se dopo una vittoria il nome viene corretto nei dati, la sfida resta vinta', async ({ page }) => {
  await resume(page, '{"attempts":["Moise Kean","Matteo Reteguì"],"guessed":true}')
  await expect(page.getByRole('heading', { name: 'Indovinato al 2° tentativo' })).toBeVisible()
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
    '{"attempts":["a","b","c","d","e","f","g"],"guessed":false}',
    // From the days when an attempt could go by without a name.
    '{"attempts":["Moise Kean",null],"guessed":false}',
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
  await expect(page.getByRole('heading', { name: 'Indovinato al 2° tentativo' })).toBeVisible()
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
  await guess(page, 'Ademola Lookman')
  await expect(outcome).toHaveText('Non è Ademola Lookman. Indizio: età 25 anni, nato nel 1999.')
  await guess(page, 'Marcus Thuram')
  await expect(outcome).toHaveText('Non è Marcus Thuram. Indizio: nazionalità Italia.')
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
      - listitem: Ademola Lookman
      - listitem: Marcus Thuram
      - listitem: Rafael Leão
  `)
  await guess(page, 'Matías Soulé')
  await expect(outcome).toHaveText('Non è Matías Soulé. Indizio: squadra Atalanta.')
})

test('un indizio appena scoperto gira, ma non con il movimento ridotto', async ({ page }) => {
  await open(page)
  await guess(page, 'Moise Kean', 'Ademola Lookman')
  await page.reload()
  await guess(page, 'Marcus Thuram')
  await expect(attempt(page, 4)).toBeVisible()
  const [turning, ...others] = await turningClues(page)
  expect(others).toEqual([])
  expect(turning).toMatchObject({ clue: 'Nazionalità' })
  expect(turning!.seconds).toBeGreaterThanOrEqual(.2)
  expect(turning!.seconds).toBeLessThanOrEqual(.3)

  await page.emulateMedia({ reducedMotion: 'reduce' })
  await guess(page, 'Rafael Leão')
  await expect(clueRows(page)).toHaveText(clueTexts(4), { useInnerText: true })
  expect(await turningClues(page)).toEqual([])
})

test('alla fine girano insieme i pannelli rimasti, e solo quelli', async ({ page }) => {
  await open(page)
  await guess(page, 'Moise Kean', 'Ademola Lookman')
  await page.reload()
  await guess(page, retegui.name)
  await expect(sentence(page)).toBeFocused()
  expect((await turningClues(page)).map(({ clue }) => clue)).toEqual(clues.slice(2))

  await page.emulateMedia({ reducedMotion: 'reduce' })
  expect(await turningClues(page)).toEqual([])
})

test('con il movimento ridotto un indizio scoperto non suona, la fine della sfida sì', async ({ page }) => {
  const sounds = await noteSounds(page)
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await open(page)
  for (const [names, sound] of [
    [[retegui.name], ['finalWhistle', true]],
    [['Moise Kean', retegui.name], ['cheer']],
    [wrong, ['groan']],
  ] as const) {
    await page.evaluate(() => localStorage.clear())
    await page.reload()
    await guess(page, ...names)
    await expect(sentence(page)).toBeFocused()
    expect(await sounds()).toEqual([sound])
  }
})

test('scegliere un nome e Invia non chiudono la tastiera del telefono', async ({ page, isMobile }) => {
  await open(page)
  // The keyboard closes as soon as the field loses the focus, even for a moment.
  await field(page).evaluate(input => input.addEventListener('blur', () => { input.dataset.left = 'yes' }))
  const press = (target: Locator) => isMobile ? target.tap() : target.click()
  await field(page).pressSequentially('kea')
  await press(suggested(page).first())
  await press(button(page, 'Invia'))
  await expect(attempt(page, 2)).toBeVisible()
  await expect(field(page)).toBeFocused()
  await expect(field(page)).not.toHaveAttribute('data-left')
})

for (const [width, height] of [[412, 915], [375, 812], [320, 640]] as const) {
  test(`a ${width}×${height} il campo sta in fondo allo schermo e l’elenco si apre sopra`, async ({ page }) => {
    await page.setViewportSize({ width, height })
    await open(page)
    const playArea = (await page.locator('form').boundingBox())!
    expect(playArea.y + playArea.height).toBeCloseTo(height, 0)
    const position = await field(page).boundingBox()
    for (const control of [field(page), button(page, 'Invia'), attempt(page, 1)]) {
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
    const size = await ballSize(page)
    for (const [index, name] of wrong.slice(0, 5).entries()) {
      await guess(page, name)
      await expect(attempt(page, index + 2)).toBeVisible()
      const clue = (await clueRows(page).nth(index).boundingBox())!
      expect(clue.y).toBeGreaterThanOrEqual(0)
      expect(clue.y + clue.height).toBeLessThan(position!.y + 1)
    }
    expect(await ballSize(page)).toBe(size)
    await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight))
    const lastName = (await triedNames(page).last().boundingBox())!
    expect(lastName.y + lastName.height).toBeLessThanOrEqual(position!.y)
    expect((await playArea.boundingBox())!.y).toBeCloseTo(position!.y, 0)
    expect(await fitsTheScreen(page)).toBe(true)
  })
}

test('con la tastiera aperta la zona per giocare le sta sopra e ogni indizio appena scoperto si vede', async ({ page }) => {
  // The keyboard covers the end of the window, and only the visual viewport knows.
  await page.addInitScript(() => Object.defineProperty(window, 'visualViewport', {
    value: Object.assign(new EventTarget(), { offsetTop: 0, height: 874, scale: 1 }),
  }))
  const showPart = (height: number, offsetTop = 0) => page.evaluate(part => {
    Object.assign(window.visualViewport!, part).dispatchEvent(new Event('resize'))
  }, { height, offsetTop })
  const playArea = async () => (await page.locator('form').boundingBox())!
  await page.setViewportSize({ width: 402, height: 874 })
  await open(page)
  await showPart(473)
  for (const [index, name] of wrong.slice(0, 5).entries()) {
    await guess(page, name)
    await expect(attempt(page, index + 2)).toBeVisible()
    const clue = (await clueRows(page).nth(index).boundingBox())!
    const { y, height } = await playArea()
    expect(y + height).toBeCloseTo(473, 0)
    expect(clue.y).toBeGreaterThanOrEqual(0)
    expect(clue.y + clue.height).toBeLessThan(y + 1)
  }
  // The page ends where the names already tried touch the play area.
  await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight))
  const names = (await page.getByRole('list', { name: 'Nomi già provati' }).boundingBox())!
  expect(names.y + names.height).toBeCloseTo((await playArea()).y - 4, 0)
  // While the keyboard goes down, Safari gives for an instant a negative offset.
  await showPart(874, -140)
  const { y, height } = await playArea()
  expect(y + height).toBeCloseTo(874, 0)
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

for (const [width, height] of [[375, 664], [320, 640]] as const) {
  test(`a ${width}×${height} alla fine la pagina torna in cima, con il risultato in fondo allo schermo`, async ({ page }) => {
    await page.setViewportSize({ width, height })
    await open(page)
    const size = await ballSize(page)
    await guess(page, ...wrong.slice(0, 5))
    const scrollToEnd = () => page.evaluate(() => { window.scrollTo(0, document.documentElement.scrollHeight); return window.scrollY })
    expect(await scrollToEnd()).toBeGreaterThan(0)
    await guess(page, wrong[5]!)
    await expect(sentence(page)).toBeFocused()
    expect(await page.evaluate(() => window.scrollY)).toBe(0)
    expect(await ballSize(page)).toBe(size)

    const bar = (await ending(page).boundingBox())!
    expect(bar).toMatchObject({ x: 0, width })
    expect(bar.y + bar.height).toBe(height)
    for (const part of [sentence(page), button(ending(page), 'Condividi')]) {
      const { y, height: partHeight } = (await part.boundingBox())!
      expect(y).toBeGreaterThan(bar.y)
      expect(y + partHeight).toBeLessThanOrEqual(height)
    }
    // The sentence takes the focus for who listens to the page: it is not a control, and has no outline.
    await expect(sentence(page)).toHaveCSS('outline-style', 'none')

    await scrollToEnd()
    await expect(triedNames(page)).toHaveCount(6)
    const lastName = (await triedNames(page).last().boundingBox())!
    expect(lastName.y + lastName.height).toBeLessThanOrEqual(bar.y)
    // What scrolls under the ending does not show through.
    expect(await page.evaluate(({ x, y }) => !!document.elementFromPoint(x, y)!.closest('.player-ending'), { x: width / 2, y: bar.y + 4 })).toBe(true)
  })
}

test('un nome che manda a capo la stagione non cambia la misura del pallone', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 720 })
  await open(page)
  const [size, card] = [await ballSize(page), (await playerCard(page).boundingBox())!]
  await guess(page, retegui.name)
  await expect(sentence(page)).toBeFocused()
  // The season goes under the name.
  expect((await playerCard(page).boundingBox())!.height).toBeGreaterThan(card.height)
  expect(await ballSize(page)).toBe(size)
})

// Where the ending is not fixed at the bottom.
for (const [width, height] of [[426, 266], [1280, 400]] as const) {
  test(`a ${width}×${height} alla fine la pagina si ferma dove il risultato si vede`, async ({ page }) => {
    await page.setViewportSize({ width, height })
    await open(page)
    await guess(page, ...wrong)
    await expect(sentence(page)).toBeFocused()
    for (const part of [sentence(page), button(ending(page), 'Condividi')]) await expect(part).toBeInViewport({ ratio: 1 })
  })
}

test('frase e «Condividi» prendono il posto di campo, «Invia» e contatore, su telefono e computer', async ({ page }) => {
  for (const width of [375, 1280]) {
    await page.setViewportSize({ width, height: 800 })
    await open(page)
    await page.evaluate(() => localStorage.clear())
    await page.reload()
    const playArea = await page.locator('form').boundingBox()
    await guess(page, retegui.name)
    for (const part of [sentence(page), button(ending(page), 'Condividi')]) await expect(part).toBeInViewport({ ratio: 1 })
    expect(await ending(page).boundingBox()).toEqual(playArea)
  }
})

test('il risultato sta su una barra bianca, e il campo resta sul blu', async ({ page }) => {
  await open(page)
  for (const width of [375, 1280]) {
    await page.setViewportSize({ width, height: 800 })
    await page.evaluate(() => localStorage.clear())
    await page.reload()
    await expect(page.locator('form')).not.toHaveCSS('background-color', 'rgb(255, 255, 255)')
    await guess(page, retegui.name)
    await expect(ending(page)).toHaveCSS('background-color', 'rgb(255, 255, 255)')
    // The light blue outline of the page would not be seen here.
    await button(ending(page), 'Condividi').focus()
    await page.keyboard.press('Shift')
    await expect(button(ending(page), 'Condividi')).toHaveCSS('outline', '3px solid rgb(36, 95, 210)')
  }
})

test('«Condividi» sta accanto alla frase, e va sotto solo dove non ci sta', async ({ page }) => {
  await open(page)
  await guess(page, 'Moise Kean', retegui.name)
  // On two lines it breaks only before «al».
  await expect(sentence(page)).toBeVisible()
  expect(await sentence(page).textContent()).toBe('Indovinato al\u00a02°\u00a0tentativo')
  for (const [width, percent, beside] of [
    [1280, 100, true], [402, 100, true], [375, 100, true], [320, 100, false], [375, 200, false], [1280, 200, false],
  ] as const) {
    await page.setViewportSize({ width, height: 800 })
    await setTextSize(page, percent)
    const words = (await sentence(page).boundingBox())!
    const share = (await button(ending(page), 'Condividi').boundingBox())!
    if (beside) {
      expect(share.x - words.x - words.width, `${width}, testo al ${percent}%`).toBeCloseTo(14, 0)
      expect(share.y + share.height / 2).toBeCloseTo(words.y + words.height / 2, 0)
    } else expect(share.y, `${width}, testo al ${percent}%`).toBeCloseTo(words.y + words.height + 10, 0)
  }
})

test('«Condividi» apre il foglio con la figura della sfida, che da solo non si apre', async ({ page }) => {
  await open(page)
  await guess(page, retegui.name)
  await expect(sentence(page)).toBeFocused()
  await expect(sheet(page)).toHaveCount(0)

  await openSheet(page)
  await expect(sheet(page)).toHaveAccessibleName('Condividi la sfida')
  await expect(sheet(page).getByRole('heading')).toHaveCount(0)
  const picture = sheet(page).getByRole('img')
  await expect(picture).toHaveAttribute('src', '/identikit/figure/554903-2024-25.png')
  await expect(picture).toHaveJSProperty('naturalWidth', 1200)
  await expect(picture).toHaveAccessibleName(/^Attaccante, stagione 2024-25\. .+ Chi è\?$/)
  expect(await sheet(page).innerHTML()).not.toContain('Retegui')
})

test('parte solo il link, con la data della sfida, e il foglio resta aperto', async ({ page }) => {
  const links = await noteLinks(page)
  for (const [address, name, date] of [
    ['/identikit/', retegui.name, '2026-11-22'], ['/identikit/?giorno=2026-11-21', oneOfEach.name, '2026-11-21'],
  ] as const) {
    await open(page, address)
    await guess(page, name)
    await openSheet(page)
    await button(sheet(page), 'Condividi').click()
    expect(await links()).toEqual([{ url: `https://golgames.app/identikit/${date}/` }])
    await expect(sheet(page)).toBeVisible()
  }
})

test('riaprendo una sfida conclusa si può condividere', async ({ page }) => {
  await resume(page, '{"attempts":["Moise Kean","Mateo Retegui"],"guessed":true}')
  await expect(sentence(page)).toBeVisible()
  await expect(sheet(page)).toHaveCount(0)
  await openSheet(page)
})

test('se la condivisione non va, il foglio resta aperto e non compaiono errori', async ({ page }) => {
  const errors: Error[] = []
  page.on('pageerror', error => errors.push(error))
  const links = await noteLinks(page)
  await open(page)
  await guess(page, retegui.name)
  await openSheet(page)
  // Who changes their mind, and who presses again while the browser's menu is still open. Then they copy it.
  for (const refusal of ['AbortError', 'InvalidStateError', '']) {
    await refuseLinks(page, refusal)
    await button(sheet(page), refusal ? 'Condividi' : 'Copia il link').click()
  }
  await expect(button(sheet(page), 'Copiato')).toBeVisible()
  expect(await links()).toHaveLength(3)
  expect(errors).toEqual([])
})

test('dove il browser non sa condividere resta solo «Copia il link», azzurro e largo tutto', async ({ page }) => {
  await page.addInitScript(() => { delete (Navigator.prototype as Partial<Navigator>).share })
  await open(page)
  await guess(page, retegui.name)
  await openSheet(page)
  await expect(button(sheet(page), 'Chiudi')).toBeVisible()
  await expect(button(sheet(page), 'Condividi')).toHaveCount(0)
  const copy = button(sheet(page), 'Copia il link')
  await expect(copy).toBeFocused()
  await expect(copy).toHaveCSS('background-color', 'rgb(143, 183, 255)')
  expect((await copy.boundingBox())!.width).toBe((await sheet(page).getByRole('img').boundingBox())!.width)
})

test('«Copia il link» dice per due secondi com’è andata, anche a un lettore di schermo', async ({ page }) => {
  const links = await noteLinks(page)
  await page.clock.install({ time: new Date('2026-11-22T11:59:00Z') })
  await page.clock.pauseAt(new Date('2026-11-22T12:00:00Z'))
  await page.goto('/identikit/')
  await guess(page, retegui.name)
  await openSheet(page)
  const copy = sheet(page).getByRole('button').last()
  const press = async (outcome: string) => {
    await copy.click()
    for (const place of [copy, sheet(page).locator('[aria-live="polite"]')]) await expect(place).toHaveText(outcome)
    await page.clock.runFor(1900)
    await expect(copy).toHaveText(outcome)
    await page.clock.runFor(100)
    await expect(copy).toHaveText('Copia il link')
  }
  await copy.click()
  // A second press starts the two seconds again.
  await page.clock.runFor(1500)
  await press('Copiato')
  expect(await links()).toEqual(Array(2).fill('https://golgames.app/identikit/2026-11-22/'))

  await refuseLinks(page, 'NotAllowedError')
  await press('Copia non riuscita')
  // Without https the browser has no clipboard to offer.
  await page.evaluate(() => Object.defineProperty(navigator, 'clipboard', { value: undefined }))
  await press('Copia non riuscita')
})

test('il foglio si chiude con la ×, toccando fuori e con esc, e si torna su «Condividi»', async ({ page }) => {
  await open(page)
  await guess(page, retegui.name)
  const share = button(ending(page), 'Condividi')
  // As in Safari, where a click does not give the focus to a button.
  await share.evaluate(button => button.addEventListener('mousedown', event => event.preventDefault()))
  for (const close of [
    () => button(sheet(page), 'Chiudi').click(),
    () => page.mouse.click(5, 5),
    () => page.keyboard.press('Escape'),
  ]) {
    await openSheet(page)
    // Inside it does not close, margins included.
    await sheet(page).getByRole('img').click()
    const { x, y, height } = (await sheet(page).boundingBox())!
    await page.mouse.click(x + 5, y + height / 2)
    await expect(sheet(page)).toBeVisible()
    await close()
    await expect(sheet(page)).toHaveCount(0)
    await expect(share).toBeFocused()
  }
})

test('un doppio clic su «Condividi» non richiude il foglio', async ({ page }) => {
  await open(page)
  await guess(page, retegui.name)
  await button(ending(page), 'Condividi').dblclick()
  await expect(sheet(page)).toBeVisible()
})

test('con la tastiera il foglio si apre sul primo dei due tasti, con un contorno che si vede sul bianco', async ({ page }) => {
  await noteLinks(page)
  await open(page)
  await guess(page, retegui.name)
  await button(ending(page), 'Condividi').press('Enter')
  const share = button(sheet(page), 'Condividi')
  await expect(share).toBeFocused()
  await expect(share).toHaveCSS('outline', '3px solid rgb(36, 95, 210)')
})

test('se la figura non si carica il suo posto resta blu, e i tasti funzionano', async ({ page }) => {
  const links = await noteLinks(page)
  await page.route(url => url.pathname.startsWith('/identikit/figure/'), route => route.fulfill({ status: 404 }))
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await open(page)
  await guess(page, retegui.name)
  await openSheet(page)
  const picture = sheet(page).getByRole('img')
  await expect(picture).toHaveJSProperty('complete', true)
  await expect(picture).toHaveAccessibleName(/^Attaccante, .+ Chi è\?$/)
  const frame = sheet(page).locator('.share-picture')
  const { x, y, width, height } = (await frame.boundingBox())!
  expect(height).toBeCloseTo(width * 630 / 1200, 0)
  await expect(frame).toHaveCSS('background-color', 'rgb(17, 34, 56)')
  // Hiding the image changes nothing: there was no broken icon to see, and no text. On the edges a pixel can vary by itself.
  const inside = () => page.screenshot({ clip: { x: x + 4, y: y + 4, width: width - 8, height: height - 8 } })
  const shown = await inside()
  await picture.evaluate(image => { image.style.visibility = 'hidden' })
  expect((await inside()).equals(shown)).toBe(true)

  await button(sheet(page), 'Copia il link').click()
  expect(await links()).toEqual(['https://golgames.app/identikit/2026-11-22/'])
})

test('a mezzanotte il foglio della vecchia sfida sparisce e si gioca quella nuova', async ({ page }) => {
  await page.clock.install({ time: new Date('2026-11-21T22:59:50Z') })
  await page.clock.pauseAt(new Date('2026-11-21T22:59:59Z'))
  await page.goto('/identikit/')
  await guess(page, oneOfEach.name)
  await openSheet(page)

  await page.clock.runFor(1000)
  await expect(playerCard(page)).toHaveAccessibleName(/^Attaccante, /)
  await expect(sheet(page)).toHaveCount(0)
  await guess(page, 'Moise Kean')
  await expect(attempt(page, 2)).toBeVisible()
})

test('il foglio sta tutto nello schermo: in basso sul telefono, al centro sul computer', async ({ page }) => {
  await noteLinks(page)
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await open(page)
  await guess(page, retegui.name)
  await openSheet(page)
  const box = async (part: Locator) => (await part.boundingBox())!
  for (const [width, height, sheetWidth] of [[375, 553, 375], [700, 900, 480], [1280, 800, 440]] as const) {
    await page.setViewportSize({ width, height })
    const place = await box(sheet(page))
    expect(place.width).toBe(sheetWidth)
    expect(place.x + sheetWidth / 2).toBeCloseTo(await page.evaluate(() => document.documentElement.clientWidth / 2), 0)
    if (width < 761) expect(place.y + place.height).toBe(height)
    else expect(place.y + place.height / 2).toBeCloseTo(height / 2, 0)
    expect(place.y).toBeGreaterThan(0)
    expect(await sheet(page).evaluate(dialog => dialog.scrollHeight <= dialog.clientHeight)).toBe(true)

    const [share, copy] = [await box(button(sheet(page), 'Condividi')), await box(button(sheet(page), 'Copia il link'))]
    expect(share.height).toBe(48)
    expect(copy).toEqual({ ...share, x: share.x + share.width + 10 })
  }
})

test('in una finestra bassa il foglio si apre con × e tasti in vista, anche con il testo molto grande', async ({ page }) => {
  await noteLinks(page)
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await open(page)
  await guess(page, retegui.name)
  // A phone on its side, then a window of 1280×800 zoomed in to 300% and to 400%.
  for (const [width, height, percent] of [[667, 320, 100], [426, 266, 100], [320, 200, 100], [320, 200, 200]] as const) {
    await page.setViewportSize({ width, height })
    await setTextSize(page, percent)
    await openSheet(page)
    const [close, share] = [button(sheet(page), 'Chiudi'), button(sheet(page), 'Condividi')]
    for (const part of [close, share]) await expect(part, `${width}×${height}, testo al ${percent}%`).toBeInViewport({ ratio: 1 })
    // The × stays over what scrolls, and must not cover the button with the focus.
    const [above, below] = [(await close.boundingBox())!, (await share.boundingBox())!]
    expect(below.y, `${width}×${height}, testo al ${percent}%`).toBeGreaterThanOrEqual(above.y + above.height)
    await close.click()
  }
})

test('con il testo molto grande i tasti del foglio vanno uno sotto l’altro e niente è tagliato', async ({ page }) => {
  await noteLinks(page)
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await page.setViewportSize({ width: 320, height: 640 })
  await open(page)
  await guess(page, retegui.name)
  await openSheet(page)
  await setTextSize(page, 200)
  const share = (await button(sheet(page), 'Condividi').boundingBox())!
  const copy = (await button(sheet(page), 'Copia il link').boundingBox())!
  expect(copy).toMatchObject({ x: share.x, width: share.width })
  expect(copy.y).toBeCloseTo(share.y + share.height + 10, 0)

  const cut = () => page.locator('dialog, dialog *:not(.visually-hidden)').evaluateAll(parts =>
    parts.filter(part => part.scrollWidth > part.clientWidth).map(part => part.outerHTML))
  expect(await cut()).toEqual([])
  await refuseLinks(page, 'NotAllowedError')
  await button(sheet(page), 'Copia il link').click()
  await expect(button(sheet(page), 'Copia non riuscita')).toBeVisible()
  expect(await cut()).toEqual([])
})

test('il foglio sale in un quarto di secondo, e con il movimento ridotto compare subito', async ({ page }) => {
  await open(page)
  await guess(page, retegui.name)
  await openSheet(page)
  await expect(sheet(page)).toHaveCSS('animation-duration', '0.25s')
  await expect(sheet(page)).not.toHaveCSS('animation-name', 'none')
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await expect(sheet(page)).toHaveCSS('animation-name', 'none')
})

test('sul computer l’elenco e i nomi già provati si aprono sotto il campo, senza spostarlo', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 800 })
  await open(page)
  const input = (await field(page).boundingBox())!
  await guess(page, 'Moise Kean')
  await field(page).pressSequentially('ma')
  const names = (await triedNames(page).first().boundingBox())!
  const first = (await suggested(page).first().boundingBox())!
  const last = (await suggested(page).last().boundingBox())!
  expect(first.y).toBeGreaterThanOrEqual(input.y + input.height)
  expect(names.y).toBeGreaterThan(input.y + input.height)
  expect(last.y).toBeGreaterThan(names.y)
  expect(await field(page).boundingBox()).toEqual(input)
  await suggested(page).last().click()
  await expect(field(page)).toHaveValue('Matías Soulé')
  await guess(page, ...wrong.slice(1, 5))
  await expect(triedNames(page)).toHaveCount(5)
  expect(await field(page).boundingBox()).toEqual(input)
})

test('sul computer i cinque suggerimenti si vedono tutti, anche in una finestra bassa', async ({ page }) => {
  await open(page)
  for (const height of [800, 640]) {
    await page.setViewportSize({ width: 1280, height })
    await field(page).fill('')
    await field(page).pressSequentially('ma')
    await expect(suggested(page)).toHaveCount(5)
    await expect(suggested(page).last()).toBeInViewport({ ratio: 1 })
    await expect(field(page)).toBeInViewport({ ratio: 1 })
    // At the usual height the page has no reason to move.
    if (height === 800) expect(await page.evaluate(() => window.scrollY)).toBe(0)
  }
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

test('con il testo molto grande ci sono le righe al posto del pallone, i numeri su due colonne e niente resta tagliato', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 640 })
  await open(page, '/identikit/?giorno=2026-11-21')
  const columns = () => page.locator('.player-stats > *').evaluateAll(stats =>
    new Set(stats.map(stat => stat.getBoundingClientRect().x)).size)
  expect(await columns()).toBe(3)

  await setTextSize(page, 200)
  expect(await columns()).toBe(2)
  // The goals and those from the spot stay near each other here too.
  const [goals, penalties] = await Promise.all([3, 4].map(index => page.locator('.player-stats > *').nth(index).boundingBox()))
  expect([penalties!.x, penalties!.y > goals!.y]).toEqual([goals!.x, true])
  const card = (await playerCard(page).boundingBox())!
  const rows = await Promise.all((await clueRows(page).all()).map(row => row.boundingBox()))
  for (const [index, row] of rows.entries()) {
    expect(row!.x).toBe(card.x)
    expect(row!.width).toBe(card.width)
    expect(row!.y).toBeGreaterThan(index ? rows[index - 1]!.y : card.y + card.height)
  }
  expect(await fitsTheScreen(page)).toBe(true)
  // The lines of the card are lower than their letters, which do not touch each other all the same.
  const cut = () => page.locator('.player-card, .player-card *, .clues, .clues *, form, form *:not(.visually-hidden), .player-ending, .player-ending *').evaluateAll(boxes =>
    boxes.filter(box => box.scrollWidth > box.clientWidth || !box.closest('.player-card') && box.scrollHeight > box.clientHeight).map(box => box.outerHTML))
  expect(await cut()).toEqual([])
  await field(page).fill('ma')
  await expect(suggested(page)).toHaveCount(5)
  await expect(suggested(page).first()).toBeInViewport({ ratio: 1 })
  expect(await cut()).toEqual([])

  await guess(page, 'Moise Kean', oneOfEach.name)
  await expect(page.getByRole('heading', { name: 'Indovinato al 2° tentativo' })).toBeFocused()
  await expect(clueRows(page)).toHaveText(['Piede destro', 'Età 25 anni (1999)', 'Nazionalità Bosnia ed Erzegovina', 'Numero di maglia 33', 'Squadra Venezia'], { useInnerText: true })
  await expect(page.locator('.shirt')).toBeHidden()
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
