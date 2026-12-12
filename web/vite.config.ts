import { fileURLToPath } from 'node:url'
import { defineConfig } from 'vite'

const path = (relative: string) => fileURLToPath(new URL(relative, import.meta.url))

export default defineConfig({
  // Relative URLs, so the site works at a domain root and under /<repository>/ alike.
  base: './',
  build: {
    // three.js is loaded only when a planet is opened, so its size is expected.
    chunkSizeWarningLimit: 800,
    rolldownOptions: {
      input: {
        landing: path('index.html'),
        app: path('app/index.html'),
        privacy: path('privacy-policy.html'),
        terms: path('terms-of-service.html'),
        acknowledgements: path('acknowledgements.html'),
      },
    },
  },
})
