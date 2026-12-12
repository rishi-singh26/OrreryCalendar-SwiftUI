import { measurements } from '../core/astronomy'
import { planetIndex, PLANETS, type Planet, type PlanetId } from '../core/planets'
import { formatShort } from '../core/utcDay'
import { $, el, setText } from './dom'
import type { State } from './store'
import type { Viewer } from './viewer'

/** The design's flat-shaded sphere, shown until the model arrives or if it can't load. */
function sphere(planet: Planet): string {
  const shade =
    'radial-gradient(circle at 32% 28%, rgba(255,255,255,0.55) 0%, rgba(255,255,255,0) 40%), radial-gradient(circle at 50% 50%, rgba(0,0,0,0) 52%, rgba(0,0,0,0.42) 100%)'
  const bands = planet.banded ? ', repeating-linear-gradient(172deg, rgba(110,60,25,0.16) 0 16px, rgba(255,255,255,0.07) 16px 34px)' : ''
  return `${shade}${bands}, linear-gradient(165deg, ${planet.color} 0%, ${planet.dark} 100%)`
}

export function createPlanetView(choose: (id: PlanetId) => void, current: () => State) {
  const fallback = $('#model-fallback')
  const spinButton = $('#model-spin')
  const stats = $('#stats')
  // The app's models load only where the web app is shown at all.
  const wideEnough = matchMedia('(min-width: 768px)')
  let viewer: Promise<Viewer> | undefined
  let spinning = !matchMedia('(prefers-reduced-motion: reduce)').matches
  let shownPlanet: PlanetId | undefined
  let renderedStats = ''
  let active = false
  let failed = false
  let loading: Promise<void> | undefined

  const pills = PLANETS.map((planet) => {
    const button = el('button', 'pp', planet.name)
    button.type = 'button'
    button.addEventListener('click', () => {
      retryFailed()
      choose(planet.id)
    })
    $('#pills').append(button)
    return button
  })
  const neighbour = (by: number) => PLANETS[(planetIndex(current().planet) + by + PLANETS.length) % PLANETS.length]!
  $('#prev-planet').addEventListener('click', () => choose(neighbour(-1).id))
  $('#next-planet').addEventListener('click', () => choose(neighbour(1).id))

  /** Lets the next render load a model that failed, once the visitor asks for it again. */
  function retryFailed() {
    if (failed) shownPlanet = undefined
    failed = false
  }
  /** Runs against the viewer if there is one; a load failure is reported by `showModel`. */
  const withViewer = (act: (v: Viewer) => void) => void viewer?.then(act, () => {})

  const renderSpin = () => {
    spinButton.classList.toggle('is-playing', spinning)
    const label = spinning ? 'Pause rotation' : 'Start rotation'
    spinButton.setAttribute('aria-label', label)
    spinButton.title = label
  }
  renderSpin()
  spinButton.addEventListener('click', () => {
    spinning = !spinning
    renderSpin()
    withViewer((v) => v.setSpinning(spinning))
  })
  $('#model-reset').addEventListener('click', () => withViewer((v) => v.reset()))

  const loadViewer = () =>
    (viewer ??= import('./viewer').then(({ createViewer }) => {
      const v = createViewer($('#model'))
      v.setSpinning(spinning)
      v.setActive(active)
      return v
    }).catch((error: unknown) => {
      viewer = undefined
      throw error
    }))

  async function showModel(planet: (typeof PLANETS)[number]) {
    failed = false
    fallback.style.background = sphere(planet)
    fallback.hidden = false
    try {
      const v = await loadViewer()
      v.hide()
      const shown = await v.show(`../models/${planet.id}.glb`, planet.name, 'ringed' in planet)
      if (shown) fallback.hidden = true
    } catch (error) {
      console.error(`Could not show the ${planet.name} model`, error)
      // Another planet may have been chosen since; its own load decides.
      if (shownPlanet === planet.id) failed = true
    }
  }

  /** The model on screen, for the share image. `null` if it couldn't be shown. */
  async function capture(): Promise<HTMLCanvasElement | null> {
    await loading
    return (await viewer?.catch(() => undefined))?.snapshot() ?? null
  }

  const render = (state: State) => {
    const visible = state.view === 'planet' && wideEnough.matches
    if (visible !== active) {
      active = visible
      if (visible) retryFailed()
      withViewer((v) => v.setActive(active))
    }
    if (state.view !== 'planet') return

    const index = planetIndex(state.planet)
    const planet = PLANETS[index]!
    if (visible && shownPlanet !== planet.id) {
      shownPlanet = planet.id
      loading = showModel(planet)
    }

    setText($('#planet-name'), planet.name)
    setText($('#planet-tag'), planet.tag)
    setText($('#prev-planet span'), neighbour(-1).name)
    setText($('#next-planet span'), neighbour(1).name)
    pills.forEach((button, i) => {
      button.classList.toggle('on', i === index)
      button.setAttribute('aria-pressed', String(i === index))
    })

    const key = `${planet.id}:${state.day}`
    if (key === renderedStats) return
    renderedStats = key
    setText($('#stats-date'), formatShort(state.day))
    stats.replaceChildren(
      ...measurements(planet.id, state.day).map(({ label, value }) => {
        const row = el('div', 'stat')
        row.append(el('span', '', label), el('span', '', value))
        return row
      }),
    )
  }

  return { render, capture }
}
