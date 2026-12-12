// `localStorage` can be unavailable (private windows, blocked storage). The app then
// works for the visit and simply doesn't remember anything.

export function read(key: string): string | null {
  try {
    return localStorage.getItem(key)
  } catch {
    return null
  }
}

export function write(key: string, value: string): void {
  try {
    localStorage.setItem(key, value)
  } catch {
    // Nothing to do: see above.
  }
}
