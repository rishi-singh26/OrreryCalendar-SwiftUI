// Draws the share cards to a canvas, following the app's `PolaroidShareView`: a cream
// frame around the current view, in the current theme, with the date underneath.
import { measurements, moon, planetPosition } from '../core/astronomy'
import { moonPath } from '../core/moonShape'
import { CHART_SIZE, chartPosition, orbitRadius, planetIndex, PLANETS, type PlanetId } from '../core/planets'
import { formatLong } from '../core/utcDay'
import { $ } from './dom'
import type { Settings } from './settings'

const SIDE = 920
const MARGIN = 40
const WIDTH = SIDE + MARGIN * 2
/** Canvas pixels per unit of the on-screen chart. */
const UNIT = SIDE / CHART_SIZE
const MONO = '"SF Mono", "JetBrains Mono", ui-monospace, Menlo, monospace'
const SANS = '-apple-system, BlinkMacSystemFont, "Inter", sans-serif'
const FRAME = '#FFFDF9'
const INK = '#20140B'
const INK_2 = '#6A5242'

type Context = CanvasRenderingContext2D

/** The live theme's colors, so the card matches light or dark mode. */
function theme() {
  const root = $('#root')
  const style = getComputedStyle(root)
  const value = (name: string) => style.getPropertyValue(name).trim()
  return {
    dark: root.classList.contains('dark'),
    ink: value('--ink'),
    ink2: value('--ink-2'),
    orbit: value('--orbit'),
    planet: value('--planet'),
    accent: value('--accent-bright'),
    moonLit: value('--moon-lit'),
    moonDark: value('--moon-dark'),
  }
}

/** An elliptical glow, centred and sized as fractions of the square, like the CSS one. */
function glow(ctx: Context, rx: number, ry: number, cx: number, cy: number, rgb: string, fadeAt: number) {
  ctx.save()
  ctx.translate(cx * SIDE, cy * SIDE)
  ctx.scale(rx * SIDE, ry * SIDE)
  const gradient = ctx.createRadialGradient(0, 0, 0, 0, 0, 1)
  gradient.addColorStop(0, `rgba(${rgb}, 1)`)
  gradient.addColorStop(fadeAt, `rgba(${rgb}, 0)`)
  ctx.fillStyle = gradient
  ctx.fillRect(-3, -3, 6, 6)
  ctx.restore()
}

/** The app's background gradient, filling the square panel. */
function background(ctx: Context, dark: boolean) {
  ctx.fillStyle = dark ? '#140C06' : '#F8DDC2'
  ctx.fillRect(0, 0, SIDE, SIDE)
  glow(ctx, 0.9, 0.7, 0.35, 1.1, dark ? '74, 52, 16' : '249, 212, 122', 0.65)
  glow(ctx, 0.7, 0.6, 0, 0.4, dark ? '44, 33, 22' : '255, 245, 232', 0.6)
  glow(ctx, 0.9, 0.7, 0.92, 0, dark ? '122, 46, 11' : '255, 174, 133', 0.6)
}

function disc(ctx: Context, x: number, y: number, r: number, fill: string | CanvasGradient) {
  ctx.fillStyle = fill
  ctx.beginPath()
  ctx.arc(x, y, r, 0, Math.PI * 2)
  ctx.fill()
}

/** A disc shaded from an off-centre highlight. */
function shaded(ctx: Context, x: number, y: number, r: number, stops: [number, string][]) {
  const gradient = ctx.createRadialGradient(x - r * 0.3, y - r * 0.4, 0, x, y, r * 1.2)
  for (const [at, color] of stops) gradient.addColorStop(at, color)
  disc(ctx, x, y, r, gradient)
}

function text(ctx: Context, value: string, x: number, y: number, font: string, color: string, align: CanvasTextAlign = 'left') {
  ctx.font = font
  ctx.fillStyle = color
  ctx.textAlign = align
  ctx.fillText(value, x, y)
}

/** A framed card: `panel` draws on the themed square, the rest goes on the frame below. */
async function card(height: number, dark: boolean, panel: (ctx: Context) => void, below: (ctx: Context) => void): Promise<Blob> {
  await Promise.all([`500 30px ${MONO}`, `600 36px ${MONO}`, `700 72px ${SANS}`].map((font) => document.fonts.load(font)))
  const canvas = document.createElement('canvas')
  canvas.width = WIDTH
  canvas.height = height
  const ctx = canvas.getContext('2d')!
  ctx.fillStyle = FRAME
  ctx.fillRect(0, 0, WIDTH, height)

  ctx.save()
  ctx.translate(MARGIN, MARGIN)
  ctx.beginPath()
  ctx.roundRect(0, 0, SIDE, SIDE, 16)
  ctx.clip()
  background(ctx, dark)
  panel(ctx)
  ctx.restore()

  below(ctx)
  return new Promise((resolve, reject) =>
    canvas.toBlob((blob) => (blob ? resolve(blob) : reject(new Error('Could not create the image'))), 'image/png'),
  )
}

function caption(ctx: Context, day: number, baseline: number) {
  text(ctx, formatLong(day), MARGIN, baseline, `600 36px ${MONO}`, INK)
  text(ctx, 'Orrery', WIDTH - MARGIN, baseline, `30px ${SANS}`, INK_2, 'right')
}

/** The solar system as the chart shows it, with the Moon in both hemispheres. */
export function orreryCard(day: number, settings: Settings): Promise<Blob> {
  const colors = theme()
  const moonTop = MARGIN + SIDE + 36
  const radius = 62
  const height = moonTop + radius * 2 + 140

  const chart = (ctx: Context) => {
    const c = SIDE / 2
    if (settings.showOrbits) {
      ctx.strokeStyle = colors.orbit
      ctx.lineWidth = UNIT
      PLANETS.forEach((_, i) => {
        ctx.beginPath()
        ctx.arc(c, c, orbitRadius(i) * UNIT, 0, Math.PI * 2)
        ctx.stroke()
      })
    }
    if (settings.showSunHalo) disc(ctx, c, c, 54 * UNIT, 'rgba(242, 107, 42, 0.18)')
    shaded(ctx, c, c, 19 * UNIT, [[0, '#FFF6D6'], [0.52, '#FFB04A'], [1, '#E5561A']])

    PLANETS.forEach((planet, i) => {
      const position = chartPosition(i, planetPosition(planet.id, day).longitude)
      const x = (position.x / 100) * SIDE
      const y = (position.y / 100) * SIDE
      const size = planet.size * UNIT
      if ('ringed' in planet) {
        shaded(ctx, x, y, size / 2, [[0, '#FFD3A8'], [0.7, colors.accent]])
        ctx.strokeStyle = colors.planet
        ctx.lineWidth = 1.5 * UNIT
        ctx.beginPath()
        ctx.ellipse(x, y, size * 1.2, size * 0.18, (-16 * Math.PI) / 180, 0, Math.PI * 2)
        ctx.stroke()
      } else disc(ctx, x, y, size / 2, colors.planet)
      if (!settings.showLabels) return
      const font = `500 ${12 * UNIT}px ${MONO}`
      ctx.font = font
      // Kept inside the panel, which would otherwise cut off names near its edge.
      const half = ctx.measureText(planet.name).width / 2 + 8
      text(ctx, planet.name, Math.min(SIDE - half, Math.max(half, x)), y - size / 2 - 8 * UNIT, font, colors.ink2, 'center')
    })
  }

  const below = (ctx: Context) => {
    const { phaseDeg, illumination } = moon(day)
    const shape = new Path2D(moonPath(phaseDeg, radius, 0))
    for (const [hemisphere, offset, mirror] of [['NH', -130, 1], ['SH', 130, -1]] as const) {
      const x = WIDTH / 2 + offset
      ctx.save()
      ctx.translate(x, moonTop + radius)
      disc(ctx, 0, 0, radius, colors.moonDark)
      ctx.scale(mirror, 1)
      ctx.fillStyle = colors.moonLit
      ctx.fill(shape)
      ctx.restore()
      text(ctx, `${hemisphere} ${Math.round(illumination * 100)}%`, x, moonTop + radius * 2 + 36, `500 26px ${MONO}`, INK_2, 'center')
    }
    caption(ctx, day, height - MARGIN)
  }

  return card(height, colors.dark, chart, below)
}

/** One planet: its model as posed on screen, and the day's measurements. */
export function planetCard(day: number, id: PlanetId, model: HTMLCanvasElement | null): Promise<Blob> {
  const colors = theme()
  const planet = PLANETS[planetIndex(id)]!
  const rows = measurements(id, day)
  const rowTop = MARGIN + SIDE + 24
  const rowHeight = 46
  const height = rowTop + rows.length * rowHeight + 100

  const portrait = (ctx: Context) => {
    text(ctx, planet.tag.toUpperCase(), 48, 70, `500 26px ${MONO}`, colors.ink2)
    text(ctx, planet.name, 48, 146, `700 72px ${SANS}`, colors.ink)
    // The space below the name.
    const top = 170
    const room = SIDE - top - 20
    if (!model) return shaded(ctx, SIDE / 2, top + room / 2, room * 0.36, [[0, planet.color], [1, planet.dark]])
    const scale = Math.min(SIDE / model.width, room / model.height)
    const width = model.width * scale
    const tall = model.height * scale
    ctx.drawImage(model, (SIDE - width) / 2, top + (room - tall) / 2, width, tall)
  }

  const below = (ctx: Context) => {
    rows.forEach(({ label, value }, i) => {
      const baseline = rowTop + i * rowHeight + 31
      text(ctx, label, MARGIN, baseline, `500 24px ${MONO}`, INK_2)
      text(ctx, value, WIDTH - MARGIN, baseline, `600 24px ${MONO}`, INK, 'right')
      ctx.fillStyle = 'rgba(70, 40, 15, 0.13)'
      ctx.fillRect(MARGIN, baseline + 14, SIDE, 1)
    })
    caption(ctx, day, height - MARGIN)
  }

  return card(height, colors.dark, portrait, below)
}
