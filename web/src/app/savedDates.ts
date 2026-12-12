import { parseISODay } from '../core/utcDay'
import { read, write } from './storage'

export interface SavedDate {
  id: string
  /** "YYYY-MM-DD" */
  date: string
  title: string
  note: string
}

export const SAVED_KEY = 'savedDates'

/** What a first-time visitor sees. They can be deleted like any other saved date. */
export const EXAMPLES: SavedDate[] = [
  { id: 'great-conjunction', date: '2020-12-21', title: 'Great Conjunction', note: 'Jupiter and Saturn meet' },
  { id: 'eclipse-2024', date: '2024-04-08', title: 'Total Solar Eclipse', note: 'Across North America' },
  { id: 'mars-opposition', date: '2025-01-16', title: 'Mars at Opposition', note: 'Opposite the Sun' },
  { id: 'halley', date: '2061-07-28', title: 'Halley’s Comet', note: 'Next perihelion' },
]

const isSavedDate = (value: unknown): value is SavedDate => {
  const v = value as SavedDate
  return typeof v?.id === 'string' && typeof v.title === 'string' && typeof v.note === 'string' && typeof v.date === 'string' && parseISODay(v.date) !== null
}

export function loadSaved(): SavedDate[] {
  const raw = read(SAVED_KEY)
  if (raw === null) return [...EXAMPLES]
  try {
    const parsed: unknown = JSON.parse(raw)
    return Array.isArray(parsed) ? parsed.filter(isSavedDate) : [...EXAMPLES]
  } catch {
    return [...EXAMPLES]
  }
}

export const storeSaved = (saved: SavedDate[]) => write(SAVED_KEY, JSON.stringify(saved))
