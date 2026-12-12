// The orrery view: chart, Moon panel and the heliocentric positions list.
import { moon, planetPosition } from '../core/astronomy'
import { moonPath } from '../core/moonShape'
import { chartPosition, orbitRadius, PLANETS, type PlanetId } from '../core/planets'
import { easeOut, sweepDelta, sweepDuration } from '../core/sweep'
import { $, $$, el, setText } from './dom'
import type { State } from './store'

export function createOrreryView(openPlanet: (id: PlanetId) => void) {
  const chart = $('#chart')
  const orbits = $<SVGGElement>('#orbits')
  const halo = $<SVGCircleElement>('#halo')
  const root = $('#root')
  const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)')
  let renderedDay: number | undefined
  let seenJump = 0
  let frame = 0
  // Longitudes by orbit: where each dot is now, where it is heading (not wrapped to
  // 360, so a new jump can carry on from mid-flight) and the selected day's value.
  const shown: number[] = []
  let ends: number[] = []
  let longitudes: number[] = []

  const planets = PLANETS.map((planet, index) => {
    const ring = document.createElementNS('http://www.w3.org/2000/svg', 'circle')
    ring.setAttribute('cx', '320')
    ring.setAttribute('cy', '320')
    ring.setAttribute('r', String(orbitRadius(index)))
    orbits.append(ring)

    const dot = el('button', 'ringed' in planet ? 'pl ringed' : 'pl')
    dot.type = 'button'
    dot.style.width = dot.style.height = `${planet.size / 6.4}%`
    dot.setAttribute('aria-label', `${planet.name}, open details`)
    dot.addEventListener('click', () => openPlanet(planet.id))

    const label = el('span', 'pl-label', planet.name)
    chart.append(dot, label)

    const row = el('button', 'row-btn')
    row.type = 'button'
    const swatch = el('span', 'row-dot')
    swatch.style.background = planet.color
    const longitude = el('span', 'mono row-lon')
    const distance = el('span', 'mono row-au')
    row.append(swatch, el('span', 'row-name', planet.name), longitude, distance)
    row.addEventListener('click', () => openPlanet(planet.id))
    $('#positions').append(row)

    return { planet, index, dot, label, longitude, distance }
  })

  function place(index: number, longitude: number) {
    const { planet, dot, label } = planets[index]!
    const { x, y } = chartPosition(index, longitude)
    shown[index] = longitude
    dot.style.left = label.style.left = `${x}%`
    dot.style.top = `${y}%`
    label.style.top = `${y - planet.size / 12.8 - 1.2}%`
  }

  /** Sends the dots along their orbits to the new day's positions. */
  function travel(next: number[], forward: boolean) {
    const from = [...shown]
    ends = next.map((longitude, i) => ends[i]! + sweepDelta(longitudes[i]!, longitude, forward))
    const start = performance.now()
    const step = (now: number) => {
      let moving = false
      from.forEach((angle, i) => {
        const progress = easeOut((now - start) / sweepDuration(i, from.length))
        place(i, angle + (ends[i]! - angle) * progress)
        moving ||= progress < 1
      })
      if (moving) frame = requestAnimationFrame(step)
    }
    frame = requestAnimationFrame(step)
  }

  return (state: State) => {
    const { settings, day } = state
    orbits.style.display = settings.showOrbits ? '' : 'none'
    halo.style.display = settings.showSunHalo ? '' : 'none'
    root.classList.toggle('large-moon', settings.largeMoon)
    for (const { label } of planets) label.hidden = !settings.showLabels

    const jumped = state.jump !== seenJump
    seenJump = state.jump
    if (day === renderedDay) return
    // Date jumps sweep round the orbits; scrubbing and Auto Play follow the date directly.
    const animate = jumped && renderedDay !== undefined && state.view === 'orrery' && !reducedMotion.matches
    const forward = day > (renderedDay ?? day)
    renderedDay = day

    const next = planets.map(({ planet, longitude, distance }) => {
      const position = planetPosition(planet.id, day)
      setText(longitude, `${position.longitude.toFixed(1)}°`)
      setText(distance, `${position.au.toFixed(2)} AU`)
      return position.longitude
    })
    cancelAnimationFrame(frame)
    if (animate) travel(next, forward)
    else {
      next.forEach((longitude, i) => place(i, longitude))
      ends = [...next]
    }
    longitudes = next

    const m = moon(day)
    const percent = `${Math.round(m.illumination * 100)}%`
    setText($('#moon-name'), m.name)
    setText($('#moon-next'), m.next)
    setText($('[data-moon="phase"]'), m.name.replace(' Moon', ''))
    setText($('[data-moon="pct"]'), percent)
    setText($('[data-moon="age"]'), `${m.ageDays.toFixed(1)} days`)
    setText($('[data-moon="distance"]'), `${Math.round(m.distanceKm).toLocaleString('en-US')} km`)
    const path = moonPath(m.phaseDeg, 40, 44)
    for (const node of $$<SVGPathElement>('[data-moon-path]')) node.setAttribute('d', path)
    for (const node of $$('[data-moon-pct]')) setText(node, percent)
  }
}
