import { readdirSync } from 'node:fs'
import { expect, test } from '@playwright/test'
import { build, type Rolldown } from 'vite'
import schedule from '../src/calendar.json' with { type: 'json' }

test('la build pubblica l’indice e la sfida di ogni data già pronta per l’app', async ({ isMobile }) => {
  test.skip(isMobile, 'I file non dipendono dal dispositivo')
  const { output } = await build({ logLevel: 'silent', build: { write: false } }) as Rolldown.RolldownOutput
  const files = new Map(output.flatMap(file => file.type === 'asset' && file.fileName.startsWith('sfide/')
    ? [[file.fileName.slice('sfide/'.length), JSON.parse(String(file.source))]]
    : []))

  const imported = new Set(readdirSync('src/strikerapi').map(file => file.match(/^game-(.+)\.json$/)?.[1]))
  const dates = Object.entries(schedule).filter(([, gameId]) => imported.has(gameId)).map(([date]) => date).sort()
  expect(files.get('index.json')).toEqual({ schema_version: 1, dates })
  expect([...files.keys()].sort()).toEqual([...dates.map(date => `${date}.json`), 'index.json'])

  const derby = files.get('2026-11-22.json')
  expect(derby).toMatchObject({
    schema_version: 1,
    date: '2026-11-22',
    game_id: '278524',
    match_date: '2009-08-29',
    home: { name: 'AC Milan', score: 0 },
    away: { team_id: '110', name: 'Internazionale', score: 4 },
    quiz_side: 'away',
    formation: '4-1-2-1-2',
    shirt: { color: '#00239C', pattern: 'stripes' },
  })
  type Player = { name: string; grid: string; goals: number }
  const lines: { role: string; players: Player[] }[] = derby.lines
  expect(lines.map(line => [line.role, line.players.length])).toEqual([
    ['portiere', 1], ['difensore', 4], ['centrocampista', 1], ['centrocampista', 2], ['trequartista', 1], ['attaccante', 2],
  ])
  expect(lines[0]!.players[0]).toMatchObject({ name: 'Júlio César', grid: 'JULIO CESAR', goals: 0 })
  const players = lines.flatMap(line => line.players)
  expect(players.find(player => player.grid === 'ETOO')).toMatchObject({ name: 'Eto\'o', goals: 0 })
  expect(players.filter(player => player.goals > 0).map(player => [player.name, player.goals]).sort())
    .toEqual([['Maicon', 1], ['Milito', 1], ['Motta', 1], ['Stankovic', 1]])
})
