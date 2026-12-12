/** Static per-planet visual constants, Mercury→Neptune. Order decides the orbit ring. */
export const PLANETS = [
  { id: 'mercury', name: 'Mercury', size: 6, color: '#A39A92', dark: '#4A433E', radius: '2,440 km', tag: 'Closest to the Sun' },
  { id: 'venus', name: 'Venus', size: 9, color: '#EED6A6', dark: '#9C7440', radius: '6,052 km', tag: 'Wrapped in cloud' },
  { id: 'earth', name: 'Earth', size: 9, color: '#3D7FC1', dark: '#123F6B', radius: '6,371 km', tag: 'Home' },
  { id: 'mars', name: 'Mars', size: 7, color: '#E07A4F', dark: '#6E2A14', radius: '3,390 km', tag: 'The red planet' },
  { id: 'jupiter', name: 'Jupiter', size: 16, color: '#E2BD92', dark: '#8A5A33', radius: '69,911 km', tag: 'The largest planet', banded: true },
  { id: 'saturn', name: 'Saturn', size: 13, color: '#EBD3A0', dark: '#9A7A45', radius: '58,232 km', tag: 'The ringed giant', banded: true, ringed: true },
  { id: 'uranus', name: 'Uranus', size: 10, color: '#B5E3E8', dark: '#4E8C96', radius: '25,362 km', tag: 'The tilted ice giant' },
  { id: 'neptune', name: 'Neptune', size: 10, color: '#6E8FE8', dark: '#1E3488', radius: '24,622 km', tag: 'The farthest planet' },
] as const satisfies readonly Planet[]

export interface Planet {
  id: string
  name: string
  /** Dot diameter on the 640-unit chart. */
  size: number
  color: string
  dark: string
  radius: string
  tag: string
  banded?: boolean
  ringed?: boolean
}

export type PlanetId = (typeof PLANETS)[number]['id']

export const isPlanetId = (value: unknown): value is PlanetId => PLANETS.some((p) => p.id === value)

export const planetIndex = (id: PlanetId) => PLANETS.findIndex((p) => p.id === id)

// Chart geometry, in units of a 640×640 canvas. Orbits are evenly spaced, not to scale.
export const CHART_SIZE = 640
export const orbitRadius = (index: number) => 70 + index * 33

/** Position as percentages of the chart. Longitude runs counter-clockwise on screen. */
export function chartPosition(index: number, longitude: number): { x: number; y: number } {
  const r = orbitRadius(index)
  const a = (longitude * Math.PI) / 180
  const c = CHART_SIZE / 2
  return { x: ((c + r * Math.cos(a)) / CHART_SIZE) * 100, y: ((c - r * Math.sin(a)) / CHART_SIZE) * 100 }
}
