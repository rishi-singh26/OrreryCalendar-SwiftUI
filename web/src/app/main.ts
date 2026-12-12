import '@fontsource/inter/latin-400.css'
import '@fontsource/inter/latin-500.css'
import '@fontsource/inter/latin-600.css'
import '@fontsource/inter/latin-700.css'
import '@fontsource/jetbrains-mono/latin-400.css'
import '@fontsource/jetbrains-mono/latin-500.css'
import '@fontsource/jetbrains-mono/latin-600.css'
import './app.css'

import { moon } from '../core/astronomy'
import { AutoPlayTimer, rateById, RATES, step } from '../core/autoplay'
import { isPlanetId, planetIndex, PLANETS, type PlanetId } from '../core/planets'
import { DAY, formatLong, formatShort, parseISODay, toISODay, today } from '../core/utcDay'
import { createCalendar } from './calendar'
import { createOrreryView } from './chart'
import { $, $$, setText } from './dom'
import { createPlanetView } from './planetView'
import { createSaved } from './saved'
import { loadSaved, SAVED_KEY, storeSaved, type SavedDate } from './savedDates'
import { loadSettings, RANGE_PRESETS, saveSetting, type Settings } from './settings'
import { orreryCard, planetCard } from './shareImage'
import { clampDay, dateRange, rangeHolding, Store, type Overlay, type State } from './store'
import { createTimeline } from './timeline'

// A shared link can open on a given date and planet: ?date=2020-12-21&planet=saturn
const query = new URLSearchParams(location.search)
const settings = loadSettings()
const linkedPlanet = query.get('planet')
const linkedDay = parseISODay(query.get('date') ?? '')

// A linked date outside this visitor's range widens it for the visit, without saving that.
let linkNotice = ''
if (linkedDay !== null) {
  const range = rangeHolding(linkedDay, settings)
  if (range === undefined) linkNotice = `The linked date is more than ${Math.max(...RANGE_PRESETS)} years away, so it can’t be shown.`
  else if (range !== settings.rangeYears) {
    settings.rangeYears = range
    linkNotice = `Date range widened to ±${range} years to show the linked date.`
  }
}

const store = new Store({
  view: isPlanetId(linkedPlanet) ? 'planet' : 'orrery',
  overlay: 'none',
  day: clampDay(linkedDay ?? today(), dateRange(settings)),
  jump: 0,
  planet: isPlanetId(linkedPlanet) ? linkedPlanet : 'earth',
  calMonth: null,
  settings,
  saved: loadSaved(),
  playing: false,
})

// ---------- Auto play ----------

const timer = new AutoPlayTimer()

function stopPlay() {
  timer.stop()
  if (store.state.playing) store.set({ playing: false })
}

function startPlay() {
  store.set({ playing: true })
  timer.start(
    () => rateById(store.state.settings.autoPlayRate).daysPerSecond,
    (days) => {
      const { day, settings } = store.state
      const { min, max } = dateRange(settings)
      const result = step(day, days, settings.autoPlayDirection, min, max)
      store.set({ day: result.day })
      if (!result.hitEdge) return
      stopPlay()
      toast(`Auto Play reached the end of the ±${settings.rangeYears} year range.`)
    },
  )
}

const togglePlay = () => (store.state.playing ? stopPlay() : startPlay())

// ---------- Actions ----------

/** A date change made by the visitor. Dragging the timeline always pauses playback. */
function goTo(day: number, patch: Partial<State> = {}, scrubbing = false) {
  if (scrubbing || store.state.settings.autoPlayManualChange === 'pause') stopPlay()
  const next = clampDay(day, dateRange(store.state.settings))
  const jumped = !scrubbing && next !== store.state.day
  store.set({ ...patch, day: next, jump: store.state.jump + (jumped ? 1 : 0) })
}

const open = (overlay: Overlay) => store.set({ overlay, calMonth: null })
const openPlanet = (planet: PlanetId) => store.set({ view: 'planet', planet, overlay: 'none' })

function updateSetting<K extends keyof Settings>(key: K, value: Settings[K]) {
  saveSetting(key, value)
  const next = { ...store.state.settings, [key]: value }
  if (!next.autoPlayEnabled) stopPlay()
  // Narrowing the range can leave the selected day outside it.
  store.set({ settings: next, day: clampDay(store.state.day, dateRange(next)) })
}

function setSaved(saved: SavedDate[]) {
  storeSaved(saved)
  store.set({ saved })
}

function saveCurrent() {
  const { day, saved } = store.state
  const date = toISODay(day)
  if (saved.some((entry) => entry.date === date)) return toast(`${formatShort(day)} is already saved.`)
  const m = moon(day)
  // `randomUUID` is missing over plain HTTP, as when testing on a local network.
  const id = crypto.randomUUID?.() ?? `${Date.now()}-${Math.random().toString(36).slice(2)}`
  const entry = { id, date, title: 'Saved view', note: `${m.name}, ${Math.round(m.illumination * 100)}% lit` }
  setSaved([entry, ...saved])
  toast(`Saved ${formatShort(day)}.`)
}

// ---------- Toast ----------

let toastTimer: ReturnType<typeof setTimeout> | undefined

/** Puts the toast in the top layer, inside the open modal dialog so it isn't inert. */
function raiseToast() {
  const node = $('#toast')
  if (node.matches(':popover-open')) node.hidePopover()
  ;(document.querySelector('dialog:modal') ?? $('#root')).append(node)
  node.showPopover()
}

function toast(message: string) {
  const node = $('#toast')
  raiseToast()
  node.textContent = message
  void node.offsetWidth // So the fade starts from the hidden state.
  node.classList.add('show')
  clearTimeout(toastTimer)
  toastTimer = setTimeout(() => node.classList.remove('show'), 3000)
}

// ---------- Controls ----------

for (const button of $$('[data-view]')) button.addEventListener('click', () => store.set({ view: button.dataset.view as State['view'] }))
for (const button of $$('[data-today]')) button.addEventListener('click', () => goTo(today(), { calMonth: null }))
for (const button of $$('[data-close]')) button.addEventListener('click', () => open('none'))
for (const button of $$('[data-open]')) button.addEventListener('click', () => open(button.dataset.open as Overlay))
$('#open-date').addEventListener('click', () => open(store.state.overlay === 'date' ? 'none' : 'date'))

$('#prev-day').addEventListener('click', () => goTo(store.state.day - DAY))
$('#next-day').addEventListener('click', () => goTo(store.state.day + DAY))
$('#play').addEventListener('click', togglePlay)
$('#save-current').addEventListener('click', saveCurrent)
$('#bookmark').addEventListener('click', saveCurrent)

// ---------- Share ----------

const planetView = createPlanetView((planet) => store.set({ planet }), () => store.state)
const preview = $<HTMLImageElement>('#share-image')
const download = $<HTMLAnchorElement>('#download-image')
let shareRequest = 0

function clearShareImage() {
  if (preview.src) URL.revokeObjectURL(preview.src)
  preview.removeAttribute('src')
  preview.hidden = true
  download.removeAttribute('href')
  download.setAttribute('aria-disabled', 'true')
}

/** Opens the share popup and draws a card of what is on screen. */
async function share() {
  // Holds the date still, so the image matches what is behind the popup.
  stopPlay()
  const state = store.state
  const request = ++shareRequest
  clearShareImage()
  setText($('#share-status'), 'Creating image…')
  open('share')

  const planet = state.view === 'planet' ? PLANETS[planetIndex(state.planet)]! : null
  const subject = planet?.name ?? 'the solar system'
  try {
    const image = planet
      ? await planetCard(state.day, planet.id, await planetView.capture())
      : await orreryCard(state.day, state.settings)
    // The popup was reopened while this one was being drawn.
    if (request !== shareRequest) return
    preview.src = download.href = URL.createObjectURL(image)
    preview.alt = `Share card of ${subject} on ${formatLong(state.day)}`
    preview.hidden = false
    download.download = `Orrery ${planet ? `${planet.name} ` : ''}${toISODay(state.day)}.png`
    download.removeAttribute('aria-disabled')
    setText($('#share-status'), '')
  } catch (error) {
    console.error(error)
    if (request === shareRequest) setText($('#share-status'), 'Couldn’t create the image.')
  }
}

$('#open-share').addEventListener('click', share)

$('#copy-link').addEventListener('click', async () => {
  const url = new URL(location.pathname, location.origin)
  url.searchParams.set('date', toISODay(store.state.day))
  if (store.state.view === 'planet') url.searchParams.set('planet', store.state.planet)
  try {
    await navigator.clipboard.writeText(url.href)
    toast('Link copied.')
  } catch {
    toast('Couldn’t copy the link.')
  }
})

// ---------- Settings ----------

for (const button of $$('[data-switch]')) {
  const key = button.dataset.switch as 'showOrbits' | 'showLabels' | 'showSunHalo' | 'largeMoon' | 'autoPlayEnabled'
  button.addEventListener('click', () => updateSetting(key, !store.state.settings[key]))
}
for (const button of $$('[data-appearance]')) {
  button.addEventListener('click', () => updateSetting('appearanceMode', button.dataset.appearance as Settings['appearanceMode']))
}

function picker(selector: string, key: keyof Settings, options: [value: string, label: string][]) {
  const select = $<HTMLSelectElement>(selector)
  select.append(...options.map(([value, label]) => new Option(label, value)))
  select.addEventListener('change', () => updateSetting(key, key === 'rangeYears' ? Number(select.value) : select.value))
  return (settings: Settings) => (select.value = String(settings[key]))
}

const pickers = [
  picker('#speed', 'autoPlayRate', RATES.map((r) => [r.id, r.short])),
  picker('#set-rate', 'autoPlayRate', RATES.map((r) => [r.id, r.label])),
  picker('#set-direction', 'autoPlayDirection', [['forward', 'Forward'], ['backward', 'Backward']]),
  picker('#set-manualChange', 'autoPlayManualChange', [['pause', 'Pause'], ['keepPlaying', 'Keep Playing']]),
  picker('#set-rangeYears', 'rangeYears', RANGE_PRESETS.map((years) => [String(years), `± ${years} years`])),
]

// ---------- Dialogs ----------

const OVERLAYS = ['date', 'saved', 'settings', 'share', 'about'] as const
const dialogFor = (name: Exclude<Overlay, 'none'>) => $<HTMLDialogElement>(`#ov-${name}`)

/** Acknowledgements sits on top of Settings, so closing it goes back there. */
const dismiss = () => open(store.state.overlay === 'about' ? 'settings' : 'none')

document.addEventListener('keydown', (event) => {
  if (event.key !== 'Escape' || store.state.overlay === 'none') return
  event.preventDefault() // Stops the browser closing the dialog behind the store's back.
  dismiss()
})

// The date picker isn't modal: pressing anywhere else closes it.
document.addEventListener('pointerdown', (event) => {
  if (store.state.overlay === 'date' && !(event.target as Element).closest('#ov-date, #open-date')) open('none')
})

for (const name of OVERLAYS) {
  const dialog = dialogFor(name)
  // Closed by the browser itself, such as by a system back gesture.
  dialog.addEventListener('close', () => {
    if (!dialog.open && store.state.overlay === name) dismiss()
  })
  if (name === 'date') continue
  // A click on the backdrop reports the dialog as its target, from outside its box.
  const onBackdrop = (event: MouseEvent) => {
    const box = dialog.getBoundingClientRect()
    const inside = event.clientX >= box.left && event.clientX <= box.right && event.clientY >= box.top && event.clientY <= box.bottom
    return event.target === dialog && !inside
  }
  let pressed = false
  dialog.addEventListener('pointerdown', (event) => (pressed = onBackdrop(event)))
  dialog.addEventListener('click', (event) => {
    if (pressed && onBackdrop(event)) dismiss()
  })
}

let shownOverlay: Overlay = 'none'
let returnFocus: HTMLElement | null = null

/** Opens and closes the dialogs to match the state, and returns focus afterwards. */
function syncOverlay({ overlay }: State) {
  if (overlay === shownOverlay) return
  if (shownOverlay === 'none') returnFocus = document.activeElement as HTMLElement | null
  else dialogFor(shownOverlay).close()
  shownOverlay = overlay
  if (overlay === 'none') returnFocus?.focus()
  else {
    const dialog = dialogFor(overlay)
    if (overlay === 'date') dialog.show()
    else dialog.showModal()
    dialog.focus({ preventScroll: true })
  }
  // A message on screen moves with the change, or it would close or be covered with it.
  if ($('#toast').classList.contains('show')) raiseToast()
}

// ---------- Rendering ----------

const darkScheme = matchMedia('(prefers-color-scheme: dark)')

function syncChrome(state: State) {
  const { settings } = state
  const mode = settings.appearanceMode
  $('#root').classList.toggle('dark', mode === 'dark' || (mode === 'system' && darkScheme.matches))

  setText($('#date-label'), formatLong(state.day))
  $('#orrery-view').hidden = state.view !== 'orrery'
  $('#planet-view').hidden = state.view !== 'planet'
  for (const button of $$('[data-view]')) {
    const on = button.dataset.view === state.view
    button.classList.toggle('on', on)
    button.setAttribute('aria-pressed', String(on))
  }
  $('#open-saved').classList.toggle('on', state.overlay === 'saved')
  $('#open-settings').classList.toggle('on', state.overlay === 'settings' || state.overlay === 'about')
  $('#open-share').classList.toggle('on', state.overlay === 'share')

  const play = $('#play')
  play.hidden = $('#speed-wrap').hidden = !settings.autoPlayEnabled
  play.classList.toggle('is-playing', state.playing)
  play.setAttribute('aria-label', state.playing ? 'Pause' : 'Play')

  for (const button of $$('[data-switch]')) {
    button.setAttribute('aria-checked', String(settings[button.dataset.switch as keyof Settings]))
  }
  for (const button of $$('[data-appearance]')) {
    const on = button.dataset.appearance === mode
    button.classList.toggle('on', on)
    button.setAttribute('aria-pressed', String(on))
  }
  for (const sync of pickers) sync(settings)
}

const renderers = [
  syncChrome,
  createOrreryView(openPlanet),
  planetView.render,
  createTimeline(
    () => store.state.day,
    (day) => goTo(day),
    (day) => goTo(day, {}, true),
  ),
  createCalendar(
    (day) => goTo(day, { overlay: 'none', calMonth: null }),
    (calMonth) => store.set({ calMonth }),
    () => store.state,
  ),
  createSaved(
    (day) => goTo(day, { overlay: 'none', view: 'orrery' }),
    (id) => setSaved(store.state.saved.filter((entry) => entry.id !== id)),
  ),
  syncOverlay,
]

store.subscribe((state) => {
  for (const render of renderers) render(state)
})
darkScheme.addEventListener('change', () => syncChrome(store.state))
// Below 768px the app is replaced by a notice, which an open modal dialog would block and
// behind which the date shouldn't keep advancing.
matchMedia('(min-width: 768px)').addEventListener('change', (event) => {
  if (event.matches) return store.set({})
  stopPlay()
  store.set({ overlay: 'none' })
})
// Another tab changed the saved dates; keep up, or the next save here would undo it.
addEventListener('storage', (event) => {
  if (event.key === SAVED_KEY || event.key === null) store.set({ saved: loadSaved() })
})
if (linkNotice) toast(linkNotice)
