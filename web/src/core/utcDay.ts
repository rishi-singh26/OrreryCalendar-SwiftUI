// Port of the app's `UTCDay`: every date is a UTC calendar day, held as the epoch
// milliseconds of its midnight, so it means the same thing in every time zone.

export const DAY = 86_400_000

const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']
const WEEKDAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']

export const monthName = (month: number) => MONTHS[month]!

/** The device's local calendar day, mapped onto the UTC-keyed day space. */
export function today(now = new Date()): number {
  return Date.UTC(now.getFullYear(), now.getMonth(), now.getDate())
}

export function addYears(day: number, years: number): number {
  const date = new Date(day)
  return Date.UTC(date.getUTCFullYear() + years, date.getUTCMonth(), date.getUTCDate())
}

/** "12 Dec 2026" */
export function formatShort(day: number): string {
  const date = new Date(day)
  return `${date.getUTCDate()} ${MONTHS[date.getUTCMonth()]} ${date.getUTCFullYear()}`
}

/** "12 Dec 2026, Sat" */
export function formatLong(day: number): string {
  return `${formatShort(day)}, ${WEEKDAYS[new Date(day).getUTCDay()]}`
}

/** "2026-12-12", the form used in shared links. */
export const toISODay = (day: number) => new Date(day).toISOString().slice(0, 10)

export function parseISODay(text: string): number | null {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(text)) return null
  const day = Date.parse(`${text}T00:00:00Z`)
  // Rejects dates that don't exist, which `Date.parse` rolls over (31 Feb → 3 Mar).
  return Number.isNaN(day) || toISODay(day) !== text ? null : day
}
