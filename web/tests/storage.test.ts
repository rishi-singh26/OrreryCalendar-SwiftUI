import { beforeEach, describe, expect, it, vi } from 'vitest'
import { EXAMPLES, loadSaved } from '../src/app/savedDates'
import { DEFAULT_SETTINGS, loadSettings, saveSetting } from '../src/app/settings'
import { clampDay, dateRange, rangeHolding } from '../src/app/store'
import { parseISODay, toISODay } from '../src/core/utcDay'

const stored = new Map<string, string>()
beforeEach(() => {
  stored.clear()
  vi.stubGlobal('localStorage', { getItem: (k: string) => stored.get(k) ?? null, setItem: (k: string, v: string) => void stored.set(k, v) })
})

describe('settings', () => {
  it('starts from the defaults', () => expect(loadSettings()).toEqual(DEFAULT_SETTINGS))
  it('round-trips every kind of value', () => {
    saveSetting('showLabels', true)
    saveSetting('rangeYears', 10)
    saveSetting('appearanceMode', 'dark')
    expect(loadSettings()).toMatchObject({ showLabels: true, rangeYears: 10, appearanceMode: 'dark' })
  })
  it('ignores values it no longer accepts', () => {
    stored.set('rangeYears', '7').set('autoPlayRate', 'year1')
    expect(loadSettings()).toEqual(DEFAULT_SETTINGS)
  })
  it('survives blocked storage', () => {
    vi.stubGlobal('localStorage', undefined)
    expect(loadSettings()).toEqual(DEFAULT_SETTINGS)
    expect(() => saveSetting('showLabels', true)).not.toThrow()
  })
})

describe('saved dates', () => {
  it('offers the examples on a first visit', () => expect(loadSaved()).toEqual(EXAMPLES))
  it('keeps an emptied list empty', () => {
    stored.set('savedDates', '[]')
    expect(loadSaved()).toEqual([])
  })
  it('drops damaged entries', () => {
    stored.set('savedDates', JSON.stringify([EXAMPLES[0], { id: 'x', date: 'soon' }, null]))
    expect(loadSaved()).toEqual([EXAMPLES[0]])
    stored.set('savedDates', '{not json')
    expect(loadSaved()).toEqual(EXAMPLES)
  })
})

describe('date range', () => {
  it('spans the chosen years around today and clamps to it', () => {
    const range = dateRange({ ...DEFAULT_SETTINGS, rangeYears: 5 }, parseISODay('2026-12-12')!)
    expect([toISODay(range.min), toISODay(range.max)]).toEqual(['2021-12-12', '2031-12-12'])
    expect(clampDay(parseISODay('1999-01-01')!, range)).toBe(range.min)
  })
})

describe('linked dates', () => {
  const now = parseISODay('2026-12-12')!
  const holding = (date: string, rangeYears = 50) => rangeHolding(parseISODay(date)!, { ...DEFAULT_SETTINGS, rangeYears }, now)

  it('keeps the current range when the date is inside it, and widens it when not', () => {
    expect(holding('2020-01-01')).toBe(50)
    expect(holding('2020-01-01', 5)).toBe(10)
    expect(holding('1930-06-01')).toBe(100)
  })
  it('finds none beyond the widest preset', () => expect(holding('1900-01-01')).toBeUndefined())
})
