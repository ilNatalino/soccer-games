import { computed, onMounted, onUnmounted, ref } from 'vue'

const timeZone = 'Europe/Rome'
const romeDate = new Intl.DateTimeFormat('en-GB', {
  timeZone, year: 'numeric', month: '2-digit', day: '2-digit',
})
const romeOffset = new Intl.DateTimeFormat('en-GB', { timeZone, timeZoneName: 'longOffset' })

function dateInRome(date: Date) {
  const { year, month, day } = Object.fromEntries(romeDate.formatToParts(date).map(({ type, value }) => [type, value]))
  return `${year}-${month}-${day}`
}

function shiftDate(date: string, days: number) {
  const utc = new Date(`${date}T00:00:00Z`)
  utc.setUTCDate(utc.getUTCDate() + days)
  return utc.toISOString().slice(0, 10)
}

export function useChallengeDay() {
  const requestedDate = new URLSearchParams(window.location.search).get('giorno')
  const today = ref(dateInRome(new Date()))
  const days = computed(() => Array.from({ length: 8 }, (_, offset) => shiftDate(today.value, -offset)))
  const selectedDate = computed(() => requestedDate && days.value.includes(requestedDate) ? requestedDate : today.value)

  let midnightTimer: number | undefined

  function refreshToday() {
    window.clearTimeout(midnightTimer)
    const now = new Date()
    today.value = dateInRome(now)
    const nextDayStart = `${shiftDate(today.value, 1)}T00:00:00`
    const offset = romeOffset.formatToParts(new Date(`${nextDayStart}Z`))
      .find(({ type }) => type === 'timeZoneName')!.value.slice(3)
    const nextMidnight = Date.parse(`${nextDayStart}${offset}`)
    midnightTimer = window.setTimeout(refreshToday, nextMidnight - now.getTime())
  }

  onMounted(() => {
    refreshToday()
    window.addEventListener('pageshow', refreshToday)
    document.addEventListener('visibilitychange', refreshToday)
  })

  onUnmounted(() => {
    window.clearTimeout(midnightTimer)
    window.removeEventListener('pageshow', refreshToday)
    document.removeEventListener('visibilitychange', refreshToday)
  })

  return { today, days, selectedDate }
}
