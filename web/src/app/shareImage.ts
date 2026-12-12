// Draws the share card to a canvas, matching the polaroid preview in the drawer.
import { planetPosition } from '../core/astronomy'
import { chartPosition, PLANETS } from '../core/planets'
import { formatLong } from '../core/utcDay'

const SIDE = 920
const MARGIN = 40
const MONO = '"SF Mono", "JetBrains Mono", ui-monospace, Menlo, monospace'
const SANS = '-apple-system, BlinkMacSystemFont, "Inter", sans-serif'

/** An elliptical glow, centred and sized as fractions of the square, like the CSS one. */
function glow(ctx: CanvasRenderingContext2D, rx: number, ry: number, cx: number, cy: number, rgb: string, fadeAt: number) {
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

function disc(ctx: CanvasRenderingContext2D, x: number, y: number, r: number) {
  ctx.beginPath()
  ctx.arc(x, y, r, 0, Math.PI * 2)
  ctx.fill()
}

export async function shareImage(day: number): Promise<Blob> {
  await document.fonts.load(`600 36px ${MONO}`)
  const canvas = document.createElement('canvas')
  canvas.width = SIDE + MARGIN * 2
  canvas.height = SIDE + MARGIN * 2 + 100
  const ctx = canvas.getContext('2d')!

  ctx.fillStyle = '#FFFDF9'
  ctx.fillRect(0, 0, canvas.width, canvas.height)

  ctx.save()
  ctx.translate(MARGIN, MARGIN)
  ctx.beginPath()
  ctx.rect(0, 0, SIDE, SIDE)
  ctx.clip()
  ctx.fillStyle = '#F8DDC2'
  ctx.fillRect(0, 0, SIDE, SIDE)
  glow(ctx, 0.9, 0.7, 0.35, 1.1, '249, 212, 122', 0.65)
  glow(ctx, 0.9, 0.7, 0.92, 0, '255, 174, 133', 0.6)

  const sun = 0.035 * SIDE
  const c = SIDE / 2
  const core = ctx.createRadialGradient(c - sun * 0.24, c - sun * 0.32, 0, c, c, sun)
  core.addColorStop(0, '#FFF6D6')
  core.addColorStop(0.52, '#FFB04A')
  core.addColorStop(1, '#E5561A')
  ctx.fillStyle = core
  disc(ctx, c, c, sun)

  ctx.fillStyle = '#2A1B10'
  PLANETS.forEach((planet, i) => {
    const { x, y } = chartPosition(i, planetPosition(planet.id, day).longitude)
    disc(ctx, (x / 100) * SIDE, (y / 100) * SIDE, ((planet.size / 640) * SIDE) / 2)
  })
  ctx.restore()

  const baseline = SIDE + MARGIN * 2 + 40
  ctx.fillStyle = '#20140B'
  ctx.font = `600 36px ${MONO}`
  ctx.fillText(formatLong(day), MARGIN, baseline)
  ctx.fillStyle = '#6A5242'
  ctx.font = `30px ${SANS}`
  ctx.textAlign = 'right'
  ctx.fillText('Orrery', canvas.width - MARGIN, baseline)

  return new Promise((resolve, reject) =>
    canvas.toBlob((blob) => (blob ? resolve(blob) : reject(new Error('Could not create the image'))), 'image/png'),
  )
}
