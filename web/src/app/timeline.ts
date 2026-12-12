// The scrubber: 30 days either side of the selected one. Click a tick, drag, or scroll.
import { DAY, formatLong, monthName } from '../core/utcDay'
import { $, el, setText } from './dom'
import { dateRange, type State } from './store'

const SPAN = 30
const DRAG_THRESHOLD_PX = 4
const WHEEL_PX_PER_DAY = 14

export function createTimeline(current: () => number, pick: (day: number) => void, scrub: (day: number) => void) {
  const track = $('#ticks')
  let renderedKey = ''

  const ticks = Array.from({ length: SPAN * 2 + 1 }, (_, i) => {
    const offset = i - SPAN
    const button = el('button', 'tk')
    button.type = 'button'
    // One tab stop: the arrow buttons cover keyboard stepping.
    button.tabIndex = offset === 0 ? 0 : -1
    const bar = el('i')
    const label = el('b')
    button.append(bar, label)
    button.addEventListener('click', () => pick(current() + offset * DAY))
    track.append(button)
    return { offset, button, bar, label }
  })

  let drag: { pointer: number; x: number; day: number; moved: boolean } | null = null
  let swallowClick = false

  const endDrag = () => {
    swallowClick = drag?.moved ?? false
    drag = null
  }
  track.addEventListener('pointerdown', (event) => {
    if (event.button !== 0) return
    drag = { pointer: event.pointerId, x: event.clientX, day: current(), moved: false }
    swallowClick = false
  })
  track.addEventListener('pointermove', (event) => {
    if (!drag || event.pointerId !== drag.pointer) return
    // Released outside the track before the drag began, so no pointerup arrived here.
    if (event.buttons === 0) return endDrag()
    const dx = event.clientX - drag.x
    if (!drag.moved) {
      if (Math.abs(dx) < DRAG_THRESHOLD_PX) return
      drag.moved = true
      track.setPointerCapture(drag.pointer)
    }
    scrub(drag.day - Math.round(dx / (track.clientWidth / ticks.length)) * DAY)
  })
  track.addEventListener('pointerup', endDrag)
  track.addEventListener('pointercancel', endDrag)
  // The click that follows a drag must not also jump to the tick under the pointer.
  track.addEventListener(
    'click',
    (event) => {
      if (swallowClick) event.stopPropagation()
      swallowClick = false
    },
    { capture: true },
  )

  let wheel = 0
  track.addEventListener(
    'wheel',
    (event) => {
      event.preventDefault()
      wheel += Math.abs(event.deltaX) > Math.abs(event.deltaY) ? event.deltaX : event.deltaY
      const days = Math.trunc(wheel / WHEEL_PX_PER_DAY)
      if (!days) return
      wheel -= days * WHEEL_PX_PER_DAY
      scrub(current() + days * DAY)
    },
    { passive: false },
  )

  return ({ day, settings }: State) => {
    const { min, max } = dateRange(settings)
    const key = `${day}:${min}:${max}`
    if (key === renderedKey) return
    renderedKey = key

    for (const { offset, button, bar, label } of ticks) {
      const tickDay = day + offset * DAY
      const date = new Date(tickDay)
      const now = offset === 0
      const first = date.getUTCDate() === 1
      button.classList.toggle('now', now)
      button.classList.toggle('major', !now && first)
      button.disabled = tickDay < min || tickDay > max
      button.setAttribute('aria-label', `Go to ${formatLong(tickDay)}`)
      bar.style.height = `${now ? 34 : first ? 24 : date.getUTCDay() === 0 ? 15 : 10}px`
      const month = date.getUTCMonth()
      setText(label, first ? `${monthName(month)}${month === 0 ? ` ${date.getUTCFullYear()}` : ''}` : '')
    }
  }
}
