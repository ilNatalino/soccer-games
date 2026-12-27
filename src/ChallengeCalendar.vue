<script setup lang="ts">
import { computed } from 'vue'

const { days, today, selectedDate } = defineProps<{
  days: string[]
  today: string
  selectedDate: string
}>()

const dayLabel = new Intl.DateTimeFormat('it-IT', {
  timeZone: 'UTC', weekday: 'short', day: 'numeric', month: 'short',
})
const href = (date: string) => date === today ? window.location.pathname : `?giorno=${date}`
// days is newest-first, and at midnight it moves on while selectedDate can stay
const newer = computed(() => days[days.indexOf(selectedDate) - 1])
const older = computed(() => days[days.indexOf(selectedDate) + 1])
</script>

<template>
  <nav class="challenge-picker" aria-label="Calendario delle sfide">
    <a class="challenge-arrow" :href="newer && href(newer)" :aria-hidden="!newer || undefined" aria-label="Giorno successivo">›</a>
    <a
      v-for="date in days"
      :key="date"
      :href="href(date)"
      :aria-current="date === selectedDate ? 'page' : undefined"
    >
      <time :datetime="date">{{ date === today ? 'Oggi' : dayLabel.format(new Date(date)) }}</time>
    </a>
    <a class="challenge-arrow" :href="older && href(older)" :aria-hidden="!older || undefined" aria-label="Giorno precedente">‹</a>
  </nav>
</template>
