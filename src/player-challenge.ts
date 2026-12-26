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

export function cardTitle(challenge: PlayerChallenge, revealed: boolean): string {
  return revealed ? challenge.name : challenge.role[0].toUpperCase() + challenge.role.slice(1)
}

export function spokenCard(challenge: PlayerChallenge, revealed: boolean): string {
  const count = (number: number, one: string, many: string) => `${number} ${number === 1 ? one : many}`
  const numbers = [
    `${challenge.appearances} presenze`,
    `${challenge.goals} gol${challenge.penalties_scored > 0 ? ` di cui ${challenge.penalties_scored} su rigore` : ''}`,
    `${challenge.assists} assist`,
    count(challenge.yellow_cards, 'giallo', 'gialli'),
    count(challenge.red_cards, 'rosso', 'rossi'),
    count(challenge.starts, 'partita da titolare', 'partite da titolare'),
  ].join(', ')
  return `${cardTitle(challenge, revealed)}, stagione ${challenge.season}. ${numbers}.`
}

export function picturePath(challenge: PlayerChallenge): string {
  return `/identikit/figure/${challenge.player_id}-${challenge.season}.png`
}
