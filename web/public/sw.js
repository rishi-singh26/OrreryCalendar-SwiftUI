// The previous website at this domain installed a cache-first service worker from this
// path. Browsers that still have it fetch this file, which removes that worker and its
// cache so they get the current site. This site itself registers no service worker.
self.addEventListener('install', () => self.skipWaiting())
self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      await caches.delete('orrery-calendar-v1')
      await self.registration.unregister()
      for (const client of await self.clients.matchAll({ type: 'window' })) client.navigate(client.url)
    })(),
  )
})
