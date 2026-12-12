/**
 * The Moon's lit region as SVG path data: a port of the app's `MoonPhaseShape.vertices`,
 * an outer half-circle closed by the terminator's half-ellipse, sampled as a polygon.
 * This is the Northern Hemisphere view; mirror it for the Southern.
 */
export function moonPath(phaseDeg: number, radius: number, center: number, samples = 48): string {
  const f = ((phaseDeg % 360) + 360) / 360 % 1
  const xRadius = Math.abs(Math.cos(f * 2 * Math.PI)) * radius
  const outerSign = f < 0.5 ? 1 : -1
  const innerSign = f < 0.25 || f > 0.75 ? outerSign : -outerSign

  const points: string[] = []
  const add = (x: number, phi: number) =>
    points.push(`${(center + x * Math.cos(phi)).toFixed(2)} ${(center + radius * Math.sin(phi)).toFixed(2)}`)
  // Top to bottom down the outer limb, then back up the terminator.
  for (let i = 0; i <= samples; i++) add(outerSign * radius, -Math.PI / 2 + (i / samples) * Math.PI)
  for (let i = 0; i <= samples; i++) add(innerSign * xRadius, Math.PI / 2 - (i / samples) * Math.PI)
  return `M${points.join('L')}Z`
}
