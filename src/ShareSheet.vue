<script setup lang="ts">
import { ref, useTemplateRef } from 'vue'
import { picturePath, spokenCard, type PlayerChallenge } from './player-challenge'

const { challenge, date } = defineProps<{ challenge: PlayerChallenge; date: string }>()

const link = `https://golgames.app/identikit/${date}/`
const canShare = 'share' in navigator
const dialog = useTemplateRef<HTMLDialogElement>('dialog')
const outcome = ref('')
let outcomeTimer: number | undefined

defineExpose({ open: () => dialog.value!.showModal() })

async function share() {
  try {
    await navigator.share({ url: link })
  } catch {
    // Who changes their mind has made no mistake, and the link can always be copied.
  }
}

async function copy() {
  try {
    await navigator.clipboard.writeText(link)
    outcome.value = 'Copiato'
  } catch {
    outcome.value = 'Copia non riuscita'
  }
  window.clearTimeout(outcomeTimer)
  outcomeTimer = window.setTimeout(() => { outcome.value = '' }, 2000)
}
</script>

<template>
  <!-- Its content fills it, so a click on the dialog itself is outside. The second one of a double click on «Condividi» does not count. -->
  <dialog ref="dialog" class="share-sheet" aria-labelledby="share-title" @click.self="$event.detail < 2 && dialog!.close()">
    <div>
      <div class="share-head">
        <h2 id="share-title">Vediamo se lo sa un amico</h2>
        <button type="button" aria-label="Chiudi" @click="dialog!.close()">
          <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true">
            <path d="m5 5 14 14m0-14L5 19" />
          </svg>
        </button>
      </div>
      <!-- A picture that is missing is only transparent: a screen reader still finds its words. -->
      <div class="share-picture">
        <img :src="picturePath(challenge)" :alt="`${spokenCard(challenge, false)} Chi è?`" @error="($event.target as HTMLImageElement).style.opacity = '0'" />
      </div>
      <div class="share-buttons">
        <button v-if="canShare" type="button" class="submit" autofocus @click="share">
          <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
            <path d="M12 3v12M7.5 7.5 12 3l4.5 4.5M7 11H4.5v10h15V11H17" />
          </svg>
          Condividi
        </button>
        <button type="button" :class="canShare ? 'secondary' : 'submit'" :autofocus="!canShare" @click="copy">{{ outcome || 'Copia il link' }}</button>
      </div>
      <p class="visually-hidden" aria-live="polite">{{ outcome }}</p>
    </div>
  </dialog>
</template>
