# Moving between pages: N1 to N8

Open it when the app feels slow from page to page, for each new route, or under `/bundle-perf` N1. Most of a session is the second to the fiftieth page, and nobody measures it.

Read the router, the main navigation, the shared link components and every handler that navigates, or `bash scripts/between-pages.sh <repo-root>` from the skill's folder: group N feeds class N below.
Make one row for each route: prefetch, loading screen, back button, finding.

| Framework | Prefetch comes from | Default |
|---|---|---|
| Next App Router | `<Link>` | on screen, in production |
| Nuxt | `<NuxtLink>` | on screen |
| SvelteKit | `data-sveltekit-preload-data` | off until set |
| React Router, TanStack | `<Link prefetch>`, `<Link preload>` | off |
| Vue Router, plain React Router | nothing by itself | none |
| Angular | `withPreloading(…)`, `ngx-quicklink` | none |

- **N1 No prefetch.** A plain `<a href="/…">` in a component loads the page whole on the press; `prefetch={false}`. Safe: sign-out, heavy or paged links, a file download.
- **N2 No speculation rules**, only where no framework link can help (another app, a docs site) and the next page is a plain GET. Never prerender sign-out or delete. Reported for a decision.
- **N3 The back button reloads.** An `unload` listener; a `beforeunload` that is always on (right only while a form has unsaved changes); an open socket, channel or `indexedDB` with no `pagehide`. Libraries add listeners no search sees: Lighthouse `bf-cache` names the real reason.
- **N4 Nothing shows after the press.** An awaiting `page.tsx` with no `loading.tsx` beside or above it; an outlet with no pending state. The placeholder keeps the final size.
- **N5 A full reload from code:** `location.href =`, `location.assign(`. Safe: another site, after sign-out, after a new version.
- **N6 Lost scroll:** `scrollRestoration = 'manual'` with nothing that restores it.
- **N7 View transitions** wrap the page change, never the request, and are off under `prefers-reduced-motion`.
- **N8 A page change nobody hears** is `a11y-code-scan` §5: one finding, there.

Proof. N1, N4: the next page's file is asked for before the press, and the placeholder paints before the data. N3: a back press reports `persisted === true`. Not run: `Unconfirmed` with the test. What looks wrong and is not: `precedents/ui.md` § 27. Field numbers need `web-vitals-field`
(performance); without it say `INP: no field source`. A slow server page is `streaming-ssr`'s, the first load `lighthouse-ci`'s.

One line per site as in the skill's report, with what the user feels. Close with N1 to N8.
