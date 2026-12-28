---
track: web-frontend-nextjs
signals:
  - { kind: file, glob: "**/next.config.js",                  weight: 8 }
  - { kind: file, glob: "**/next.config.mjs",                 weight: 8 }
  - { kind: file, glob: "**/next.config.ts",                  weight: 8 }
  - { kind: dep,  ecosystem: npm, name: "next",               weight: 10 }
  - { kind: dep,  ecosystem: npm, name: "react",              weight: 3 }
  - { kind: dep,  ecosystem: npm, name: "react-dom",          weight: 2 }
  - { kind: file, glob: "**/app/page.tsx",                    weight: 4 }
  - { kind: file, glob: "**/app/page.jsx",                    weight: 4 }
  - { kind: file, glob: "**/app/layout.tsx",                  weight: 4 }
  - { kind: file, glob: "**/pages/index.tsx",                 weight: 3 }
  - { kind: file, glob: "**/pages/_app.tsx",                  weight: 3 }
  - { kind: negative, glob: "**/nuxt.config.ts",              weight: -10 }
  - { kind: negative, glob: "**/svelte.config.js",            weight: -10 }
threshold: 10
exclusive-with:
  - web-frontend-vue
  - web-frontend-svelte
  - web-frontend-angular
  - web-frontend-nuxt
---

# Detection: web-frontend-nextjs

The `next` dependency alone selects it; so does `next.config.*` with one router file. `nuxt.config.ts` and `svelte.config.js` count against
it. App Router and Pages Router are one track: Phase 2 raises `detected.app-router` and `detected.pages-router`, and `pack.md` emits for
each. A repo with both gets both, and an open decision on which one stays.
