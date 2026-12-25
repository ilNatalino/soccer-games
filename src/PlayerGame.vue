<script setup lang="ts">
import PlayerCard from './PlayerCard.vue'
import type { PlayerChallenge } from './player-challenge'

defineProps<{ challenge: PlayerChallenge }>()

const clues = ['Piede', 'Età', 'Nazionalità', 'Maglia', 'Squadra']
</script>

<template>
  <div class="game-layout player-layout">
    <PlayerCard :challenge="challenge" :revealed="false" />
    <ul class="clues" aria-label="Indizi">
      <li v-for="clue in clues" :key="clue">
        <span aria-hidden="true">{{ clue }}</span>
        <span class="letter absent" role="img" :aria-label="`${clue}: da scoprire`">?</span>
      </li>
    </ul>
  </div>
</template>
