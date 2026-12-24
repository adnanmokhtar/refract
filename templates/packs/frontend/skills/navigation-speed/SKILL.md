---
name: navigation-speed
description: "Use when an app feels slow while moving between its pages, or when asked to check page-to-page speed: links that do not prefetch, full reloads, no loading screen, back button that reloads, lost scroll position, a page change a screen reader never hears."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: navigation-speed

Most of a session is the second to the fiftieth page, and nobody measures it.

## Run

Read the router, the main navigation, the shared link components and every handler that navigates. With a shell: `bash scripts/navigation-speed.sh <repo-root>` from this skill's folder; without one, search each § for its words (`checked (manual)`).
Make one row for each route: prefetch, loading screen, back button, finding.

| Framework | Prefetch comes from | Default |
|---|---|---|
| Next App Router | `<Link>` | on screen, in production |
| Nuxt | `<NuxtLink>` | on screen |
| SvelteKit | `data-sveltekit-preload-data` | off until set |
| React Router, TanStack | `<Link prefetch>`, `<Link preload>` | off |
| Vue Router, plain React Router | nothing by itself | none |
| Angular | `withPreloading(…)`, `ngx-quicklink` | none |

## Classes

### 1. A link that does not prefetch
Words: `<a href="/` inside a component, `prefetch={false}`. The page loads whole on the press. Safe: sign-out, heavy or paged links, a file download.

### 2. Document navigation with no speculation rules
Only where the framework link cannot help (no client router, another app, a docs site) and the next page is a plain GET with no side effect. Never prerender sign-out or delete. Reported for a decision, with who owns the list.

### 3. A page the back button cannot restore
Words: `'unload'`, `'beforeunload'`; `new WebSocket`, `EventSource`, `BroadcastChannel`, `indexedDB` in a file with no `pagehide`. Use `pagehide` or `visibilitychange`; a `beforeunload` added only while a form has unsaved changes is right. Libraries add listeners no search sees: Lighthouse `bf-cache` names the real reason. `no-store` is only a note.

### 4. Nothing shows after the press
Words: a `page.tsx` that awaits with no `loading.tsx` beside or above it; a router outlet with no `useNavigation`, `navigating` or loading indicator. The placeholder keeps the final size.

### 5. A full reload from code
Words: `window.location.href =`, `location.assign(`. State and cache are lost. Safe: another site, after sign-out, after a new version.

### 6. Lost scroll position
Words: `scrollRestoration = 'manual'` with nothing that restores it.

### 7. View transitions
Words: `startViewTransition`, `view-transition-name`. It wraps the page change, never the request; it is off under `prefers-reduced-motion`.

### 8. A page change nobody hears
Words: `aria-live`, `.focus()`. None in an app with a client router is the fault, unless the router announces (Next App Router, SvelteKit): name its mechanism. One live region in the shell, not one per page. Name the line that does it before calling it done.

## Proof and report

§1, §4: the next page's file is asked for before the press, and the placeholder paints before the data. §3: a back press reports `persisted === true`. §8: focus or announced text after a click. `precedents/ui.md` § 27.

One line per site, opening with its own `path:line`: the §, the route, what the user feels, the proof, the fix. Not run: `Unconfirmed` with the test. Close with all eight classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)`.

Neighbours: `streaming-ssr` (a slow server page), `code-splitting` pattern, `lighthouse-ci` (first load). Field numbers need `web-vitals-field` (performance); without it say `INP: no field source`.
