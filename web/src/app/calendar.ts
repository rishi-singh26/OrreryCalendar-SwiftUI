import { DAY, formatLong, today } from '../core/utcDay'
import { $, $$, el, setText } from './dom'
import { dateRange, type State } from './store'

const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December']

/** The month on screen: the one paged to, or else the selected day's. */
export function shownMonth(state: State): { year: number; month: number } {
  const date = new Date(state.day)
  return state.calMonth ?? { year: date.getUTCFullYear(), month: date.getUTCMonth() }
}

export function createCalendar(pick: (day: number) => void, showMonth: (month: State['calMonth']) => void, current: () => State) {
  let cellDays: number[] = []
  const cells = Array.from({ length: 42 }, (_, i) => {
    const button = el('button', 'cal-d')
    button.type = 'button'
    button.addEventListener('click', () => pick(cellDays[i]!))
    $('#cal').append(button)
    return button
  })

  const pagers = $$<HTMLButtonElement>('[data-month]')
  for (const button of pagers) {
    button.addEventListener('click', () => {
      const { year, month } = shownMonth(current())
      const next = new Date(Date.UTC(year, month + Number(button.dataset.month), 1))
      showMonth({ year: next.getUTCFullYear(), month: next.getUTCMonth() })
    })
  }

  return (state: State) => {
    if (state.overlay !== 'date') return
    const { year, month } = shownMonth(state)
    const { min, max } = dateRange(state.settings)
    const first = Date.UTC(year, month, 1)
    const start = first - new Date(first).getUTCDay() * DAY
    const now = today()

    setText($('#cal-title'), `${MONTHS[month]} ${year}`)
    setText($('#range-label'), `${new Date(min).getUTCFullYear()} – ${new Date(max).getUTCFullYear()}`)
    cellDays = cells.map((button, i) => {
      const day = start + i * DAY
      const date = new Date(day)
      button.classList.toggle('out', date.getUTCMonth() !== month)
      button.classList.toggle('today', day === now)
      button.classList.toggle('on', day === state.day)
      button.disabled = day < min || day > max
      button.setAttribute('aria-label', formatLong(day))
      button.setAttribute('aria-pressed', String(day === state.day))
      setText(button, String(date.getUTCDate()))
      return day
    })
    // A page that would land wholly outside the range can't be opened.
    for (const button of pagers) {
      const by = Number(button.dataset.month)
      button.disabled = by < 0 ? Date.UTC(year, month + by + 1, 0) < min : Date.UTC(year, month + by, 1) > max
    }
  }
}
