import { describe, expect, it } from 'vitest'
import { easeOut, sweepDelta, sweepDuration } from '../src/core/sweep'
import { formatDistance, illuminationOf, measurements, moon, phaseName, planetPosition } from '../src/core/astronomy'
import { RATES, rateById, step } from '../src/core/autoplay'
import { moonPath } from '../src/core/moonShape'
import { chartPosition, PLANETS } from '../src/core/planets'
import { addYears, DAY, formatLong, parseISODay, today, toISODay } from '../src/core/utcDay'

const day = (iso: string) => parseISODay(iso)!

describe('utcDay', () => {
  it('formats a day', () => expect(formatLong(day('2026-12-12'))).toBe('12 Dec 2026, Sat'))
  it('takes today from the local calendar', () => expect(toISODay(today(new Date(2026, 0, 5, 23, 59)))).toBe('2026-01-05'))
  it('rejects text that is not a real date', () => {
    for (const text of ['', '2026-2-1', '2026-02-31', 'tomorrow']) expect(parseISODay(text)).toBeNull()
  })
  it('adds years across a leap day', () => expect(toISODay(addYears(day('2028-02-29'), 1))).toBe('2029-03-01'))
})

describe('astronomy', () => {
  it('lines Jupiter up with Saturn near the 2020 great conjunction', () => {
    const date = day('2020-12-21')
    expect(Math.abs(planetPosition('jupiter', date).longitude - planetPosition('saturn', date).longitude)).toBeLessThan(10)
  })
  it('keeps Earth about 1 AU from the Sun', () => expect(planetPosition('earth', day('2026-01-03')).au).toBeCloseTo(0.983, 2))
  it('finds the new Moon of the 2024 eclipse', () => {
    const m = moon(day('2024-04-09'))
    expect(m.name).toBe('New Moon')
    expect(m.ageDays).toBeLessThan(1)
    expect(m.illumination).toBeLessThan(0.02)
    expect(m.distanceKm).toBeGreaterThan(356_000)
    expect(m.distanceKm).toBeLessThan(407_000)
  })
  it('names the eight phases', () => {
    expect([0, 45, 90, 135, 180, 225, 270, 315, 359].map(phaseName)).toEqual([
      'New Moon', 'Waxing Crescent', 'First Quarter', 'Waxing Gibbous', 'Full Moon', 'Waning Gibbous', 'Last Quarter', 'Waning Crescent', 'New Moon',
    ])
    expect(illuminationOf(90)).toBeCloseTo(0.5)
  })
  it('formats distances by size', () => {
    expect(formatDistance(0.001)).toBe('150 thousand km')
    expect(formatDistance(1)).toBe('149.60 million km')
    expect(formatDistance(10)).toBe('1.50 billion km')
  })
  it('lists a row for every other planet, and no magnitude for Earth', () => {
    const earth = measurements('earth', day('2026-12-12')).map((r) => r.label)
    expect(earth.filter((l) => l.startsWith('Distance from'))).toHaveLength(8)
    expect(earth).not.toContain('Apparent magnitude')
    expect(measurements('mars', day('2026-12-12')).map((r) => r.label)).toContain('Apparent magnitude')
  })
})

/** Signed shoelace area of an SVG polygon path. */
const area = (path: string) => {
  const points = path.slice(1, -1).split('L').map((p) => p.split(' ').map(Number) as [number, number])
  return Math.abs(points.reduce((sum, [x, y], i) => sum + x * points[(i + 1) % points.length]![1] - points[(i + 1) % points.length]![0] * y, 0)) / 2
}
const meanX = (path: string) => {
  const xs = path.slice(1, -1).split('L').map((p) => Number(p.split(' ')[0]))
  return xs.reduce((a, b) => a + b, 0) / xs.length
}

// The same checkpoints as the app's `MoonPhaseShapeTests`.
describe('moonPath', () => {
  const disc = Math.PI * 40 * 40
  it('is empty at new moon and the whole disc at full', () => {
    expect(area(moonPath(0, 40, 44))).toBeCloseTo(0, 0)
    expect(area(moonPath(180, 40, 44)) / disc).toBeCloseTo(1, 2)
  })
  it('lights the right half at first quarter and the left at last', () => {
    for (const [phase, side] of [[90, 1], [270, -1]] as const) {
      expect(area(moonPath(phase, 40, 44)) / disc).toBeCloseTo(0.5, 2)
      expect(Math.sign(meanX(moonPath(phase, 40, 44)) - 44)).toBe(side)
    }
  })
})

describe('auto play', () => {
  const min = day('2026-01-01')
  const max = day('2026-01-31')
  it('steps in either direction', () => {
    expect(step(min + 5 * DAY, 2, 'forward', min, max)).toEqual({ day: min + 7 * DAY, hitEdge: false })
    expect(step(min + 5 * DAY, 2, 'backward', min, max)).toEqual({ day: min + 3 * DAY, hitEdge: false })
  })
  it('stops at the edge it is moving toward', () => {
    expect(step(max - DAY, 7, 'forward', min, max)).toEqual({ day: max, hitEdge: true })
    expect(step(min + DAY, 7, 'backward', min, max)).toEqual({ day: min, hitEdge: true })
  })
  it('offers the app’s eleven rates and defaults to a week', () => {
    expect(RATES).toHaveLength(11)
    expect(rateById('nonsense').label).toBe('1 Week per Sec')
  })
})

describe('chart', () => {
  it('runs longitude counter-clockwise', () => {
    expect(chartPosition(0, 0).x).toBeGreaterThan(50)
    expect(chartPosition(PLANETS.length - 1, 90).y).toBeLessThan(50)
  })
})

describe('orbit sweep', () => {
  it('goes counter-clockwise forward in time and clockwise backward, whichever is shorter', () => {
    expect(sweepDelta(350, 10, true)).toBe(20)
    expect(sweepDelta(10, 350, true)).toBe(340)
    expect(sweepDelta(10, 350, false)).toBe(-20)
    expect(sweepDelta(350, 10, false)).toBe(-340)
    expect(sweepDelta(90, 90, false)).toBe(0)
  })

  it('eases out, with outer orbits taking longer', () => {
    expect([easeOut(0), easeOut(0.5), easeOut(1), easeOut(2)]).toEqual([0, 0.875, 1, 1])
    expect([sweepDuration(0, 8), sweepDuration(7, 8)]).toEqual([500, 1300])
  })
})

describe('next Moon event', () => {
  it('counts calendar days, saying today for one later that day', () => {
    expect(moon(day('2024-04-08')).next).toBe('New Moon today')
    expect(moon(day('2024-04-07')).next).toBe('New Moon in 1 day')
  })
})
