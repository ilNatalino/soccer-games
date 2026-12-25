<script setup lang="ts">
import { computed } from 'vue'
import type { PlayerChallenge } from './player-challenge'
import { shirtStyle, teamColors } from './team-colors'

const { challenge, revealed } = defineProps<{ challenge: PlayerChallenge; revealed: boolean }>()

const title = computed(() => revealed ? challenge.name : challenge.role[0].toUpperCase() + challenge.role.slice(1))
const palette = computed(() => revealed ? teamColors.get(challenge.team.team_id) : undefined)
const onPenalties = challenge.penalties_scored > 0 ? `${challenge.penalties_scored} su rigore` : ''
const bonus = new Intl.NumberFormat('it-IT', { signDisplay: 'always' }).format(challenge.bonus)
const perGame = `${new Intl.NumberFormat('it-IT').format(challenge.bonus_per_game)} a partita`

const count = (number: number, one: string, many: string) => `${number} ${number === 1 ? one : many}`
const spokenNumbers = [
  `${challenge.appearances} presenze`,
  `${challenge.goals} gol${onPenalties && ` di cui ${onPenalties}`}`,
  `${challenge.assists} assist`,
  count(challenge.yellow_cards, 'giallo', 'gialli'),
  count(challenge.red_cards, 'rosso', 'rossi'),
  count(challenge.penalties_missed, 'rigore sbagliato', 'rigori sbagliati'),
].join(', ')
</script>

<template>
  <div class="player-card" role="img" :aria-label="`${title}, stagione ${challenge.season}. ${spokenNumbers}. Bonus e malus: ${bonus.replace('+', 'più ')}, ${perGame}.`">
    <div class="player-identity">
      <span class="shirt-icon">
        <span class="shirt" :data-pattern="palette?.pattern" :style="shirtStyle(palette)">{{ revealed ? challenge.jersey : '?' }}</span>
      </span>
      <p><strong>{{ title }}</strong> Stagione {{ challenge.season }}</p>
    </div>
    <div class="player-stats">
      <p><strong>{{ challenge.appearances }}</strong> presenze</p>
      <p><strong>{{ challenge.goals }}</strong> gol <small v-if="onPenalties">{{ onPenalties }}</small></p>
      <p><strong>{{ challenge.assists }}</strong> assist</p>
      <p><strong>{{ challenge.yellow_cards }}</strong> gialli</p>
      <p><strong>{{ challenge.red_cards }}</strong> rossi</p>
      <p><strong>{{ challenge.penalties_missed }}</strong> rigori sbagliati</p>
    </div>
    <p class="player-bonus">Bonus e malus <span><b>{{ bonus }}</b> · {{ perGame }}</span></p>
  </div>
</template>
