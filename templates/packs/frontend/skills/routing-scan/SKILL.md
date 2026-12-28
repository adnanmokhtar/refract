---
name: routing-scan
description: "Use when asked to audit, review or check the pages, links and navigation of a web app: a bad or unknown address, filters lost on reload, a row that is not a link, redirect loops, a protected page that flashes, a Next.js build or prerender that fails on useSearchParams; or slow moves between pages: no prefetch, full reloads, a back button that reloads."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: routing-scan

The address is the one part of the screen a user can keep, share and reload. These faults break it.

## Run

1. **About 40 files or fewer:** read the route table, every page and every component a page renders, whole. Take **every route** through §2 to §8 and
   every list, table and card through §1.
2. **More, with a shell:** `bash scripts/routing-scan.sh <repo-root>` from this skill's folder. **No shell:** search each § for its words;
   the row reads `checked (manual)`.
3. Read the route table and all guards as one picture. Each can be right alone and wrong together.
4. A page's params are read in its own file and in the client components it renders: follow both.
5. **Slow from page to page**, or a new route: N1 to N8 in [`references/between-pages.md`](references/between-pages.md) (prefetch, reloads, back button, loading screen, scroll).

A hit is a fault when a user can open the route, an ordinary move shows it (reload, Back, middle click, an old or typed address, signed out, two fast clicks), and the
router does not already handle it. Read the router's version before you name a built-in.

## Classes

### 1. Moving to a page by click, with no link
Words: `onClick` or `@click` with `push(`, `navigate(`, `goto(`; `onRowClick`.
A row, card or `div` whose only way to a page is a click handler: no new tab, no copied address, nothing for a crawler. Follow a named handler (`onOpen={open}`) to the
element it lands on. Safe: the row also holds a real link to the same place; the button does work first and then moves; Back.
Fix: the router's link, stretched over the row. Medium; high in main navigation; low for a plain button that only navigates.
The keyboard half is `a11y-code-scan` §1: one element, one finding. Proof: Ctrl-click opens a tab (V125).

### 2. The view is not in the address
Words: `useState`, `ref(`, `$state(` for `filter`, `sort`, `page`, `tab`, `search`, `status`, `date`.
Reload, Back or a shared link loses the filter, sort, page, tab or search of a list, search or report. Also: read from the address once and never written back.
Safe: search inside a dialog or picker, wizard steps, a filter that holds personal data. Typing writes with `replace`.
Medium on lists, low elsewhere. Proof: set it, reload, go Back, open the link in a clean browser (V126).

### 3. A param used as it comes
Words: `params.`, `useParams`, `route.params`, `searchParams.get(`, `route.query`, `Number(`, `parseInt(`, ` as `.
Ask what `/x/abc`, `/x/-1`, `?page=0`, `?page=-5`, `?page=9999` and a missing value do. `Number('abc')` is `NaN`, and a `?? 1` does not catch it. A fault when it reaches a
request, a lookup, a loop or the screen. Safe: parsed by a schema, or checked, before use. Medium; high when it reaches a write.
Fix: parse once; send a bad one to the not-found page or a default. Proof: those addresses; no crash, no request with `NaN` or `undefined` (V127).

### 4. An address that does not exist
- A route table with no catch-all and no error element: a blank screen.
- A catch-all page (`[...x]`, `[[...x]]`, `[...rest]`) that never answers not-found: every typo gets a page and a 200. It must check that the thing exists.
- A page for one record that never checks the record came back (`owner: ui-state-scan` §15 when ui-ux is installed).

Safe: Next, Nuxt and SvelteKit answer 404 for paths no file matches; a React Router data router with a root `errorElement`. A single-page app answers 200 for everything:
judge what is shown. Medium; high when a public page answers 200 to anything. Proof: open a made-up address (V128).

### 5. A redirect that never ends
Words: `redirect(`, `beforeEach`, `middleware`, `proxy`, `canActivate`, `/login`.
The guard also runs on the sign-in page; the two sides read the session from different places (a cookie, a store filled later); slash, locale and onboarding redirects feed
each other. Walk it signed out, signed in, and with an expired session. High. Proof: at most one hop on the server (V129).

### 6. A protected page seen before the redirect
Words: `useEffect` or `onMounted` with `push('/login')`, `<Navigate`, `if (!user)`.
The page draws, and sends its requests, before the redirect decides. A guard that draws its children while the session is still loading is the same fault.
Safe: a server redirect, a loader or `canActivate`; a guard that shows a placeholder until the session is known. Medium.
Whether the server refuses those requests is `xss-scan` §16's question (security). Proof: signed out, no protected request leaves (V130).

### 7. A hook that needs a boundary around it (Next: `useSearchParams` with no Suspense)
Words: `useSearchParams(`, `use(`, `useSuspenseQuery(`, `lazy(`.
While a page is built or prerendered, these hooks stop the drawing until the browser has the answer. Without a `<Suspense>` **above** the component the build fails, or the whole
page falls back to the browser. For each component that calls one, open **every** page and component that renders it and look for the boundary around the tag. A boundary around
something else in that file, or inside the component itself, does not count; nor does a sibling component that has one. One finding per component, cited at its own hook call.
Safe: a boundary in a parent or a `loading` file above the page; a route that is dynamic anyway; the page reads `searchParams` and passes it down.
Medium; high on a static or landing page. Proof: `next build` (V131). No such framework: `N/A`.

### 8. The previous page's answer on this page
Words: a request in an effect or `watch` that depends on a route param; `paramMap` with `mergeMap`; a nested `subscribe`.
Two fast clicks, and the slower first answer wins. Also a page that stays mounted when only the param changes and never loads again (Vue Router reuses the component; so
does a React effect with no param in its dependencies). Safe: a loader, a query keyed by the param, an abort, `switchMap`.
Medium; high on a page that writes. Proof: the first answer held 800 ms; the second stays (V110).

## Report

One line per site, opening with its own `path:line`: the § and class, the route, the move that shows it, what the user gets, the proof, the fix with the project's own
router. A site whose test did not run is still printed, as `Unconfirmed`, with that test. Proof variants are in `proof-oracles.md`; what looks wrong and is not, in
`precedents/ui.md` § 17, § 41 and § 70-75.

Close with all eight classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)` or `Live, unreviewed (n hits)`.

Never fix by hiding: `role="link"` on a `div`, a catch that shows the home page, `force-dynamic` only to silence §7.

Neighbours: `a11y-code-scan` §5 (title and focus after a move), `client-data-scan` §3 (typing races); a target
taken from the address (`?returnTo=`) is `ssrf-scan` §7 and `xss-scan` §3 (security).
