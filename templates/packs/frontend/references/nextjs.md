# Next.js reference (App Router, 14 to 16)

> **Framework**: Next 14, 15, 16 (`next` 16.3.8 on npm, read 2026-10-05). Next 16 needs Node 20.9 or later. React 19 with 15 and 16, 18 with 14.
> **Official docs**: https://nextjs.org/docs
> Read the `next` major in `package.json` first. This page is the project's opinion; the docs are the API. When they differ, the docs win: say so.

## Read the installed docs before you read this file

1. **`node_modules/next/dist/docs/`** (16.2 and later): Markdown that matches the installed version. `/docs/app/guides/<topic>` is `01-app/02-guides/<topic>.md`. In a monorepo resolve it from the app's own folder.
2. **Hosted:** add `.md` to a page under `nextjs.org/docs`; index at `/docs/llms.txt`. It follows the latest version, not yours.
3. This file, when neither is there.

From 16.3 `next dev` writes `AGENTS.md` and `CLAUDE.md` between its own markers: keep the block, write outside it, or set `agentRules: false`.

## What moved between majors

| | 14 | 15 | 16 |
|---|---|---|---|
| `fetch` default | cached | not cached | not cached; caching by `'use cache'` |
| `cookies()`, `headers()`, `params`, `searchParams` | direct | `await` (direct still works, with a warning) | `await` only |
| Shell with per-request holes | none stable | `experimental_ppr` | `cacheComponents: true` + `'use cache'`; the 15 form breaks the build |
| Request file | `middleware.ts` | `middleware.ts` | `proxy.ts` |
| Largest image | `priority` | `priority` | `preload`; `priority` deprecated |
| After a write | `revalidateTag(tag)` | the same | `updateTag` in an action to read your own write; `revalidateTag(tag, profile)` |

Say `cache:` and `next.revalidate` on every `fetch`: the default changed once already.

## Server and browser

- Server Components by default. `'use client'` as low as it goes: everything it imports is sent to the browser.
- Props across the line are plain data: no function, no class instance. They are readable by the user: send the fields shown.
- A file with a secret or a database call starts with `import 'server-only'`.
- A Server Action is a public endpoint: check who calls, what they own and the input, inside it.
- A Route Handler too. A layout check does not protect the page: layouts do not run again on each navigation. Check beside the data.
- `useSearchParams` needs a `<Suspense>` above it, or a prerendered page fails the build or falls back to browser drawing.
- `next/dynamic` with `ssr: false` only inside a Client Component.

## Files

`layout`, `page`, `loading` (waiting), `error` (a Client Component; not its own layout's errors), `global-error` (root layout), `not-found` (call `notFound()` for a real 404), `route` (endpoint).

## Speed

- `<Link>` for inside pages: it prefetches on view in production. `prefetch={false}` for long lists.
- `<Suspense>` around slow parts; `loading.tsx` for the page.
- `next/image` with size, or `fill` in a sized box, and `sizes`. The largest image first, never lazy.
- `next/font`: own host, sized fallback.
- `useReportWebVitals` for real users' numbers.

## Search

`generateMetadata` on public pages, `metadataBase` set, `sitemap.ts`, `robots.ts`.
