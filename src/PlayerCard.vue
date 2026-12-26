<script setup lang="ts">
import { cardTitle, spokenCard, type PlayerChallenge } from './player-challenge'

defineProps<{ challenge: PlayerChallenge; revealed: boolean }>()
</script>

<template>
  <div class="player-card" role="img" :aria-label="spokenCard(challenge, revealed)">
    <p class="player-title"><strong>{{ cardTitle(challenge, revealed) }}</strong> <span>Stagione {{ challenge.season }}</span></p>
    <div class="player-stats">
      <p><b>{{ challenge.appearances }}</b> presenze</p>
      <p><b>{{ challenge.starts }}</b> da titolare</p>
      <p class="player-bookings">
        <i :class="{ double: challenge.yellow_cards > 9 }">{{ challenge.yellow_cards }}</i> <i>{{ challenge.red_cards }}</i>
        <span>gialli</span> <span>rossi</span>
      </p>
      <p><b>{{ challenge.goals }}</b> gol</p>
      <p><b>{{ challenge.penalties_scored }}</b> su rigore</p>
      <p><b>{{ challenge.assists }}</b> assist</p>
    </div>
  </div>
</template>
