<script setup lang="ts">
import { computed } from 'vue'
import type { PlayerChallenge } from './player-challenge'

const { challenge, revealed } = defineProps<{ challenge: PlayerChallenge; revealed: boolean }>()

const title = computed(() => revealed ? challenge.name : challenge.role[0].toUpperCase() + challenge.role.slice(1))
const bonus = new Intl.NumberFormat('it-IT', { signDisplay: 'always' }).format(challenge.bonus)
const perGame = new Intl.NumberFormat('it-IT').format(challenge.bonus_per_game)

const count = (number: number, one: string, many: string) => `${number} ${number === 1 ? one : many}`
const spokenNumbers = [
  `${challenge.appearances} presenze`,
  `${challenge.goals} gol${challenge.penalties_scored > 0 ? ` di cui ${challenge.penalties_scored} su rigore` : ''}`,
  `${challenge.assists} assist`,
  count(challenge.yellow_cards, 'giallo', 'gialli'),
  count(challenge.red_cards, 'rosso', 'rossi'),
  count(challenge.starts, 'partita da titolare', 'partite da titolare'),
].join(', ')
</script>

<template>
  <div class="player-card" role="img" :aria-label="`${title}, stagione ${challenge.season}. ${spokenNumbers}. Bonus e malus: ${bonus.replace('+', 'più ')}, ${perGame} a partita.`">
    <p class="player-title"><strong>{{ title }}</strong> <span>Stagione {{ challenge.season }}</span></p>
    <div class="player-stats">
      <p><b>{{ challenge.appearances }}</b> presenze</p>
      <p><b>{{ challenge.starts }}</b> da titolare</p>
      <p><b>{{ challenge.goals }}</b> gol</p>
      <p><b>{{ challenge.penalties_scored }}</b> su rigore</p>
      <p><b>{{ challenge.assists }}</b> assist</p>
      <p class="player-bookings">
        <i :class="{ double: challenge.yellow_cards > 9 }">{{ challenge.yellow_cards }}</i> <i>{{ challenge.red_cards }}</i>
        <span>gialli</span> <span>rossi</span>
      </p>
      <p><b>{{ bonus }}</b> bonus</p>
      <p><b>{{ perGame }}</b> a partita</p>
    </div>
  </div>
</template>
