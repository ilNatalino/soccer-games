import { existsSync } from 'node:fs'
import schedule from './calendar.json'
import playerSchedule from './players/calendar.json'
import pictures from './players/pictures.json'
import { challenge, namePattern } from './challenge'
import { picturePath, playerChallenge, playerNames, spokenCard } from './player-challenge'
import { strikerMatches, type StrikerTeam } from './strikerapi'
import { teamColors, type ShirtPalette } from './team-colors'

// Bump only when an installed app could no longer read the files; a new optional field keeps it.
const schemaVersion = 1

const team = ({ team_id, name, score }: StrikerTeam) => ({ team_id, name, score })

const shirt = (palette: ShirtPalette | undefined) => palette ? {
  color: palette.color,
  text_color: palette.text_color,
  accent_color: palette.accent_color,
  pattern: palette.pattern,
  band_colors: palette.band_colors,
} : null

const withIndex = (files: Record<string, unknown>) => {
  const dates = Object.keys(files).map(file => file.replace('.json', ''))
  return { 'index.json': { schema_version: schemaVersion, dates }, ...files }
}

// The files published under /sfide/: index.json plus one file per calendar date with an imported match.
export function challengeFiles() {
  const matches = new Map(strikerMatches.map(match => [match.game.game_id, match]))
  const files: Record<string, unknown> = {}
  for (const [date, gameId] of Object.entries(schedule).sort(([a], [b]) => a.localeCompare(b))) {
    const match = matches.get(gameId)
    if (!match) continue
    const { game } = match
    const { quizSide, lineup, palette, lines } = challenge(match)
    files[`${date}.json`] = {
      schema_version: schemaVersion,
      date,
      game_id: game.game_id,
      match_date: game.date,
      home: team(game.home),
      away: team(game.away),
      quiz_side: quizSide,
      formation: lineup.formation,
      shirt: shirt(palette),
      lines: lines.map(({ role, players }) => ({
        role,
        players: players.map(({ player, name }) => ({
          player_id: String(player.player_id),
          jersey: player.jersey,
          name,
          grid: namePattern(name),
          goals: player.goals,
        })),
      })),
    }
  }
  return withIndex(files)
}

// The files published under /giocatore/, one per calendar date whose challenge still exists.
export function playerFiles() {
  const files: Record<string, unknown> = {}
  for (const date of Object.keys(playerSchedule).sort()) {
    const player = playerChallenge(date)
    if (!player) continue
    files[`${date}.json`] = {
      schema_version: schemaVersion,
      date,
      ...player,
      shirt: shirt(teamColors.get(player.team.team_id)),
      names: playerNames,
    }
  }
  return withIndex(files)
}

// The values written on a picture, in the order of scripts/draw_player_pictures.mjs.
const drawn = ['role', 'season', 'appearances', 'starts', 'goals', 'penalties_scored', 'assists', 'yellow_cards', 'red_cards'] as const

// The pages published under /identikit/, one per calendar date: the game's page with that challenge's preview.
export function playerPages(page: string): Record<string, string> {
  const pages: Record<string, string> = {}
  for (const [date, key] of Object.entries(playerSchedule)) {
    // Not a redirect: a chat could follow it, and show the preview of the page without a date.
    const changes: [RegExp, string][] = [[/(?=<\/head>)/, `<script>history.replaceState(null, '', '/identikit/?giorno=${date}')</script>\n`]]
    const player = playerChallenge(date)
    // A rebuild can drop a challenge, but not the links already sent: they keep the preview of the page without a date.
    if (player) {
      const written = (pictures as Record<string, unknown[]>)[key]
      if (String(written) !== String(drawn.map(field => player[field])) || !existsSync(`public${picturePath(player)}`)) {
        throw new Error(`${date}: la figura manca o ha altri numeri, rilancia scripts/draw_player_pictures.mjs`)
      }
      changes.push(
        [/(?<="og:url" content=")[^"]*/, `https://golgames.app/identikit/${date}/`],
        [/(?<="og:image" content=")[^"]*/, `https://golgames.app${picturePath(player)}`],
        [/(?<="og:image:alt" content=")[^"]*/, `${spokenCard(player, false)} Chi è?`],
      )
    }
    let html = page
    for (const [place, text] of changes) {
      // Stops the build, or the wrong picture would reach the chats and nobody would notice.
      if (!place.test(html)) throw new Error(`identikit/index.html: manca ${place}`)
      html = html.replace(place, text)
    }
    pages[date] = html
  }
  return pages
}
