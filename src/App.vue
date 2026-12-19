<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue'
import ChallengeCalendar from './ChallengeCalendar.vue'
import Game from './Game.vue'
import { derby } from './derby'
import schedule from './calendar.json'
import { strikerMatches } from './strikerapi'
import { soundOn } from './sound'
import './style.css'

const timeZone = 'Europe/Rome'
const romeDate = new Intl.DateTimeFormat('en-GB', {
  timeZone, year: 'numeric', month: '2-digit', day: '2-digit',
})
const romeOffset = new Intl.DateTimeFormat('en-GB', { timeZone, timeZoneName: 'longOffset' })
const queries = new URLSearchParams(window.location.search)
const isDemo = queries.get('partita') === 'demo'
const requestedDate = queries.get('giorno')
const matchIds: Readonly<Partial<Record<string, string>>> = schedule
const matches = new Map(strikerMatches.map(match => [match.game.game_id, match]))
const today = ref(dateInRome(new Date()))
const days = computed(() => Array.from({ length: 8 }, (_, offset) => shiftDate(today.value, -offset)))
const selectedDate = computed(() => requestedDate && days.value.includes(requestedDate) ? requestedDate : today.value)
const match = computed(() => {
  if (isDemo) return derby
  const gameId = matchIds[selectedDate.value]
  return gameId === undefined ? undefined : matches.get(gameId)
})

let midnightTimer: number | undefined

function dateInRome(date: Date) {
  const { year, month, day } = Object.fromEntries(romeDate.formatToParts(date).map(({ type, value }) => [type, value]))
  return `${year}-${month}-${day}`
}

function shiftDate(date: string, days: number) {
  const utc = new Date(`${date}T00:00:00Z`)
  utc.setUTCDate(utc.getUTCDate() + days)
  return utc.toISOString().slice(0, 10)
}

function refreshToday() {
  window.clearTimeout(midnightTimer)
  const now = new Date()
  today.value = dateInRome(now)
  const nextDayStart = `${shiftDate(today.value, 1)}T00:00:00`
  const offset = romeOffset.formatToParts(new Date(`${nextDayStart}Z`))
    .find(({ type }) => type === 'timeZoneName')!.value.slice(3)
  const nextMidnight = Date.parse(`${nextDayStart}${offset}`)
  midnightTimer = window.setTimeout(refreshToday, nextMidnight - now.getTime())
}

onMounted(() => {
  if (isDemo) return
  refreshToday()
  window.addEventListener('pageshow', refreshToday)
  document.addEventListener('visibilitychange', refreshToday)
})

onUnmounted(() => {
  window.clearTimeout(midnightTimer)
  window.removeEventListener('pageshow', refreshToday)
  document.removeEventListener('visibilitychange', refreshToday)
})
</script>

<template>
  <header class="masthead">
    <a href="/" class="wordmark" aria-label="Missing XI, inizio">MISSING <b>XI</b></a>
    <span>Il calcio, a memoria.</span>
    <button type="button" class="sound-toggle" :aria-label="soundOn ? 'Disattiva suoni' : 'Attiva suoni'" @click="soundOn = !soundOn">
      <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
        <path d="M4 9h4l5-4v14l-5-4H4z" fill="currentColor" />
        <path v-if="soundOn" d="M16.5 8.5a5 5 0 0 1 0 7M19 6a8.5 8.5 0 0 1 0 12" />
        <path v-else d="m17 9 5 6m0-6-5 6" />
      </svg>
    </button>
  </header>

  <main>
    <Game v-if="match" :key="selectedDate" :match="match">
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
