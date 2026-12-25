import { expect, test, type Page } from '@playwright/test'

const retegui = {
  player_id: '268703',
  name: 'Mateo Retegui',
  season: '2024-25',
  role: 'attaccante',
  appearances: 36,
  goals: 25,
  penalties_scored: 4,
  penalties_missed: 1,
  assists: 8,
  yellow_cards: 2,
  red_cards: 0,
  bonus: 79,
  bonus_per_game: 2.19,
  foot: 'destro',
  age: 25,
  nationality: 'Italia',
  jersey: '32',
  team: { team_id: '105', name: 'Atalanta' },
}
const oneOfEach = {
  ...retegui,
  name: 'Domen Črnigoj',
  role: 'centrocampista',
  appearances: 25,
  goals: 1,
  penalties_scored: 0,
  penalties_missed: 0,
  assists: 1,
  yellow_cards: 1,
  red_cards: 1,
  bonus: 2.5,
  bonus_per_game: 0.1,
  jersey: '33',
  team: { team_id: 'senza-colori', name: 'Venezia' },
}
const files = {
  calendar: { '2026-11-21': 'oneOfEach', '2026-11-22': 'retegui' },
  challenges: { oneOfEach, retegui },
  names: [oneOfEach.name, retegui.name],
}
const clues = ['Piede', 'Età', 'Nazionalità', 'Maglia', 'Squadra']

test.use({ timezoneId: 'America/New_York' })

test.beforeEach(async ({ page }) => {
  for (const [name, content] of Object.entries(files)) {
    await page.route(url => url.pathname === `/src/players/${name}.json`, route => route.fulfill({
      contentType: 'text/javascript',
      body: `export default ${JSON.stringify(content)}`,
    }))
  }
})

async function open(page: Page, address = '/identikit/') {
  await page.clock.setFixedTime(new Date('2026-11-22T12:00:00Z'))
  await page.goto(address)
}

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
  expect(await page.getByRole('main').innerHTML()).not.toMatch(/Retegui|destro|25 anni|Italia|32|Atalanta/)

  const card = (await playerCard(page).boundingBox())!
  const { x, y } = (await list.boundingBox())!
  if (isMobile) expect(y).toBeGreaterThan(card.y + card.height)
  else expect(x).toBeGreaterThan(card.x + card.width)
})

test('la figurina ha la virgola nei mezzi punti e i rigori segnati solo se ce ne sono', async ({ page }) => {
  await open(page)
  const card = playerCard(page)
  await expect(card).toHaveText('? Attaccante Stagione 2024-25 36 presenze 25 gol 4 su rigore 8 assist 2 gialli 0 rossi 1 rigori sbagliati Bonus e malus +79 · 2,19 a partita', { useInnerText: true })
  await expect(card.locator('.shirt')).toHaveCSS('background-color', 'rgb(83, 97, 118)')

  await open(page, '/identikit/?giorno=2026-11-21')
  await expect(card).toHaveText('? Centrocampista Stagione 2024-25 25 presenze 1 gol 1 assist 1 gialli 1 rossi 0 rigori sbagliati Bonus e malus +2,5 · 0,1 a partita', { useInnerText: true })
})

test('un lettore di schermo sente la figurina in una frase, con i singolari giusti', async ({ page }) => {
  await open(page)
  await expect(playerCard(page)).toHaveAccessibleName('Attaccante, stagione 2024-25. 36 presenze, 25 gol di cui 4 su rigore, 8 assist, 2 gialli, 0 rossi, 1 rigore sbagliato. Bonus e malus: più 79, 2,19 a partita.')

  await open(page, '/identikit/?giorno=2026-11-21')
  await expect(playerCard(page)).toHaveAccessibleName('Centrocampista, stagione 2024-25. 25 presenze, 1 gol, 1 assist, 1 giallo, 1 rosso, 0 rigori sbagliati. Bonus e malus: più 2,5, 0,1 a partita.')
})

test('la figurina scoperta ha il nome, il numero e i colori della squadra', async ({ page }) => {
  // No challenge can end yet, so the revealed card takes the place of the game.
  await page.route(url => url.pathname === '/src/PlayerGame.vue', route => route.fulfill({
    contentType: 'text/javascript',
    body: `
      import PlayerCard from '/src/PlayerCard.vue'
      export default { ...PlayerCard, props: { ...PlayerCard.props, revealed: { type: Boolean, default: true } } }
    `,
  }))
  await open(page)
  const card = playerCard(page)
  const shirt = card.locator('.shirt')
  await expect(card).toContainText('32 Mateo Retegui Stagione 2024-25 36 presenze', { useInnerText: true })
  await expect(card).toHaveAccessibleName(/^Mateo Retegui, stagione 2024-25\. 36 presenze, /)
  await expect(shirt).toHaveCSS('background-color', 'rgb(17, 87, 191)')
  await expect(shirt).toHaveAttribute('data-pattern', 'stripes')

  await open(page, '/identikit/?giorno=2026-11-21')
  await expect(shirt).toHaveText('33')
  await expect(shirt).toHaveCSS('background-color', 'rgb(83, 97, 118)')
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

test('una data senza sfida lo dice e lascia il calendario', async ({ page }) => {
  await open(page, '/identikit/?giorno=2026-11-20')
  await expect(page.getByRole('heading', { name: 'Sfida non disponibile' })).toBeVisible()
  await expect(page.getByRole('heading', { level: 1 })).toHaveCount(1)
  await expect(page.locator('[aria-current="page"] time')).toHaveAttribute('datetime', '2026-11-20')
  await expect(playerCard(page)).toHaveCount(0)
  await expect(page.getByRole('list', { name: 'Indizi' })).toHaveCount(0)
})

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

test('con il testo molto grande i numeri della figurina vanno in colonna e niente resta tagliato', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 640 })
  await open(page, '/identikit/?giorno=2026-11-21')
  const columns = () => page.locator('.player-stats > *').evaluateAll(stats =>
    new Set(stats.map(stat => stat.getBoundingClientRect().x)).size)
  expect(await columns()).toBe(3)

  await page.addStyleTag({ content: ':root { font-size: 200% }' })
  expect(await columns()).toBe(1)
  expect(await fitsTheScreen(page)).toBe(true)
  const cut = await page.locator('.player-card, .clues .letter').evaluateAll(boxes =>
    boxes.filter(box => box.scrollWidth > box.clientWidth || box.scrollHeight > box.clientHeight).length)
  expect(cut).toBe(0)
})

test('non scarica le partite di Missing XI', async ({ page }) => {
  const requests: string[] = []
  page.on('request', request => requests.push(new URL(request.url()).pathname))
  await open(page)
  await expect(page.getByRole('heading', { level: 1 })).toHaveCount(1)
  await page.waitForLoadState('networkidle')
  expect(requests.filter(path => /\/strikerapi(\.ts|\/game-)/.test(path))).toEqual([])
})
