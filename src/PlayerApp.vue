<script setup lang="ts">
import { computed } from 'vue'
import ChallengeCalendar from './ChallengeCalendar.vue'
import Masthead from './Masthead.vue'
import PlayerGame from './PlayerGame.vue'
import { useChallengeDay } from './challenge-day'
import { playerChallenge } from './player-challenge'
import './style.css'
import './player.css'

const { today, days, selectedDate } = useChallengeDay()
const challenge = computed(() => playerChallenge(selectedDate.value))
</script>

<template>
  <Masthead game="giocatore" />

  <main :key="selectedDate">
    <h1 class="visually-hidden">Identikit</h1>
    <ChallengeCalendar :days="days" :today="today" :selected-date="selectedDate" />
    <p class="visually-hidden">Indovina il calciatore dai numeri di una sua stagione. A&nbsp;ogni errore arriva un indizio.</p>
    <PlayerGame v-if="challenge" :challenge="challenge" :date="selectedDate" />
    <h2 v-else class="challenge-unavailable">Sfida non disponibile</h2>
  </main>
</template>
