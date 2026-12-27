<script setup lang="ts">
import { computed, nextTick, onScopeDispose, ref, useTemplateRef, watch } from 'vue'
import PlayerBall from './PlayerBall.vue'
import PlayerCard from './PlayerCard.vue'
import ShareSheet from './ShareSheet.vue'
import { matchingName, suggestions } from './name-search'
import { playerNames, type PlayerChallenge } from './player-challenge'
import { cheer, finalWhistle, flips, groan } from './sound'

const { challenge, date } = defineProps<{ challenge: PlayerChallenge; date: string }>()

const maxAttempts = 6
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)')
const twoColumns = window.matchMedia('(min-width: 761px)')
const progressKey = `giocatore:${challenge.player_id}:${challenge.season}:v1`
const clues = [
  { label: 'Piede', value: challenge.foot },
  // On one line of its panel, with the year below.
  { label: 'Età', value: `${challenge.age}\u00a0anni`, note: `(${challenge.birth_year})`, spoken: `${challenge.age} anni, nato nel ${challenge.birth_year}` },
  { label: 'Nazionalità', value: challenge.nationality },
  { label: 'Numero di maglia', value: challenge.jersey },
  { label: 'Squadra', value: challenge.team.name },
]

const attempts = ref<string[]>([])
const guessed = ref(false)
restoreProgress()
const finished = computed(() => guessed.value || attempts.value.length === maxAttempts)
const wrongNames = computed(() => guessed.value ? attempts.value.slice(0, -1) : attempts.value)
const discovered = computed(() => finished.value ? clues.length : attempts.value.length)
const discoveredBefore = discovered.value
// On two lines it breaks only before «al».
const ending = computed(() => guessed.value ? `Indovinato al\u00a0${attempts.value.length}°\u00a0tentativo` : 'Non indovinato')
const outcome = ref('')

const text = ref('')
const listOpen = ref(false)
const highlighted = ref(-1)
const names = computed(() => playerNames.filter(name => !attempts.value.includes(name)))
const options = computed(() => listOpen.value ? suggestions(text.value, names.value) : [])
const validName = computed(() => matchingName(text.value, names.value))
// Why the list stays empty and «Invia» off.
const alreadyTried = computed(() => suggestions(text.value, attempts.value).length > 0 && suggestions(text.value, names.value).length === 0)

const playArea = useTemplateRef<HTMLFormElement>('playArea')
const field = useTemplateRef<HTMLInputElement>('field')
const result = useTemplateRef<HTMLDivElement>('result')
const heading = useTemplateRef<HTMLHeadingElement>('heading')
const ball = useTemplateRef<InstanceType<typeof PlayerBall>>('ball')
const optionList = useTemplateRef<HTMLUListElement>('optionList')
const shareSheet = useTemplateRef<InstanceType<typeof ShareSheet>>('shareSheet')

// On a computer the suggestions open under the field, and in a low window they would end out of sight.
watch(options, async () => {
  await nextTick()
  if (twoColumns.matches) optionList.value?.scrollIntoView({ block: 'nearest' })
})

// A phone's keyboard covers the end of the window, and only the visual viewport knows: the play area stays above it.
const keyboard = ref(0)
const covered = ref(0)
function measureKeyboard() {
  const { offsetTop, height, scale } = window.visualViewport!
  // A page enlarged with the fingers is not covered: it only shows a part of itself.
  keyboard.value = scale > 1 ? 0 : Math.max(0, document.documentElement.clientHeight - height)
  // While the keyboard goes down, Safari gives a negative offset.
  covered.value = Math.max(0, keyboard.value - Math.max(0, offsetTop))
}
for (const event of ['resize', 'scroll']) {
  window.visualViewport!.addEventListener(event, measureKeyboard)
  onScopeDispose(() => window.visualViewport!.removeEventListener(event, measureKeyboard))
}

function restoreProgress() {
  try {
    const saved = JSON.parse(localStorage.getItem(progressKey) ?? 'null')
    const valid = Array.isArray(saved?.attempts) && saved.attempts.length <= maxAttempts
      && saved.attempts.every((name: unknown) => typeof name === 'string')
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

async function play(name: string) {
  // Another tab may have gone further.
  restoreProgress()
  text.value = ''
  if (!finished.value && !attempts.value.includes(name)) {
    attempts.value.push(name)
    guessed.value = name === challenge.name
    saveProgress()
    if (guessed.value && attempts.value.length === 1) finalWhistle(true)
    else if (guessed.value) void cheer()
    else if (finished.value) void groan()
    else {
      const { label, value, spoken = value } = clues[attempts.value.length - 1]
      outcome.value = `Non è ${name}. Indizio: ${label.toLowerCase()} ${spoken}.`
      if (!reducedMotion.matches) flips(['absent'], 0)
    }
  }
  await nextTick()
  // On a phone the play area, and then the result, stay at the bottom of the screen.
  const bar = playArea.value ?? result.value!
  const fixed = getComputedStyle(bar).position === 'sticky'
  if (finished.value) {
    heading.value!.focus({ preventScroll: true })
    if (fixed) window.scrollTo(0, 0)
    else bar.scrollIntoView({ block: 'nearest' })
    return
  }
  const clue = ball.value!.$el.querySelectorAll('li')[discovered.value - 1]
  // scrollIntoView ignores the play area over the clue, and in Safari the keyboard under it too.
  if (fixed) window.scrollBy(0, Math.max(0, clue.getBoundingClientRect().bottom - bar.getBoundingClientRect().top))
  clue.scrollIntoView({ block: 'nearest' })
}

function openShareSheet(event: MouseEvent) {
  // Safari does not focus a button on a click, and closing the sheet gives the focus back to what had it.
  const trigger = event.currentTarget as HTMLButtonElement
  trigger.focus()
  shareSheet.value!.open()
}
</script>

<template>
  <div class="game-layout player-layout" :style="{ '--keyboard': `${keyboard}px`, '--covered': `${covered}px` }">
    <PlayerCard :challenge="challenge" :revealed="finished" />

    <div v-if="finished" ref="result" class="player-ending">
      <h2 ref="heading" tabindex="-1">{{ ending }}<span v-if="!guessed" class="visually-hidden">. Era {{ challenge.name }}</span></h2>
      <button type="button" class="submit" aria-haspopup="dialog" @click="openShareSheet">
        <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
          <path d="M12 3v12M7.5 7.5 12 3l4.5 4.5M7 11H4.5v10h15V11H17" />
        </svg>
        Condividi
      </button>
    </div>
    <!-- A press on a button or a suggestion leaves the focus in the field, so a phone keeps its keyboard open. -->
    <form v-else ref="playArea" class="player-play" @submit.prevent="submitGuess" @mousedown="$event.target !== field && $event.preventDefault()">
      <div class="player-row">
        <div class="player-field">
          <input
            ref="field"
            :value="text"
            type="text"
            placeholder="Chi è?"
            aria-label="Chi è?"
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
          <ul v-show="options.length" id="suggestions" ref="optionList" role="listbox" aria-label="Suggerimenti">
            <li v-for="(name, index) in options" :id="`suggestion-${index}`" :key="name" role="option" :aria-selected="index === highlighted" @click="choose(name)">{{ name }}</li>
          </ul>
        </div>
        <button class="submit" :disabled="!validName">Invia</button>
      </div>
      <p class="player-count">
        <span aria-hidden="true">Tentativo {{ attempts.length + 1 }}/{{ maxAttempts }}</span>
        <!-- Read aloud, 1/6 would be a sixth. -->
        <span class="visually-hidden">Tentativo {{ attempts.length + 1 }} di {{ maxAttempts }}</span>
        <span class="player-tried" role="status">{{ alreadyTried ? 'Già provato' : '' }}</span>
      </p>
      <p class="visually-hidden" aria-live="polite">{{ outcome }}</p>
    </form>

    <PlayerBall ref="ball" :clues="clues" :discovered="discovered" :known="discoveredBefore" :shirt="finished ? challenge : undefined" />
    <!-- Without bullets, Safari needs the role to read the name of the list. -->
    <ul v-if="wrongNames.length" class="tried-names" role="list" aria-label="Nomi già provati">
      <li v-for="name in wrongNames" :key="name"><span aria-hidden="true">×</span> {{ name }}</li>
    </ul>
  </div>
  <ShareSheet v-if="finished" ref="shareSheet" :challenge="challenge" :date="date" />
</template>
