import { rmSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { defineConfig, type Plugin } from 'vite'

const path = (relative: string) => fileURLToPath(new URL(relative, import.meta.url))

/**
 * The site is built into `docs/`, which also holds the README images, so Vite's
 * `emptyOutDir` can't be used. This removes only what an earlier build wrote.
 */
function cleanSiteOutput(): Plugin {
  const generated = ['index.html', '.nojekyll', 'licenses.txt', 'app', 'assets', 'img', 'models']
  return {
    name: 'clean-site-output',
    apply: 'build',
    buildStart() {
      for (const entry of generated) rmSync(path(`../docs/${entry}`), { recursive: true, force: true })
    },
  }
}

export default defineConfig({
  // Relative URLs, so the site works at a domain root and under /<repository>/ alike.
  base: './',
  plugins: [cleanSiteOutput()],
  build: {
    outDir: '../docs',
    emptyOutDir: false,
    // three.js is loaded only when a planet is opened, so its size is expected.
    chunkSizeWarningLimit: 800,
    rolldownOptions: {
      input: { landing: path('index.html'), app: path('app/index.html') },
    },
  },
})
