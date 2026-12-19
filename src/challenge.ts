import { orderStarters, quizPlayerName, teamColors, type StrikerMatch } from './strikerapi'

export type Role = 'portiere' | 'difensore' | 'centrocampista' | 'trequartista' | 'attaccante'

export function letters(text: string) {
  return text.normalize('NFD').replace(/\p{M}/gu, '').toUpperCase().replace(/[^A-Z]/g, '')
}

export function namePattern(name: string) {
  return name.trim().split(/\s+/).map(letters).join(' ')
}

// The rules of a challenge, shared by the site and the published challenge files.
export function challenge(match: StrikerMatch) {
  const { game } = match
  const quizSide = match.quiz_side ?? 'away'
  const team = game[quizSide]
  const lineup = match.lineups.find(entry => entry.team_id === team.team_id)!
  const isDemo = game.game_id === 'demo'
  const palette = teamColors.get(lineup.team_id === 'inter' ? '110' : lineup.team_id)
  const starters = orderStarters(lineup.starting_xi)
  let offset = 0
  const lines = [1, ...lineup.formation.split('-').map(Number)].map((size, row, rows) => {
    const players = starters.slice(offset, offset + size).map(player => {
      const preferredName = isDemo ? player.name : quizPlayerName(lineup.team_id, player)
      return { player, name: letters(preferredName) ? preferredName : player.name }
    })
    offset += size
    const role: Role = row === 0 ? 'portiere'
      : row === 1 ? 'difensore'
        : row === rows.length - 1 ? 'attaccante'
          : row === rows.length - 2 && size === 1 ? 'trequartista' : 'centrocampista'
    return { role, row, players }
  })
  return { quizSide, team, lineup, isDemo, palette, lines }
}
