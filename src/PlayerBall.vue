<script setup lang="ts">
import { computed } from 'vue'
import type { PlayerChallenge } from './player-challenge'
import { shirtStyle, teamColors } from './team-colors'

const { clues, discovered, known, shirt } = defineProps<{
  clues: { label: string; value: string; note?: string }[]
  discovered: number
  // Already discovered when the page was opened: these do not turn.
  known: number
  // In the middle of the ball, when the challenge is over.
  shirt?: Pick<PlayerChallenge, 'team' | 'jersey'>
}>()

const palette = computed(() => shirt && teamColors.get(shirt.team.team_id))

// Apple's letters are wider when small: measured at 14px, a text never comes out wider than this.
const ruler = document.createElement('canvas').getContext('2d')!
ruler.font = `800 14px ${getComputedStyle(document.documentElement).fontFamily}`
// In em, with the letter spacing of the values.
const width = (text: string) => ruler.measureText(text).width / 14 - .03 * text.length
const widest = (lines: string[]) => Math.max(...lines.map(line => width(line.trim())))

// More than one word, or a hyphen, make two lines, broken where they come out most even.
function inLines(text: string) {
  const breaks = [...text.matchAll(/ |-/g)].map(({ index }) => [text.slice(0, index + 1), text.slice(index + 1)])
  return breaks.sort((one, other) => widest(one) - widest(other))[0] ?? [text]
}

// Until a clue is discovered not even the width of its value is in the page.
const values = computed(() => clues.slice(0, discovered).map(({ value }) => inLines(value)))
</script>

<template>
  <div class="player-ball">
    <div class="scene">
      <div class="tile">
        <!-- Without bullets, Safari needs the role to read the name of the list. -->
        <ul class="clues" role="list" aria-label="Indizi">
          <li v-for="({ label, note }, index) in clues" :key="label">
            <div class="panel" :class="{ discovered: values[index], turning: values[index] && index >= known }" :role="values[index] ? undefined : 'img'" :aria-label="values[index] ? undefined : `${label}: da scoprire`">
              <span class="clue-label"><span v-for="line in inLines(label)" :key="line">{{ line }}</span></span>
              <b v-if="values[index]" class="clue-value" :class="{ halved: values[index].length > 1 }" :style="{ '--width': widest(values[index]) }">
                <span v-for="line in values[index]" :key="line">{{ line }}</span> <small v-if="note">{{ note }}</small>
              </b>
              <b v-else class="clue-cover">?</b>
            </div>
          </li>
        </ul>
        <div v-if="shirt" class="final-shirt" aria-hidden="true">
          <span class="shirt" :data-pattern="palette?.pattern" :style="shirtStyle(palette)">{{ shirt.jersey }}</span>
        </div>
      </div>
    </div>
  </div>
</template>
