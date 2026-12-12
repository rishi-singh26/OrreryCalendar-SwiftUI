// The saved dates drawer and its share card.
import { planetPosition } from '../core/astronomy'
import { chartPosition, PLANETS } from '../core/planets'
import { formatLong, formatShort, parseISODay } from '../core/utcDay'
import { $, el, setText } from './dom'
import type { SavedDate } from './savedDates'
import { dateRange, type State } from './store'

const ROW_ICON =
  '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true"><circle cx="12" cy="12" r="2.5" fill="currentColor"></circle><circle cx="12" cy="12" r="6.5"></circle><circle cx="12" cy="12" r="10" opacity=".5"></circle></svg>'
const DELETE_ICON =
  '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"></path></svg>'

export function createSaved(pick: (day: number) => void, remove: (id: string) => void) {
  const list = $('#saved-list')
  const sky = $('#polaroid-sky')
  let renderedList: SavedDate[] | undefined
  let renderedRange = ''

  const dots = PLANETS.map((planet) => {
    const dot = el('div', 'pl-dot')
    dot.style.width = dot.style.height = `${planet.size / 6.4}%`
    sky.append(dot)
    return dot
  })

  const row = (entry: SavedDate, day: number, inRange: boolean) => {
    const wrap = el('div', 'sv-row')
    const button = el('button', 'sv')
    button.type = 'button'
    button.disabled = !inRange
    if (!inRange) button.title = 'Outside the date range. Widen it in Settings.'
    const icon = el('span', 'sv-ico')
    icon.innerHTML = ROW_ICON
    const text = el('span', 'sv-text')
    text.append(el('span', 'sv-title', entry.title), el('span', 'sv-note', entry.note))
    button.append(icon, text, el('span', 'mono sv-date', formatShort(day)))
    button.addEventListener('click', () => pick(day))

    const del = el('button', 'sv-del')
    del.type = 'button'
    del.innerHTML = DELETE_ICON
    del.setAttribute('aria-label', `Delete ${entry.title}, ${formatShort(day)}`)
    del.addEventListener('click', () => remove(entry.id))
    wrap.append(button, del)
    return wrap
  }

  return (state: State) => {
    if (state.overlay !== 'saved') return
    const { min, max } = dateRange(state.settings)

    if (state.saved !== renderedList || renderedRange !== `${min}:${max}`) {
      renderedList = state.saved
      renderedRange = `${min}:${max}`
      list.replaceChildren(
        ...state.saved.map((entry) => {
          const day = parseISODay(entry.date)!
          return row(entry, day, day >= min && day <= max)
        }),
      )
      $('#saved-empty').hidden = state.saved.length > 0
    }

    setText($('#save-date'), formatShort(state.day))
    setText($('#polaroid-date'), formatLong(state.day))
    PLANETS.forEach((planet, i) => {
      const { x, y } = chartPosition(i, planetPosition(planet.id, state.day).longitude)
      dots[i]!.style.left = `${x}%`
      dots[i]!.style.top = `${y}%`
    })
  }
}
