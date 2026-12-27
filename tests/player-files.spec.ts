import { existsSync, readdirSync, readFileSync } from 'node:fs'
import { expect, test } from '@playwright/test'
import { build, type Rolldown } from 'vite'
import schedule from '../src/players/calendar.json' with { type: 'json' }
import challenges from '../src/players/challenges.json' with { type: 'json' }
import names from '../src/players/names.json' with { type: 'json' }
import pictures from '../src/players/pictures.json' with { type: 'json' }
import overrides from '../src/team-shirt-overrides.json' with { type: 'json' }

const fields = [
  'schema_version', 'date', 'player_id', 'name', 'season', 'role', 'appearances', 'starts', 'goals',
  'penalties_scored', 'assists', 'yellow_cards', 'red_cards', 'foot', 'age',
  'birth_year', 'nationality', 'jersey', 'team', 'shirt', 'names',
]
const all: Record<string, (typeof challenges)[keyof typeof challenges]> = challenges
const dates = Object.entries(schedule).filter(([, key]) => key in all).map(([date]) => date).sort()
const challengeOf = (date: string) => all[(schedule as Record<string, string>)[date]!]!

function palettes() {
  const folder = 'src/strikerapi/team-colors'
  const imported = existsSync(folder) ? readdirSync(folder).map(file => JSON.parse(readFileSync(`${folder}/${file}`, 'utf8'))) : []
  return new Map<string, Record<string, unknown>>([
    ...imported.map(palette => [palette.team_id, palette] as const),
    ...Object.entries(overrides),
  ])
}

test('la build pubblica l’indice e la sfida di Identikit di ogni data', async ({ isMobile }) => {
  test.skip(isMobile, 'I file non dipendono dal dispositivo')
  const { output } = await build({ logLevel: 'silent', build: { write: false } }) as Rolldown.RolldownOutput
  const files = new Map(output.flatMap(file => file.type === 'asset' && file.fileName.startsWith('giocatore/')
    ? [[file.fileName.slice('giocatore/'.length), JSON.parse(String(file.source))]]
    : []))

  expect(dates.length).toBeGreaterThan(0)
  expect(files.get('index.json')).toEqual({ schema_version: 1, dates })
  expect([...files.keys()].sort()).toEqual([...dates.map(date => `${date}.json`), 'index.json'])

  const colors = palettes()
  for (const date of dates) {
    const file = files.get(`${date}.json`)
    const expected = challengeOf(date)
    expect(Object.keys(file).sort()).toEqual([...fields].sort())
    expect(file).toMatchObject({ ...expected, schema_version: 1, date, names })
    expect(file.names).toContain(file.name)
    const palette = colors.get(expected.team.team_id)
    expect(file.shirt).toEqual(palette ? {
      color: palette.color,
      text_color: palette.text_color,
      accent_color: palette.accent_color,
      pattern: palette.pattern,
      band_colors: palette.band_colors,
    } : null)
  }
})

test('la build produce la pagina di Identikit, senza le partite di Missing XI', async ({ isMobile }) => {
  test.skip(isMobile, 'I file non dipendono dal dispositivo')
  const { output } = await build({ logLevel: 'silent', build: { write: false } }) as Rolldown.RolldownOutput
  // The HTML names every script of its page: the entry and the preloaded chunks.
  const matchesIn = (page: string) => {
    const html = output.find(file => file.fileName === page)
    const source = html?.type === 'asset' ? String(html.source) : ''
    const modules = output.flatMap(file => file.type === 'chunk' && source.includes(file.fileName) ? file.moduleIds : [])
    expect(modules).not.toEqual([])
    return modules.filter(id => /\/strikerapi(\.ts|\/game-)/.test(id))
  }
  expect(matchesIn('index.html')).not.toEqual([])
  expect(matchesIn('identikit/index.html')).toEqual([])
})

test('ogni sfida di Identikit ha la sua figura, con i numeri di adesso', async ({ isMobile }) => {
  test.skip(isMobile, 'I file non dipendono dal dispositivo')
  const drawn = ['role', 'season', 'appearances', 'starts', 'goals', 'penalties_scored', 'assists', 'yellow_cards', 'red_cards'] as const
  expect(pictures).toEqual(Object.fromEntries(Object.entries(challenges).map(([key, challenge]) => [key, drawn.map(field => challenge[field])])))
  const files = Object.values(challenges).map(({ player_id, season }) => `${player_id}-${season}.png`)
  expect(readdirSync('public/identikit/figure').filter(file => file.endsWith('.png')).sort()).toEqual(files.sort())
  for (const file of files) {
    const png = readFileSync(`public/identikit/figure/${file}`)
    // Width and height, in the first chunk of a PNG.
    expect([png.readUInt32BE(16), png.readUInt32BE(20)]).toEqual([1200, 630])
    // What WhatsApp accepts.
    expect(png.length).toBeLessThan(600 * 1024)
  }
})

test('ogni data ha la sua pagina, con la figura della sfida e senza il nome', async ({ isMobile }) => {
  test.skip(isMobile, 'I file non dipendono dal dispositivo')
  const { output } = await build({ logLevel: 'silent', build: { write: false } }) as Rolldown.RolldownOutput
  const pages = new Map(output.flatMap(file => file.type === 'asset' && file.fileName.startsWith('identikit/')
    ? [[file.fileName.slice('identikit/'.length), String(file.source)]]
    : []))
  // Without its challenge too: a link already sent has to find its page.
  expect([...pages.keys()].sort()).toEqual([...Object.keys(schedule).sort().map(date => `${date}/index.html`), 'index.html'])

  for (const date of dates) {
    const page = pages.get(`${date}/index.html`)!
    const expected = challengeOf(date)
    const meta = (property: string) => page.match(new RegExp(`<meta property="${property}" content="([^"]*)"`))?.[1]
    const picture = `/identikit/figure/${expected.player_id}-${expected.season}.png`
    expect(meta('og:url')).toBe(`https://golgames.app/identikit/${date}/`)
    expect(meta('og:image')).toBe(`https://golgames.app${picture}`)
    expect(existsSync(`public${picture}`)).toBe(true)
    expect([meta('og:image:width'), meta('og:image:height')]).toEqual(['1200', '630'])
    expect(meta('og:image:alt')).toMatch(new RegExp(`^${expected.role}, stagione ${expected.season}\\. .+\\. Chi è\\?$`, 'i'))
    expect(page).not.toContain(expected.name)
  }
  expect(pages.get('index.html')).toContain('<meta property="og:image" content="https://golgames.app/identikit.jpg" />')
  expect(existsSync('public/identikit.jpg')).toBe(true)
})

test('il link di una data apre quella sfida, e una data vecchia quella del giorno', async ({ page, isMobile }) => {
  const { output } = await build({ logLevel: 'silent', build: { write: false } }) as Rolldown.RolldownOutput
  await page.route('https://golgames.app/**', route => {
    const name = new URL(route.request().url()).pathname.slice(1).replace(/\/$/, '/index.html')
    const file = output.find(({ fileName }) => fileName === name)
    // A build in memory leaves out the files of public/.
    return route.fulfill(file ? {
      contentType: name.endsWith('.js') ? 'text/javascript' : name.endsWith('.css') ? 'text/css' : 'text/html',
      body: file.type === 'asset' ? String(file.source) : file.code,
    } : { path: `public/${name}` })
  })
  const errors: Error[] = []
  page.on('pageerror', error => errors.push(error))
  const [oldest, dayBefore, linked, today] = [0, -4, -3, -1].map(index => dates.at(index)!)
  await page.clock.setFixedTime(new Date(`${today}T12:00:00Z`))

  const calendar = page.getByRole('navigation', { name: 'Calendario delle sfide' })
  const activeDate = calendar.locator('[aria-current="page"] time')
  const showsChallenge = async (date: string) => {
    await expect(activeDate).toHaveAttribute('datetime', date)
    const { role, season, appearances, goals } = challengeOf(date)
    await expect(page.getByRole('img', { name: `${role}, stagione ${season}. ${appearances} presenze, ${goals} gol` })).toBeVisible()
  }
  for (const date of [oldest, today]) {
    await page.goto(`https://golgames.app/identikit/${date}/`)
    await expect(page).toHaveURL(`https://golgames.app/identikit/?giorno=${date}`)
    await expect(activeDate).toHaveText('Oggi')
    await showsChallenge(today)
  }

  await page.goto(`https://golgames.app/identikit/${linked}/?fbclid=prova`)
  await expect(page).toHaveURL(`https://golgames.app/identikit/?giorno=${linked}`)
  await showsChallenge(linked)
  await (isMobile
    ? calendar.getByRole('link', { name: 'Giorno precedente' })
    : calendar.locator(`a:has(time)[href="?giorno=${dayBefore}"]`)).click()
  await showsChallenge(dayBefore)
  expect(errors).toEqual([])
})
