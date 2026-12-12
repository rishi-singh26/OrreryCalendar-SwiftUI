// Port of the app's `AutoPlaySettings` and `AutoPlayController`.
import { DAY } from './utcDay'

const DAYS_PER_MONTH = 30.436875

export const RATES = [
  ...[1, 2, 3, 4, 5, 6].map((n) => rate('day', n, n)),
  ...[1, 2, 3].map((n) => rate('week', n, n * 7)),
  ...[1, 2].map((n) => rate('month', n, n * DAYS_PER_MONTH)),
]

function rate(unit: 'day' | 'week' | 'month', count: number, daysPerSecond: number) {
  const plural = count === 1 ? unit : `${unit}s`
  const title = plural.charAt(0).toUpperCase() + plural.slice(1)
  return { id: `${unit}${count}`, daysPerSecond, label: `${count} ${title} per Sec`, short: `${count} ${plural} / s` }
}

export const DEFAULT_RATE = 'week1'

export const rateById = (id: string) => RATES.find((r) => r.id === id) ?? RATES.find((r) => r.id === DEFAULT_RATE)!

export type Direction = 'forward' | 'backward'

/** Moves `day` by `days` and clamps into the range; `hitEdge` when it can go no further. */
export function step(day: number, days: number, direction: Direction, min: number, max: number) {
  const moved = day + (direction === 'forward' ? days : -days) * DAY
  if (direction === 'forward' && moved >= max) return { day: max, hitEdge: true }
  if (direction === 'backward' && moved <= min) return { day: min, hitEdge: true }
  return { day: moved, hitEdge: false }
}

const TICK_MS = 66
/** Caps the time credited to one tick, so a stalled tab can't cause a big jump. */
const MAX_ELAPSED_S = 0.25

/** Calls `advance` with whole days at a steady rate until stopped. */
export class AutoPlayTimer {
  private handle: ReturnType<typeof setInterval> | undefined

  get isRunning() {
    return this.handle !== undefined
  }

  start(daysPerSecond: () => number, advance: (days: number) => void) {
    this.stop()
    let last = performance.now()
    let accumulated = 0
    this.handle = setInterval(() => {
      const now = performance.now()
      accumulated += Math.min((now - last) / 1000, MAX_ELAPSED_S) * daysPerSecond()
      last = now
      const whole = Math.floor(accumulated)
      if (whole < 1) return
      accumulated -= whole
      advance(whole)
    }, TICK_MS)
  }

  stop() {
    clearInterval(this.handle)
    this.handle = undefined
  }
}
