// Persisted preferences, under the same key names as the app's `AppStorageKeys`.
import { DEFAULT_RATE, RATES, type Direction } from '../core/autoplay'
import { read, write } from './storage'

export const RANGE_PRESETS = [5, 10, 15, 20, 50, 100]

export interface Settings {
  showOrbits: boolean
  showLabels: boolean
  showSunHalo: boolean
  largeMoon: boolean
  appearanceMode: 'system' | 'light' | 'dark'
  autoPlayEnabled: boolean
  autoPlayRate: string
  autoPlayDirection: Direction
  autoPlayManualChange: 'pause' | 'keepPlaying'
  rangeYears: number
}

export const DEFAULT_SETTINGS: Settings = {
  showOrbits: true,
  showLabels: false,
  showSunHalo: true,
  largeMoon: false,
  appearanceMode: 'system',
  autoPlayEnabled: true,
  autoPlayRate: DEFAULT_RATE,
  autoPlayDirection: 'forward',
  autoPlayManualChange: 'pause',
  rangeYears: 50,
}

const ALLOWED: { [K in keyof Settings]?: readonly Settings[K][] } = {
  appearanceMode: ['system', 'light', 'dark'],
  autoPlayRate: RATES.map((r) => r.id),
  autoPlayDirection: ['forward', 'backward'],
  autoPlayManualChange: ['pause', 'keepPlaying'],
  rangeYears: RANGE_PRESETS,
}

/** A stored value that is missing or no longer valid falls back to the default. */
export function loadSettings(): Settings {
  const settings = { ...DEFAULT_SETTINGS }
  for (const key of Object.keys(settings) as (keyof Settings)[]) {
    const raw = read(key)
    if (raw === null) continue
    const fallback = DEFAULT_SETTINGS[key]
    const value = typeof fallback === 'boolean' ? raw === 'true' : typeof fallback === 'number' ? Number(raw) : raw
    const allowed = ALLOWED[key] as readonly unknown[] | undefined
    if (!allowed || allowed.includes(value)) Object.assign(settings, { [key]: value })
  }
  return settings
}

export function saveSetting<K extends keyof Settings>(key: K, value: Settings[K]): void {
  write(key, String(value))
}
