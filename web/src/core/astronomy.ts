import { Body, EclipticLongitude, HelioDistance, HelioVector, Illumination, KM_PER_AU, Libration, MoonPhase, PlanetOrbitalPeriod, SearchMoonPhase } from 'astronomy-engine'
import { PLANETS, type PlanetId } from './planets'
import { DAY } from './utcDay'

const body = (id: PlanetId) => Body[PLANETS.find((p) => p.id === id)!.name]

/** Heliocentric ecliptic longitude (degrees) and distance (AU) at UTC midnight of `day`. */
export function planetPosition(id: PlanetId, day: number): { longitude: number; au: number } {
  const date = new Date(day)
  return { longitude: EclipticLongitude(body(id), date), au: HelioDistance(body(id), date) }
}

export interface Moon {
  /** 0 = new, 90 = first quarter, 180 = full. */
  phaseDeg: number
  illumination: number
  name: string
  ageDays: number
  distanceKm: number
  /** "Full Moon in 3 days", or "Full Moon today" */
  next: string
}

const PHASE_NAMES = ['New Moon', 'Waxing Crescent', 'First Quarter', 'Waxing Gibbous', 'Full Moon', 'Waning Gibbous', 'Last Quarter', 'Waning Crescent']

export const phaseName = (phaseDeg: number) => PHASE_NAMES[Math.round(phaseDeg / 45) % 8]!

/** The illuminated share of the disc, matching the app's `MoonPhaseRow`. */
export const illuminationOf = (phaseDeg: number) => (1 - Math.cos((phaseDeg * Math.PI) / 180)) / 2

export function moon(day: number): Moon {
  const date = new Date(day)
  const phaseDeg = MoonPhase(date)
  const daysUntil = (longitude: number, limit: number) => {
    const found = SearchMoonPhase(longitude, date, limit)
    return found ? (found.date.getTime() - day) / DAY : null
  }
  const sinceNew = daysUntil(0, -40)
  const toFull = daysUntil(180, 40)
  const toNew = daysUntil(0, 40)
  const upcoming =
    toFull !== null && (toNew === null || toFull < toNew)
      ? { name: 'Full Moon', days: toFull }
      : { name: 'New Moon', days: toNew ?? 0 }
  // Calendar days from the selected one: an event later that same day is "today".
  const whole = Math.floor(upcoming.days)
  const when = whole === 0 ? 'today' : `in ${whole} ${whole === 1 ? 'day' : 'days'}`
  return {
    phaseDeg,
    illumination: illuminationOf(phaseDeg),
    name: phaseName(phaseDeg),
    ageDays: sinceNew === null ? 0 : -sinceNew,
    distanceKm: Libration(date).dist_km,
    next: `${upcoming.name} ${when}`,
  }
}

export function formatDistance(au: number): string {
  const km = au * KM_PER_AU
  if (km < 1_000_000) return `${(km / 1_000).toFixed(0)} thousand km`
  if (km < 1_000_000_000) return `${(km / 1_000_000).toFixed(2)} million km`
  return `${(km / 1_000_000_000).toFixed(2)} billion km`
}

/** Straight-line separation in AU, from heliocentric vectors. */
function separation(a: Body, b: Body, date: Date): number {
  const u = HelioVector(a, date)
  const v = HelioVector(b, date)
  return Math.hypot(u.x - v.x, u.y - v.y, u.z - v.z)
}

export interface Measurement {
  label: string
  value: string
}

/** The planet page's rows, following the app's `PlanetMeasurementsProvider`. */
export function measurements(id: PlanetId, day: number): Measurement[] {
  const date = new Date(day)
  const selected = PLANETS.find((p) => p.id === id)!
  const { longitude, au } = planetPosition(id, day)
  const period = PlanetOrbitalPeriod(body(id))
  const rows: Measurement[] = [
    { label: 'Orbital period', value: `${period.toFixed(1)} days (${(period / 365.25).toFixed(2)} years)` },
    { label: 'Distance from Sun', value: formatDistance(au) },
    { label: 'Ecliptic longitude', value: `${longitude.toFixed(1)}°` },
    // Light takes 8.317 minutes to cross one AU.
    { label: 'Sunlight travel time', value: `${(au * 8.317).toFixed(1)} min` },
    { label: 'Mean radius', value: selected.radius },
  ]
  for (const other of PLANETS) {
    if (other.id === id) continue
    rows.push({ label: `Distance from ${other.name}`, value: formatDistance(separation(body(other.id), body(id), date)) })
  }
  // Magnitude is as seen from Earth, so Earth has none.
  if (id !== 'earth') rows.push({ label: 'Apparent magnitude', value: Illumination(body(id), date).mag.toFixed(2) })
  return rows
}
