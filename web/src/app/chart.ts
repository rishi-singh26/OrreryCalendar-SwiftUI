// The orrery view: chart, Moon panel and the heliocentric positions list.
import { moon, planetPosition } from '../core/astronomy'
import { moonPath } from '../core/moonShape'
import { chartPosition, orbitRadius, PLANETS, type PlanetId } from '../core/planets'
import { $, $$, el, setText } from './dom'
import type { State } from './store'

export function createOrreryView(openPlanet: (id: PlanetId) => void) {
  const chart = $('#chart')
  const orbits = $<SVGGElement>('#orbits')
  const halo = $<SVGCircleElement>('#halo')
  const root = $('#root')
  let renderedDay: number | undefined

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

  return (state: State) => {
    const { settings, day } = state
    orbits.style.display = settings.showOrbits ? '' : 'none'
    halo.style.display = settings.showSunHalo ? '' : 'none'
    root.classList.toggle('large-moon', settings.largeMoon)
    for (const { label } of planets) label.hidden = !settings.showLabels

    if (day === renderedDay) return
    renderedDay = day

    for (const { planet, index, dot, label, longitude, distance } of planets) {
      const position = planetPosition(planet.id, day)
      const { x, y } = chartPosition(index, position.longitude)
      dot.style.left = label.style.left = `${x}%`
      dot.style.top = `${y}%`
      label.style.top = `${y - planet.size / 12.8 - 1.2}%`
      setText(longitude, `${position.longitude.toFixed(1)}°`)
      setText(distance, `${position.au.toFixed(2)} AU`)
    }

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
