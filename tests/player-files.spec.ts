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

  const all: Record<string, (typeof challenges)[keyof typeof challenges]> = challenges
  const dates = Object.entries(schedule).filter(([, key]) => key in all).map(([date]) => date).sort()
  expect(dates.length).toBeGreaterThan(0)
  expect(files.get('index.json')).toEqual({ schema_version: 1, dates })
  expect([...files.keys()].sort()).toEqual([...dates.map(date => `${date}.json`), 'index.json'])

  const colors = palettes()
  for (const date of dates) {
    const file = files.get(`${date}.json`)
    const expected = all[(schedule as Record<string, string>)[date]!]!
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
