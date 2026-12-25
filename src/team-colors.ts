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

// The variables that .shirt reads in style.css.
export function shirtStyle(palette: ShirtPalette | undefined): Record<string, string | undefined> {
  return {
    '--shirt-color': palette?.color,
    '--shirt-number-color': palette?.text_color,
    '--shirt-accent': palette?.accent_color,
    '--shirt-band-color-1': palette?.band_colors?.[0],
    '--shirt-band-color-2': palette?.band_colors?.[1],
  }
}
