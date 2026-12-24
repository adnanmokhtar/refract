---
name: ssr-audit
description: "Use when asked to audit, review or check a server-rendered web app (Next.js, Nuxt, SvelteKit, Remix, Angular SSR): hydration errors, a page that answers 500, a secret or database helper a browser file could import, one visitor's data shown to another, data fetched twice."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# ssr-audit

A server-rendered page is drawn twice, once on the server and once in the browser. Faults come from the two drawings differing, from the server touching something only a
browser has, from server code or secrets crossing to the browser, and from one visitor's data kept for the next.

## Run

1. **About 40 files or fewer:** read `package.json`, then every page, layout, plugin, loader, store and shared or `lib` module whole, and put each § question to it. No framework
   that renders on a server: every class is `N/A (client-rendered)`, stop.
2. **More, with a shell:** `bash scripts/ssr-audit.sh <repo-root>` from this skill's folder. Group `1a` belongs to §1; its gate stops on a client-rendered app. **No shell:** search each §
   for its words; the row reads `checked (manual)`.
3. For each file decide first where it runs. **Client Components run on the server too**, for the first drawing. Only effects, event handlers, `onMounted`, `onMount`,
   `afterNextRender` and `ssr: false` do not.
4. A helper two files away can hide the clock or the browser call: open what the drawing calls.

A static export has no per-visitor values: §4 then keeps only its build faults.

## Classes

### 1. The two drawings differ
Words: `Date.now`, `new Date()`, `Math.random`, `randomUUID`, `typeof window`, `localStorage`, `matchMedia`, `toLocale`, `Intl.`, `suppressHydrationWarning`.
- A value that changes from call to call (time, random, id) read while drawing.
- Markup that branches on server or browser; first state read from storage, window or a media query; `useSyncExternalStore` with no server value.
- A date or number drawn with the machine's own language or time zone. Both sides need the same explicit locale **and** zone.
- Invalid nesting: a block inside `<p>`, a link in a link, a button in a button, also across components.
- A warning switched off on an element with children. On one leaf that cannot be known (a relative time, the theme on `<html>`) it is a decision, not a fault.

Safe: a Server Component with no client part (never drawn twice); a value made once on the server and passed down; `useId`; the same placeholder on both sides, changed in an effect.
High on a main page, medium elsewhere. Proof: a production build under another zone and language (`Pacific/Kiritimati`, `ar-SA`); no hydration message in the console (V107).

### 2. The server touches the browser
Words: `window.`, `document.`, `localStorage`, `navigator.` at module level, in the drawing, in a SvelteKit `load` of `+page.ts`, in a Nuxt plugin or `setup`, in Angular `ngOnInit`.
It throws on the server, and the page answers 500. A module-level read throws as soon as anything imports the file. Fix: move it into the browser-only step. A guard **inside** the
drawing is §1's fault. High when the page fails. Proof: the production server answers 200 and its log has no `is not defined` (V114).

### 3. What crosses to the browser
Words: `process.env.`, `server-only`, `'use client'`, `dynamic(`, `ssr: false`, a function passed as a prop.
- **A server helper that nothing protects.** List every module that reads a private env var, a token or a key, opens a database, or uses a Node built-in. Each must start with
  `import 'server-only'` (Nuxt, SvelteKit, Remix: sit in `server/`, `$lib/server`, or end in `.server`). If it does not, any client file can import it and the bundler will not stop it.
  In Next its folder, its name and a comment protect nothing. It is a fault even when no client file imports it today. A sibling that has the guard shows the project's rule. Cite the
  line that reads the secret or opens the database.
- A client file that imports such a module, or reads a private env var itself: it ships, or it is `undefined` in the browser.
- A function or class instance passed from a Server Component to a client one. A Server Action may cross; so may plain data, `Date`, `Map`, `Set` and promises.
- `ssr: false` in a Server Component: the build stops.

Safe: a type-only import; a page, layout, route handler, `'use server'` file or config, which is already server-side. Blocker when a secret reaches the browser (also `xss-scan` §12,
security); high when the build or page breaks; medium for a missing guard. Proof: with `import 'server-only'` added, `next build` names any client import (V115).

### 4. Data on the server
Words: `cookies()`, `headers()`, `params.`, `searchParams.`, `$fetch`, `useAsyncData`, `load(`, a module-level `let`, `new Map()`, `create(`.
- **Kept between visitors:** a module-level variable, map, store or client default (`axios.defaults.headers`, `changeLanguage`, a global date locale) written during a request.
  The next visitor reads it. Read every writer first. Safe: React `cache()`, Nuxt `useState`, SvelteKit `event.locals`, `AsyncLocalStorage`, an Angular root service, a fixed table.
- **Kept in a shared cache:** a personal page or answer stored with `revalidate`, a cache tag, `force-static` or `'use cache'`, whose key does not hold the user.
- Next 15 and later: `params`, `searchParams`, `cookies()`, `headers()` are promises. Read without `await` they are `undefined`, or the build fails.
- Fetched twice: Nuxt `$fetch` awaited in `setup`; a SvelteKit `load` that ignores the given `fetch`; Angular with no transfer cache.
- Next: `cookies()` in a layout makes every page under it dynamic. A `fetch` is not cached by default from version 15.
- The tenant or user read from browser storage: the server does not have it.

Blocker when another visitor's data can show; high for a promise read without `await`; medium for double requests.
Proof: two signed-in sessions, 60 mixed requests, no marker of one in the other (V117); one navigation, each address asked once (V116).

### Client-boundary cost (React Server Components)
Every `'use client'` sends that file and all it imports to the browser. A cost, so low; show the bytes per route before and after (V48).
- `CB1`: a client file with no hook, handler, browser API or context can drop the directive, once the build passes without it.
- `CB2`: a client page or layout with large parts that need no browser: move the directive down, pass the rest as `children`.

## Report

One line per site, opening with its own `path:line`: the § and class, where the code runs, the route, what the visitor gets, the proof, the fix with the project's own primitive. A site whose
test did not run is still printed, as `Unconfirmed`, with that test. A dev server proves nothing. Proof variants are in `proof-oracles.md`; what looks wrong and is not, in `precedents/ui.md` § 43-45.

Close with the four classes and `CB`: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)` or `Live, unreviewed (n hits)`; `generic only` on Astro, Solid Start or Qwik.

Never fix by hiding: `suppressHydrationWarning`, `ngSkipHydration` or `ssr: false` over a real difference.

Neighbours: `streaming-ssr` (slow first byte), `routing-scan` §7 (Suspense), `data-exposure-scan` §9 (security: a private page kept by a CDN).
