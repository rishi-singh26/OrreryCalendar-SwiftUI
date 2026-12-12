import { addYears, today } from '../core/utcDay'
import type { PlanetId } from '../core/planets'
import type { SavedDate } from './savedDates'
import type { Settings } from './settings'

export type View = 'orrery' | 'planet'
export type Overlay = 'none' | 'date' | 'saved' | 'settings' | 'share'

export interface State {
  view: View
  overlay: Overlay
  /** UTC midnight of the selected day. */
  day: number
  /** Counts date jumps, which the chart animates (scrubbing and Auto Play don't count). */
  jump: number
  planet: PlanetId
  /** The month the date picker shows; `null` follows the selected day. */
  calMonth: { year: number; month: number } | null
  settings: Settings
  saved: SavedDate[]
  playing: boolean
}

/** The first and last selectable days: `rangeYears` either side of today. */
export function dateRange(settings: Settings, now = today()): { min: number; max: number } {
  return { min: addYears(now, -settings.rangeYears), max: addYears(now, settings.rangeYears) }
}

export const clampDay = (day: number, { min, max }: { min: number; max: number }) => Math.min(max, Math.max(min, day))

export class Store {
  private listeners: ((state: State) => void)[] = []

  constructor(private current: State) {}

  get state(): State {
    return this.current
  }

  set(patch: Partial<State>): void {
    this.current = { ...this.current, ...patch }
    for (const listener of this.listeners) listener(this.current)
  }

  subscribe(listener: (state: State) => void): void {
    this.listeners.push(listener)
    listener(this.current)
  }
}
