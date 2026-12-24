---
name: ssr-safety
description: "Pattern: server rendering that matches the browser. Use when a component on a server-rendered page reads the browser, the clock, a random value, locale, storage or the session, or a hydration warning appears."
kind: ai-pattern
pack: frontend
---

# Pattern: SSR Safety

> **Hard rule:** the first browser drawing equals the server's: same elements, order and text. No browser API, clock or random value while drawing. A value that differs is made on one side and passed across. No secret and no other user's data crosses.

Compare the tree, not the bytes. No server drawing (SPA, or a part behind a client-only boundary): this page does not apply. A static export has no request: cookies and headers do not exist.

**`typeof window !== 'undefined'` that changes the markup is the fault, not the fix.** The same check in an effect or a handler is right. Say which place you found.

```tsx
// BAD: two trees, and the server's clock
function Greeting() {
  const dark = typeof window !== 'undefined' && localStorage.getItem('theme') === 'dark';
  return <p className={dark ? 'dark' : ''}>{new Date().toLocaleTimeString()}</p>;
}
// GOOD: made once on the server, passed as data; theme comes from a cookie the server reads
function Greeting({ now, locale, timeZone, theme }: Props) {
  return <p className={theme}>{new Intl.DateTimeFormat(locale, { timeZone, timeStyle: 'short' }).format(now)}</p>;
}
```

## Fix, in this order

1. **Pass it across:** props, Nuxt `useState`, SvelteKit `load`, Angular `TransferState`.
2. **Ids:** the framework's `useId`, not a counter.
3. **Browser only:** read after mount, or a client-only boundary with a fallback of the same size.
4. **Silence one leaf** (`suppressHydrationWarning` on the one time element), with the reason. Never on a container.

## Adapt to the codebase

| Stack | In the browser? | Client-only part | Store on the server |
|---|---|---|---|
| Next, React | effect, mounted flag | `dynamic(..., { ssr: false })` in a Client Component | `useSyncExternalStore` with a server snapshot |
| Nuxt | `import.meta.client` | `<ClientOnly>` | `useState` |
| SvelteKit | `browser` | `{#if browser}` after mount | from `load`; no module-level store |
| Angular | `isPlatformBrowser`, `afterNextRender` | `@defer` | `TransferState` |
| React Router | effect, mounted flag | `<ClientOnly>` | loader data |

## Data and the line between server and browser

- Fetch with the framework's server-aware call: `useFetch` or `useAsyncData` with a key, `load`, a Server Component's `await`. A bare fetch in a component that also runs in the browser runs twice.
- The key holds every input, tenant and user included: a shared key shows one customer another's data.
- The tenant and the user come across as data. The browser never works them out again from a cookie or an address.
- Module-level state on the server is shared by all requests: keep user data out of it.
- A file with a secret or a database call is marked server-only (`server-only`, `.server`, `$lib/server`), so a browser import fails the build.
- What is passed to the browser is readable: send the fields shown, not the record.

## Detectors (cite-or-halt)

`ssr-audit` finds and proves these.

1. Browser API at module level. 2. Environment check that changes the markup. 3. Clock or random value while drawing. 4. Async data with no key, or a key that misses tenant or user. 5. Date or number with no locale or time zone. 6. Suppression on a container, or with no reason. 7. Store with no server snapshot.

## Closure verbs

`move-to-effect` · `wrap-client-only` · `stabilize-value` · `key-async-data` · `pin-format-locale` · `snapshot-external-store` · `justify-suppression` · `halt-handoff`. A clean scan is not proof: load the page and read the console.
