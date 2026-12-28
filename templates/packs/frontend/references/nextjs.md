# Next.js reference (App Router, 14 to 16)

> Read the `next` major in `package.json` first (16.5.3 on npm, 2026-12-28). React 19 with 15 and 16, 18 with 14. Where this page and the installed version's docs differ, the docs win: say so.

## Read the installed docs before you read this file

1. **`node_modules/next/dist/docs/`** (16.2 and later): Markdown that matches the installed version. From 16.5 the path is the address (`app/guides/<topic>.md`, index `llms.txt`); before it the folders are numbered (`01-app/02-guides/<topic>.md`). In a monorepo resolve it from the app's own folder.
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
| Largest image | `priority` | `priority` | `loading="eager"` with `fetchPriority="high"`: neither does the other's work; `preload` when it is found late; `priority` deprecated |
| After a write | `revalidateTag(tag)` | the same | `updateTag` in a Server Action to read your own write; `revalidateTag(tag, profile)` |

Say `cache:` and `next.revalidate` on every `fetch`: the default changed once already.

## Server and browser

- `'use client'` as low as it goes: everything it imports is sent to the browser. Props across the line are plain data, readable by the user.
- A file with a secret or a database call starts with `import 'server-only'`.
- A Server Action and a Route Handler are public endpoints: check who calls, what they own and the input, inside.
- A layout check does not protect the page: layouts do not run again on each navigation. Check beside the data.
- `useSearchParams` needs a `<Suspense>` above it, or a prerendered page fails the build or falls back to browser drawing.
- `next/dynamic` with `ssr: false` only inside a Client Component.
- `error.tsx` does not catch its own layout's errors; the root layout needs `global-error.tsx`. `notFound()` for a real 404.

## Speed and search

- `<Link>` prefetches on view, in production only. `prefetch={false}` for long lists.
- `next/image` with size, or `fill` in a sized box, and `sizes`. `next/font`: own host, sized fallback.
- Public pages: `metadataBase` set, or share tags are relative.
