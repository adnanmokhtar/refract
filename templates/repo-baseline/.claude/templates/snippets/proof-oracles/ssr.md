# Proof oracles: server rendering

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Production build driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus what shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible". Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Oracles

- **Build gate** (V115, V116 (Next 16 request APIs), V131): the framework's production build fails on the boundary violation before the fix and passes after it; on the Next App Router, `next build` exits 0 with no `missing-suspense-with-csr-bailout` in its log

## Console hydration

Production build and SSR start. Collect console messages and `pageerror` for one load of the route and fail on the framework's
hydration family: React 19 `Hydration failed because`, `A tree hydrated but some attributes`, `cannot be a child of` / `cannot be a descendant of`; Vue 3.5 `Hydration … mismatch`; Svelte 5 `hydration_mismatch`; Angular `NG050\d` (React production builds report
minified codes through `hydrateRoot`'s `onRecoverableError`). Run once more under `timezoneId: 'Pacific/Kiritimati'` and
`locale: 'ar-SA'`. A message that disappears in a clean browser profile is an extension (`precedents/ui.md` § 45).

## Server render

Production build and its own server. Request the route with no browser: the status is 200 and the server log for that request holds no
`ReferenceError: (window|document|localStorage|sessionStorage|navigator) is not defined`.

## Build gate

The framework's own build is the oracle; the message is the evidence (strings read from Next 16.3.8):

- a server module imported by a client module: add `import 'server-only'` to it; `next build` fails with `This module cannot be imported from a Client Component module.`, which proves the client reaches it;
- a function or class instance passed from a Server to a Client Component: seen only by `next build && next start` **and a request**,
  which logs `Functions cannot be passed directly to Client Components unless you explicitly expose it by marking it with "use server"`
  or `Only plain objects, and a few built-ins, can be passed to Client Components from Server Components.`;
- `dynamic(…, { ssr: false })` in a Server Component: `` `ssr: false` is not allowed with `next/dynamic` in Server Components ``;
- synchronous `params` / `searchParams` / `cookies()` / `headers()`: removed in Next 16, so `next build` type errors (with
  `next typegen` route types);
- `useSearchParams()` with no `<Suspense>` boundary (V131, App Router only): `next build` (or `next build --debug-prerender`, which names
  the component) exits non-zero, or prerenders the route as client-only with `missing-suspense-with-csr-bailout` in the log.

## Server + client request count

One navigation, counted on both sides: the API's access log (or a mock API that tells server fetches apart by `user-agent` or an
`x-ssr` header) and the browser's requests after hydration. The same URL fetched by both is a double fetch. After the fix each URL
appears once.

## Cross-request leak probe

Against the production server, 60 interleaved concurrent requests: two signed-in sessions whose page carries a unique marker
(`ZZ_U1_MARK`, `ZZ_U2_MARK`) and every sixth one anonymous. A marker in anyone else's HTML confirms the class (blocker when the state
holds user or tenant data). Also request as U1, then anonymously.

0 of 60 is evidence, not proof: interleaving depends on the server's concurrency, so cite the module-scope variable as the mechanism
and keep the row `report-flagged` until a deterministic test (two requests with an awaited gap that writes and then reads the shared
value) fails.

## Class variants

### V107. Hydration mismatch: console hydration

- **Proof**: a production SSR load logs no framework hydration message and throws no `pageerror`
- `Date`, `Math.random()` or `crypto.randomUUID()` in render; locale and time-zone formatting; a `typeof window` branch; storage or `matchMedia` in initial state; invalid nesting (`div` in `p`, `a` in `a`); under the far time zone and an RTL locale

### V114. Browser global during SSR: server render

- **Proof**: a production SSR server answers the route 200 and logs no `ReferenceError` for a browser global
- module scope; the render body; a plugin or composable at module top; a SvelteKit universal `load`; a React Router route-module body; Angular DOM access outside `afterNextRender`

### V115. Server → client boundary: build gate

- a server module or secret imported by a client module; a function or class instance passed as a prop; `ssr: false` in a Server Component; a secret-reading module with no `server-only`

### V116. SSR data semantics: server + client request count, build gate

- **Proof**: one navigation fetches each URL once across the server render and the hydrated client
- Nuxt `await $fetch` in setup; an unkeyed `useAsyncData` in a reused composable; a SvelteKit universal `load` with the global `fetch` or axios; Angular without `withHttpTransferCache`
- Next 16 synchronous request APIs; `cookies()` in a layout making the subtree dynamic

### V117. Cross-request state on the server: cross-request leak probe

- **Proof**: 60 interleaved requests as two users and anonymous never return another session's marker
- module `let`; a module `Map` / `Set` cache; module-scope `ref` / `reactive` / `writable` / signal / `$state`; a Zustand or Pinia store created at module scope and imported by SSR
- `axios.defaults.headers.Authorization`; a server-side `i18next.changeLanguage`; a global dayjs / moment locale
