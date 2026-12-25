import teamShirtOverrides from './team-shirt-overrides.json'

export interface ShirtPalette {
  color: string
  text_color?: string
  accent_color?: string
  pattern?: string
  band_colors?: string[]
}

const importedTeamColors = import.meta.glob<ShirtPalette & { team_id: string }>(
  './strikerapi/team-colors/*.json',
  { eager: true, import: 'default' },
)

export const teamColors = new Map<string, ShirtPalette>([
  ...Object.values(importedTeamColors).map(palette => [palette.team_id, palette] as const),
  ...Object.entries(teamShirtOverrides),
])
