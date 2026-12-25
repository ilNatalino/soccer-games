<script setup lang="ts">
import { computed, nextTick, ref, useTemplateRef } from 'vue'
import PlayerCard from './PlayerCard.vue'
import { matchingName, suggestions } from './name-search'
import { playerNames, type PlayerChallenge } from './player-challenge'
import { cheer, finalWhistle, flips, groan } from './sound'

const { challenge } = defineProps<{ challenge: PlayerChallenge }>()

const maxAttempts = 6
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)')
const progressKey = `giocatore:${challenge.player_id}:${challenge.season}:v1`
const clues = [
  { label: 'Piede', value: challenge.foot },
  { label: 'Età', value: `${challenge.age} anni (${challenge.birth_year})`, spoken: `${challenge.age} anni, nato nel ${challenge.birth_year}` },
  { label: 'Nazionalità', value: challenge.nationality },
  { label: 'Numero di maglia', value: challenge.jersey },
  { label: 'Squadra', value: challenge.team.name },
]

// The names sent, or null for a «Passa».
const attempts = ref<(string | null)[]>([])
const guessed = ref(false)
restoreProgress()
const finished = computed(() => guessed.value || attempts.value.length === maxAttempts)
const wrongNames = computed(() => (guessed.value ? attempts.value.slice(0, -1) : attempts.value).filter(name => name !== null))
const discovered = computed(() => finished.value ? clues.length : attempts.value.length)
const discoveredBefore = discovered.value
const ending = computed(() => {
  const count = attempts.value.length
  if (!guessed.value) return { title: 'Ti è sfuggito', sentence: `Era ${challenge.name}.` }
  if (count === 1) return { title: 'Al primo colpo!', sentence: 'Ti sono bastati i numeri.' }
  return { title: count <= 3 ? 'Occhio da osservatore' : 'Ci sei arrivato', sentence: `Indovinato al ${count}° tentativo.` }
})
const outcome = ref('')

const text = ref('')
const listOpen = ref(false)
const highlighted = ref(-1)
const names = computed(() => playerNames.filter(name => !attempts.value.includes(name)))
const options = computed(() => listOpen.value ? suggestions(text.value, names.value) : [])
const validName = computed(() => matchingName(text.value, names.value))

const playArea = useTemplateRef<HTMLFormElement>('playArea')
const field = useTemplateRef<HTMLInputElement>('field')
const heading = useTemplateRef<HTMLHeadingElement>('heading')
const clueList = useTemplateRef<HTMLUListElement>('clueList')

function restoreProgress() {
  try {
    const saved = JSON.parse(localStorage.getItem(progressKey) ?? 'null')
    const valid = Array.isArray(saved?.attempts) && saved.attempts.length <= maxAttempts
      && saved.attempts.every((name: unknown) => name === null || typeof name === 'string')
      && typeof saved.guessed === 'boolean' && (!saved.guessed || saved.attempts.length > 0)
    // The storage falls behind this tab when a save fails.
    if (!valid || saved.attempts.length < attempts.value.length) return
    attempts.value = saved.attempts
    guessed.value = saved.guessed
  } catch {
    // Unavailable storage or an unreadable save should still let the page open.
  }
}

function saveProgress() {
  try {
    localStorage.setItem(progressKey, JSON.stringify({ attempts: attempts.value, guessed: guessed.value }))
  } catch {
    // Let the current game continue if the browser blocks storage or runs out of space.
  }
}

function edit(event: Event) {
  text.value = (event.target as HTMLInputElement).value
  openList()
}

function openList() {
  listOpen.value = true
  highlighted.value = -1
}

function choose(name: string) {
  text.value = name
  listOpen.value = false
}

function pressKey(event: KeyboardEvent) {
  const count = options.value.length
  if (event.key === 'ArrowDown' && !listOpen.value) openList()
  else if (count === 0) return
  else if (event.key === 'ArrowDown') highlighted.value = (highlighted.value + 1) % count
  else if (event.key === 'ArrowUp') highlighted.value = (highlighted.value > 0 ? highlighted.value : count) - 1
  else if (event.key === 'Escape') listOpen.value = false
  else if (event.key === 'Enter' && highlighted.value >= 0) choose(options.value[highlighted.value])
  else if (event.key === 'Enter' && !validName.value && count === 1) choose(options.value[0])
  // The form sends a valid name by itself.
  else return
  event.preventDefault()
}

function submitGuess() {
  // Without the text «Invia» goes off, and would lose the focus.
  field.value?.focus()
  if (validName.value) return play(validName.value)
}

async function play(name: string | null) {
  const shown = attempts.value.length
  // Another tab may have gone further.
  restoreProgress()
  text.value = ''
  // A «Passa» only asks for the next clue: it costs nothing when the other tab has already uncovered it.
  const known = name === null ? attempts.value.length > shown : attempts.value.includes(name)
  if (!finished.value && !known) {
    attempts.value.push(name)
    guessed.value = name === challenge.name
    saveProgress()
    if (guessed.value && attempts.value.length === 1) finalWhistle(true)
    else if (guessed.value) void cheer()
    else if (finished.value) void groan()
    else {
      const { label, value, spoken = value } = clues[attempts.value.length - 1]
      outcome.value = `${name ? `Non è ${name}. ` : ''}Indizio: ${label.toLowerCase()} ${spoken}.`
      if (!reducedMotion.matches) flips(['absent'], 0)
    }
  }
  await nextTick()
  heading.value?.focus({ preventScroll: true })
  const news = heading.value ?? clueList.value!.children[discovered.value - 1]
  news.scrollIntoView({ block: 'nearest' })
  // On a phone the play area can still cover the clue: scrollIntoView ignores it, and in Safari the keyboard under it too.
  if (playArea.value && getComputedStyle(playArea.value).position === 'sticky') {
    const hidden = news.getBoundingClientRect().bottom - playArea.value.getBoundingClientRect().top
    if (hidden > 0) window.scrollBy(0, hidden)
  }
}
</script>

<template>
  <div class="game-layout player-layout">
    <PlayerCard :challenge="challenge" :revealed="finished" />

    <div v-if="finished" class="player-ending">
      <h2 ref="heading" tabindex="-1" aria-describedby="ending">{{ ending.title }}</h2>
      <p id="ending">{{ ending.sentence }}</p>
    </div>
    <!-- A press on a button or a suggestion leaves the focus in the field, so a phone keeps its keyboard open. -->
    <form v-else ref="playArea" class="player-play" @submit.prevent="submitGuess" @mousedown="$event.target !== field && $event.preventDefault()">
      <label for="guess">Chi è?</label>
      <div class="player-row">
        <div class="player-field">
          <input
            id="guess"
            ref="field"
            :value="text"
            type="text"
            role="combobox"
            aria-autocomplete="list"
            aria-controls="suggestions"
            :aria-expanded="options.length > 0"
            :aria-activedescendant="options[highlighted] && `suggestion-${highlighted}`"
            autocomplete="off"
            autocapitalize="words"
            autocorrect="off"
            :spellcheck="false"
            enterkeyhint="send"
            @input="edit"
            @keydown="pressKey"
            @focus="openList"
            @blur="listOpen = false"
          />
          <ul v-show="options.length" id="suggestions" role="listbox" aria-label="Suggerimenti">
            <li v-for="(name, index) in options" :id="`suggestion-${index}`" :key="name" role="option" :aria-selected="index === highlighted" @click="choose(name)">{{ name }}</li>
          </ul>
        </div>
        <button class="submit" :disabled="!validName">Invia</button>
      </div>
      <div class="player-row">
        <p>Tentativo {{ attempts.length + 1 }} di {{ maxAttempts }}</p>
        <button type="button" class="secondary" @click="play(null)">{{ attempts.length === maxAttempts - 1 ? 'Mostra il nome' : 'Passa' }}</button>
      </div>
      <p class="visually-hidden" aria-live="polite">{{ outcome }}</p>
    </form>

    <ul ref="clueList" class="clues" aria-label="Indizi">
      <li v-for="({ label, value }, index) in clues" :key="label">
        <span :aria-hidden="index >= discovered || undefined">{{ label }}</span>
        <span v-if="index < discovered" class="clue-value" :class="{ turning: index >= discoveredBefore }">{{ value }}</span>
        <span v-else class="letter absent" role="img" :aria-label="`${label}: da scoprire`">?</span>
      </li>
    </ul>
    <!-- Without bullets, Safari needs the role to read the name of the list. -->
    <ul v-if="wrongNames.length" class="tried-names" role="list" aria-label="Nomi già provati">
      <li v-for="name in wrongNames" :key="name"><span aria-hidden="true">×</span> {{ name }}</li>
    </ul>
  </div>
</template>
