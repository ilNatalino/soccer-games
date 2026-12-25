<script setup lang="ts">
import { soundOn } from './sound'

defineProps<{ game: 'missing-xi' | 'giocatore' }>()
</script>

<template>
  <header class="masthead">
    <nav aria-label="Giochi">
      <a href="/" class="wordmark" aria-label="Missing XI, inizio" :aria-current="game === 'missing-xi' ? 'page' : undefined">MISSING <b>XI</b></a>
      <a href="/identikit/" class="wordmark" aria-label="Identikit, inizio" :aria-current="game === 'giocatore' ? 'page' : undefined">IDENTI<b>KIT</b></a>
    </nav>
    <span>Il calcio, a memoria.</span>
    <button type="button" class="sound-toggle" :aria-label="soundOn ? 'Disattiva suoni' : 'Attiva suoni'" @click="soundOn = !soundOn">
      <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
        <path d="M4 9h4l5-4v14l-5-4H4z" fill="currentColor" />
        <path v-if="soundOn" d="M16.5 8.5a5 5 0 0 1 0 7M19 6a8.5 8.5 0 0 1 0 12" />
        <path v-else d="m17 9 5 6m0-6-5 6" />
      </svg>
    </button>
  </header>
</template>
