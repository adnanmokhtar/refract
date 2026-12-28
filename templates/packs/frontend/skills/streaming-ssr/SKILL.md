---
name: streaming-ssr
description: "Finds the await that holds a whole server-rendered page, and where to place the boundary, when a page shows nothing until its slowest query ends or time to first byte is high. Wrong output or hydration: ssr-audit."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: streaming-ssr

Find the framework, its version and the render entry; without the entry, stop: a boundary in a renderer that buffers changes nothing. `bash scripts/streaming-ssr.sh <repo-root>` from this skill's folder; without a shell read every page, layout and loader whole and mark each `await`. Follow an `await` into its helper: one line may be three queries. Every finding carries the measured time of the slow call; without a measure it is `Unconfirmed`.

| Stack | Boundary | Data |
|---|---|---|
| Next App Router | `<Suspense>` or `loading.tsx` | await inside the child, or pass the promise to `use()` |
| Nuxt | `<Suspense>`, `.server.vue` | `useLazyFetch`, `lazy: true` |
| SvelteKit | `{#await}` | return the promise without `await` |
| React Router, Remix | `<Await>` in `<Suspense>` | the promise in the loader's answer |
| Astro | `server:defer` | the island |
| Plain React | `<Suspense>` with `renderToPipeableStream` | promise to a child |
| Angular | none: it does not stream a late part | `@defer` moves it to the browser; say what is lost |

## Classes (the number is the §)

1. **The whole page waits.** A layout holds every page under it.
2. **Next: no `loading.tsx`** beside the page or above it.
3. **A loader that awaits everything.** Return the needed part awaited and the rest as a promise.
4. **`renderToString` in your own server.** `renderToPipeableStream` (`onShellReady`) or `renderToReadableStream`.
5. **A dynamic page with a large fixed part.** Next 16: `cacheComponents: true`, `"use cache"`, `<Suspense>` around each dynamic part; `experimental_ppr` was removed there and breaks the build. Reported for a decision, naming the parts.

Safe: under 100 ms, first byte under 200 ms, or data that is all above the fold. **Never** stream the main picture, and settle sign-in and redirects before the shell is sent: a sent 200 cannot become a redirect. The placeholder keeps the size. A slow API stays slow: hand it to its owner with the time.

## Proof and report

First byte and first shell byte on a production build, median of five, before and after; the late part still renders (`precedents/performance.md` § 90).

One line per site, opening with its own `path:line`: the §, route, time, boundary, expected time. Close with all five classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)`.
