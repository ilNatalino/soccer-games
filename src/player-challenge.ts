import calendar from './players/calendar.json'
import challenges from './players/challenges.json'
import names from './players/names.json'

export interface PlayerChallenge {
  player_id: string
  name: string
  season: string
  role: string
  appearances: number
  starts: number
  goals: number
  penalties_scored: number
  assists: number
  yellow_cards: number
  red_cards: number
  bonus: number
  bonus_per_game: number
  foot: string
  age: number
  birth_year: number
  nationality: string
  jersey: string
  team: { team_id: string; name: string }
}

export const playerNames: string[] = names

const schedule: Record<string, string> = calendar
const byKey: Record<string, PlayerChallenge> = challenges

export function playerChallenge(date: string): PlayerChallenge | undefined {
  return byKey[schedule[date]!]
}
