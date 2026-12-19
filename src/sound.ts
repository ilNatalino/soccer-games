import { ref, watch } from 'vue'
import type { Feedback } from './wordle'

const storageKey = 'missing-xi:suoni'
const clipNames = ['fischio', 'yeah', 'ohhh', 'boato'] as const
type Clip = (typeof clipNames)[number]

export const soundOn = ref(readPreference())
watch(soundOn, on => {
  try {
    localStorage.setItem(storageKey, on ? 'on' : 'off')
  } catch {
    // The toggle still works for this visit without storage.
  }
  if (on) tac()
})

let context: AudioContext | undefined
let clips: Map<Clip, Promise<AudioBuffer | undefined>> | undefined

function readPreference() {
  try {
    return localStorage.getItem(storageKey) !== 'off'
  } catch {
    return true
  }
}

// Created on the first sound, which always follows a tap or key press, so browsers allow it.
function audio() {
  if (!soundOn.value) return
  try {
    if (!context) {
      // 'ambient' honours the iPhone silent switch and mixes with the player's music.
      const session = (navigator as Navigator & { audioSession?: { type: string } }).audioSession
      if (session) session.type = 'ambient'
      context = new AudioContext()
      const ctx = context
      clips = new Map(clipNames.map(name => [name, fetch(`/sounds/${name}.m4a`)
        .then(response => response.arrayBuffer())
        .then(data => ctx.decodeAudioData(data))
        .catch(() => undefined)]))
    }
    if (context.state === 'suspended') void context.resume()
    return context
  } catch {
    return undefined
  }
}

function tone(ctx: AudioContext, at: number, type: OscillatorType, frequency: number, volume: number, length: number) {
  const oscillator = new OscillatorNode(ctx, { type, frequency })
  const gain = new GainNode(ctx, { gain: 0 })
  gain.gain.setValueAtTime(volume, at)
  gain.gain.exponentialRampToValueAtTime(0.0001, at + length)
  oscillator.connect(gain).connect(ctx.destination)
  oscillator.start(at)
  oscillator.stop(at + length)
  return oscillator
}

async function play(name: Clip, volume: number, delay = 0, length?: number) {
  const ctx = audio()
  const buffer = await clips?.get(name)
  if (!ctx || !buffer) return
  const source = new AudioBufferSourceNode(ctx, { buffer })
  source.connect(new GainNode(ctx, { gain: volume })).connect(ctx.destination)
  source.start(ctx.currentTime + delay, 0, length)
}

export function tac() {
  const ctx = audio()
  if (ctx) tone(ctx, ctx.currentTime, 'square', 1700, 0.03, 0.03)
}

/** Schedules one flip per tile, plus a ding on correct letters; returns a function that silences the rest. */
export function flips(feedback: Feedback[], staggerMs: number) {
  const ctx = audio()
  if (!ctx) return () => {}
  const start = ctx.currentTime
  const nodes = feedback.flatMap((result, index) => {
    const at = start + index * staggerMs / 1000
    const flip = tone(ctx, at, 'triangle', 220, 0.06, 0.05)
    return result === 'correct' ? [flip, tone(ctx, at, 'sine', 1320, 0.12, 0.25)] : [flip]
  })
  return () => nodes.forEach(node => node.stop())
}

export const cheer = () => play('yeah', 0.5)
export const groan = () => play('ohhh', 0.5)

/** Two short blasts and a long one; a full 11/11 adds the roar. */
export function finalWhistle(perfect: boolean) {
  void play('fischio', 0.6, 0, 0.22)
  void play('fischio', 0.6, 0.32, 0.22)
  void play('fischio', 0.6, 0.64)
  if (perfect) void play('boato', 0.45, 1.1)
}
