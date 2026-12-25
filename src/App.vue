<script setup lang="ts">
import { computed } from 'vue'
import ChallengeCalendar from './ChallengeCalendar.vue'
import Game from './Game.vue'
import Masthead from './Masthead.vue'
import { useChallengeDay } from './challenge-day'
import { derby } from './derby'
import schedule from './calendar.json'
import { strikerMatches } from './strikerapi'
import './style.css'

const isDemo = new URLSearchParams(window.location.search).get('partita') === 'demo'
const matchIds: Readonly<Partial<Record<string, string>>> = schedule
const matches = new Map(strikerMatches.map(match => [match.game.game_id, match]))
const { today, days, selectedDate } = useChallengeDay()
const match = computed(() => {
  if (isDemo) return derby
  const gameId = matchIds[selectedDate.value]
  return gameId === undefined ? undefined : matches.get(gameId)
})
</script>

<template>
  <Masthead game="missing-xi" />

  <main>
    <Game v-if="match" :key="isDemo ? 'demo' : selectedDate" :match="match">
      <template #calendar>
        <ChallengeCalendar v-if="!isDemo" :days="days" :today="today" :selected-date="selectedDate" />
      </template>
    </Game>
    <template v-else>
      <ChallengeCalendar :days="days" :today="today" :selected-date="selectedDate" />
      <h1 class="challenge-unavailable">Sfida non disponibile</h1>
    </template>
  </main>
</template>
