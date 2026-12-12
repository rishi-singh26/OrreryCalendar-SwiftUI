// The rotatable planet model. A web port of the app's `USDZRenderView`: the same slow
// spin, drag to rotate, pinch to zoom and animated reset. Loaded on demand with three.js.
import { AmbientLight, Box3, DirectionalLight, Group, PerspectiveCamera, Quaternion, Scene, Euler, Vector3, WebGLRenderer } from 'three'
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js'

const FOV = 28
const SPIN_RADIANS_PER_S = Math.PI / 15
const DRAG_RADIANS_PER_PX = 0.01
const MIN_ZOOM = 0.4
const MAX_ZOOM = 4
const RESET_S = 0.4

const UP = new Vector3(0, 1, 0)
const RIGHT = new Vector3(1, 0, 0)
/** Saturn leans toward the viewer, or its flat rings would be edge-on and vanish. */
const RINGED_TILT = new Quaternion().setFromEuler(new Euler(0.38, 0, -0.22))

export function createViewer(host: HTMLElement) {
  const renderer = new WebGLRenderer({ alpha: true, antialias: true })
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2))
  const canvas = renderer.domElement
  canvas.setAttribute('role', 'img')

  const scene = new Scene()
  const camera = new PerspectiveCamera(FOV, 1, 0.1, 200)
  const key = new DirectionalLight(0xffffff, 2.2)
  key.position.set(1, 1, 1)
  const fill = new DirectionalLight(0xffffff, 0.9)
  fill.position.set(-1, 0.5, 0.5)
  scene.add(key, fill, new AmbientLight(0xffffff, 0.9))
  const pivot = new Group()
  scene.add(pivot)

  const loader = new GLTFLoader()
  const cache = new Map<string, Promise<Group>>()
  const orientation = new Quaternion()
  const rest = new Quaternion()
  const step = new Quaternion()
  let ringed = false
  let spinning = true
  let zoom = 1
  let wanted = ''
  let reset: { from: Quaternion; zoom: number; t: number } | null = null

  /** Centres the model and scales its widest side to 2 units, whatever its source units. */
  const load = (url: string) => {
    let model = cache.get(url)
    if (!model) {
      model = loader.loadAsync(url).then(({ scene: loaded }) => {
        const box = new Box3().setFromObject(loaded)
        const size = box.getSize(new Vector3())
        const scale = 2 / Math.max(size.x, size.y, size.z)
        loaded.position.copy(box.getCenter(new Vector3())).multiplyScalar(-scale)
        loaded.scale.setScalar(scale)
        return new Group().add(loaded)
      })
      // A failed load isn't kept, so choosing the planet again retries it.
      model.catch(() => cache.delete(url))
      cache.set(url, model)
    }
    return model
  }

  /** Places the camera so the model is at most 400px across (wider when ringed). */
  const frame = () => {
    const { clientWidth: width, clientHeight: height } = host
    if (!width || !height) return
    renderer.setSize(width, height, false)
    const pixels = ringed ? Math.min(width * 0.88, height * 1.8, 600) : Math.min(width * 0.94, height * 0.96, 400)
    camera.aspect = width / height
    camera.position.z = height / (pixels * Math.tan((FOV * Math.PI) / 360))
    camera.updateProjectionMatrix()
  }
  new ResizeObserver(frame).observe(host)

  let last = 0
  const tick = (now: number) => {
    const dt = Math.min((now - last) / 1000, 0.1)
    last = now
    if (reset) {
      reset.t = Math.min(1, reset.t + dt / RESET_S)
      const eased = reset.t * reset.t * (3 - 2 * reset.t)
      orientation.slerpQuaternions(reset.from, rest, eased)
      zoom = reset.zoom + (1 - reset.zoom) * eased
      if (reset.t === 1) reset = null
    } else if (spinning && pointers.size === 0) {
      // Post-multiplied, so it turns about the planet's own axis.
      orientation.multiply(step.setFromAxisAngle(UP, SPIN_RADIANS_PER_S * dt))
    }
    pivot.quaternion.copy(orientation)
    if (camera.zoom !== zoom) {
      camera.zoom = zoom
      camera.updateProjectionMatrix()
    }
    renderer.render(scene, camera)
  }

  const zoomBy = (factor: number) => {
    reset = null
    zoom = Math.min(MAX_ZOOM, Math.max(MIN_ZOOM, zoom * factor))
  }
  const pointers = new Map<number, { x: number; y: number }>()
  const spread = () => {
    const [a, b] = [...pointers.values()]
    return a && b ? Math.hypot(a.x - b.x, a.y - b.y) : 0
  }
  canvas.addEventListener('pointerdown', (event) => {
    if (event.button !== 0) return
    reset = null
    canvas.setPointerCapture(event.pointerId)
    pointers.set(event.pointerId, { x: event.clientX, y: event.clientY })
  })
  canvas.addEventListener('pointermove', (event) => {
    const previous = pointers.get(event.pointerId)
    if (!previous) return
    // A context menu (Ctrl-click) can swallow the release.
    if (!event.buttons) return void pointers.delete(event.pointerId)
    const before = spread()
    pointers.set(event.pointerId, { x: event.clientX, y: event.clientY })
    if (pointers.size > 1) {
      if (before) zoomBy(spread() / before)
      return
    }
    orientation.premultiply(step.setFromAxisAngle(UP, (event.clientX - previous.x) * DRAG_RADIANS_PER_PX))
    orientation.premultiply(step.setFromAxisAngle(RIGHT, (event.clientY - previous.y) * DRAG_RADIANS_PER_PX))
  })
  const release = (event: PointerEvent) => pointers.delete(event.pointerId)
  canvas.addEventListener('pointerup', release)
  canvas.addEventListener('pointercancel', release)
  canvas.addEventListener('lostpointercapture', release)
  canvas.addEventListener(
    'wheel',
    (event) => {
      event.preventDefault()
      // A trackpad pinch arrives as a wheel event with `ctrlKey` set and small deltas.
      zoomBy(Math.exp(-event.deltaY * (event.ctrlKey ? 0.01 : 0.002)))
    },
    { passive: false },
  )
  // Safari on a Mac reports a trackpad pinch as gesture events instead. On iPad they arrive
  // alongside the touches, which already zoom. Either way the page mustn't zoom.
  let pinch = 1
  for (const type of ['gesturestart', 'gesturechange']) {
    canvas.addEventListener(type, (event) => {
      event.preventDefault()
      const { scale } = event as Event & { scale: number }
      if (type === 'gesturechange' && pointers.size === 0) zoomBy(scale / pinch)
      pinch = scale
    })
  }

  return {
    async show(url: string, name: string, isRinged: boolean): Promise<boolean> {
      wanted = url
      const model = await load(url)
      // Another planet was chosen while this one was downloading.
      if (wanted !== url) return false
      ringed = isRinged
      rest.copy(ringed ? RINGED_TILT : new Quaternion())
      orientation.copy(rest)
      zoom = 1
      reset = null
      pivot.clear().add(model)
      // Posed now rather than on the next tick, so a snapshot can't catch the last pose.
      pivot.quaternion.copy(orientation)
      camera.zoom = zoom
      camera.updateProjectionMatrix()
      canvas.setAttribute('aria-label', `3D model of ${name}. Drag to rotate, pinch or scroll to zoom.`)
      if (!canvas.isConnected) host.append(canvas)
      frame()
      return true
    },
    hide() {
      wanted = ''
      // A finger still down never reports lifting from a removed canvas.
      pointers.clear()
      pivot.clear()
      canvas.remove()
    },
    setActive(active: boolean) {
      last = performance.now()
      renderer.setAnimationLoop(active ? tick : null)
    },
    setSpinning(value: boolean) {
      spinning = value
    },
    /** A copy of the model as it is posed now, or `null` when none is showing. */
    snapshot(): HTMLCanvasElement | null {
      if (!canvas.isConnected || !canvas.width || !canvas.height) return null
      // The drawing buffer is only readable straight after a render.
      renderer.render(scene, camera)
      const copy = document.createElement('canvas')
      copy.width = canvas.width
      copy.height = canvas.height
      copy.getContext('2d')!.drawImage(canvas, 0, 0)
      return copy
    },
    reset() {
      reset = { from: orientation.clone(), zoom, t: 0 }
    },
  }
}

export type Viewer = ReturnType<typeof createViewer>
