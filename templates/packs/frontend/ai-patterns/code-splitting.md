---
name: code-splitting
description: "Pattern: route and component code splitting. Use when a page ships too much JavaScript, a heavy package is added, or a lazy import is written: what to cut, where, with which fallback, and when not to."
kind: ai-pattern
pack: frontend
---

# Pattern: Code Splitting

> **Hard rule:** the first bundle holds only what the first paint needs. Each route is a cut. A heavy package not needed at first paint (editor, chart, map, PDF, video) loads by dynamic import, with a fallback and an error boundary. What the user sees first is never lazy.

`bundle-analyze` says what is heavy; this page says where to cut. A cut cites the eager import and the measured gzipped size.

**Do not cut:** under about 5 KB gzipped; code every page loads (shell, router, base components); anything inside the largest first-screen element (`lcp-audit`).

Next, Nuxt, SvelteKit and Angular route config already cut by route: add no second mechanism. A plain React or Vue SPA needs the dynamic import in its route table. A whole-library import (`from 'lodash'`): the subpath, or Next's `optimizePackageImports`. The next likely page: prefetch its chunk (`routing-scan` N1).

## The complete boundary

```tsx
const Editor = lazy(() => import('./Editor'));

<ChunkErrorBoundary onRetry={reloadChunk}>   {/* a new deploy or no network: the import rejects */}
  <Suspense fallback={<EditorSkeleton />}>   {/* same box as the editor: nothing moves */}
    <Editor />
  </Suspense>
</ChunkErrorBoundary>
```

`next/dynamic` with `ssr: false` works only inside a Client Component.

## Grouping

Many tiny chunks make a request chain; group what is used together. One `vendor` chunk for everything is a trade: one package update makes every user download all of them again, and each page pays for every package. Show chunk sizes before and after. Chunk names carry a content hash.

## Detectors (cite-or-halt)

1. Heavy package imported at the top, used later. 2. Routes not cut. 3. Lazy with no fallback. 4. Lazy with no error boundary. 5. Whole-library import; refuted when the analyzer shows only the used part. 6. Forty or more chunks under 5 KB gzipped on one page. 7. First-screen component behind `lazy`: hand to `lcp-audit`.

## Closure verbs

`split-route` · `defer-dep` · `merge-chunks` · `deep-import` · `guard-lazy` · `halt-handoff` (first screen: `lcp-audit`; images and third-party scripts: the performance pack's `lazy-loading`).
