<!-- setup-project:managed start id=web-frontend-nextjs.ai.conventions.web-frontend-nextjs v=1.0.0 track=web-frontend-nextjs -->
---
track: web-frontend-nextjs
purpose: Stack-specific MUST / MUST-NOT rules for Next.js projects, with project-anchored RATIONALE.
imported-by: templates/tracks/web-frontend-nextjs/pack.md (emitted into ai/conventions/web-frontend-nextjs.md).
---

# Conventions: Next.js

Read the installed version first: caching, `middleware.ts` and the image props changed between 14, 15 and 16. The project's own habits win.

## App Router

- **MUST** keep a route's files under `app/<route>/{page,layout,loading,error}.tsx`. `error.tsx` is a client component and does not catch
  its own `layout.tsx`.
- **MUST** put `"use client"` as low in the tree as it goes: everything a client file imports becomes client too.
- **MUST NOT** import a database client, a secret or a server helper into a client file. Put `import "server-only"` in the helper so that
  the build fails; without it the bundler often says nothing.
- **MUST** pass only serialisable props across the boundary, and only the fields the client needs: the whole object reaches the browser.

## Pages Router (when present)

- **MUST** keep `_app.tsx` and `_document.tsx` minimal.
- **MUST** prefer `getStaticProps` with `revalidate`; `getServerSideProps` only for what is per request.

## Server Actions

- **MUST** check the session, the permission and the input inside every action: it is a public POST endpoint, whoever renders the form.
- **MUST** revalidate what the action changed (`revalidatePath`, or the tag).
- **MUST NOT** log raw `FormData`.

## Data and cache

- **MUST** state the cache of every `fetch()` (`cache:` or `next.revalidate`). Next 14 cached by default, 15 and later do not.
- **MUST** start independent reads together (`Promise.all`); stream the slow ones behind `Suspense`.
- **MUST NOT** put per-user data in a shared cache. `cache()` from React lasts one render; Next's own cache crosses requests:
  `unstable_cache` up to 15, `'use cache'` with `cacheTag` in 16, where `revalidateTag` takes a second argument.

## Access

- **MUST** check access beside the data, in the page, action or route handler that reads it.
  - **Trap:** `middleware.ts` (`proxy.ts` from 16) is for redirects, not the only gate: a matcher misses paths. A layout does not run
    again on client navigation.

## Images, styles, components

- **MUST** use `next/image`, with `width` and `height` or `fill` in a positioned parent plus `sizes`. A static import gives the size.
- **MUST** mark the largest image above the fold, and only it: `priority`, renamed `preload` in 16.
- **MUST** keep one styling system; global styles load from `app/layout.tsx` or `_app.tsx`.

## Environment

- **MUST** validate variables at boot. `NEXT_PUBLIC_` values are public and fixed at build time: one image promoted from staging to
  production keeps staging's.

## Testing

- **MUST** test an async Server Component in a browser runner (Playwright, Cypress): jsdom cannot render it.

## Project-specific anchors

(Phase 4.6 writes the project's styling system, env validator, route habits and ESLint config here.)
<!-- setup-project:managed end -->
