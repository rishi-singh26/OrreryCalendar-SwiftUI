// How planets travel along their orbits after a date jump: a port of the app's
// `OrreryEntranceAnimation` timing and `OrreryGeometry.interpolatedAngleDeg`.

const MIN_MS = 500
const MAX_MS = 1300

/** Outer orbits take a little longer, so the motion staggers outward. */
export const sweepDuration = (index: number, count: number) => MIN_MS + ((MAX_MS - MIN_MS) * index) / (count - 1)

export const easeOut = (t: number) => 1 - (1 - Math.min(1, Math.max(0, t))) ** 3

/**
 * Degrees to travel from one longitude to another. Forward in time goes counter-clockwise
 * (positive), backward goes clockwise, whichever arc is shorter.
 */
export function sweepDelta(from: number, to: number, forward: boolean): number {
  const ahead = (((to - from) % 360) + 360) % 360
  return forward || ahead === 0 ? ahead : ahead - 360
}
