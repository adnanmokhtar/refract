# Nuxt reference (3.10 and later, 4)

> `nuxt` 4.7.1 on npm, 2026-12-28; Vue 3.5. Component rules: `vue.md`. Docs: https://nuxt.com/docs; they win over this page: say so.

**Machine-readable docs:** none in the package. Index: `https://nuxt.com/llms.txt`. A page of your major: `nuxt.com/raw/docs/4.x/<path>.md` (a `/raw/` in front; adding `.md` alone gives 404).

**What moved.** Nuxt 4 keeps app code in `app/`, shares one answer for one key, returns `undefined` instead of `null` before data, and gives a `shallowRef`: change the whole value, or ask for `deep: true`.

## Data

- `$fetch` only in handlers and server code: in setup it runs twice, on the server and again in the browser. There: `useFetch` or `useAsyncData`.
- **A key with every input,** tenant and user too. Same key, same answer, other user.
- `useState('key', init)` for shared state. A `ref` at module level is shared by every request on the server: one user sees another's.
- `pick` or `transform`: only the fields shown go into the page's payload.
- Forward the user's cookies on the server with `useRequestFetch()`.

## Server and browser

- `runtimeConfig` is private; `runtimeConfig.public` is sent to every browser.
- A page middleware also runs in the browser and is not protection: `server/api` checks the user and the owner itself.
- `routeRules` say how each path is drawn and cached. Never cache a page that holds a user's data.

## Speed, search, languages

- `<NuxtLink>` prefetches on view (`prefetch-on="interaction"`). `<NuxtImg>` with size and `sizes`; the largest one `preload` and `loading="eager"`. `.server.vue` components send no script.
- `useSeoMeta` with functions for loaded values. `createError({ statusCode: 404, fatal: true })` for a missing record.
- `@nuxtjs/i18n` writes `hreflang`, `lang` and `dir` through `useLocaleHead`. `@nuxtjs/sitemap` must be given the dynamic pages.
