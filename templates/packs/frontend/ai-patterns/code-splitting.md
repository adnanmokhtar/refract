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

## Where to cut

- **Routes.** Next, Nuxt, SvelteKit, Angular route config: already done; confirm it in the analyzer and add no second mechanism. A plain React or Vue SPA: a dynamic import in the route table.
- **Components.** Dialog bodies, closed tabs, sections far below, admin tools. The heavy package travels in that chunk.
- **Whole-library imports.** `import { debounce } from 'lodash'` can bring everything: import the subpath, or turn on the framework's package import option.
- **Likely next page:** prefetch its chunk (`navigation-speed`). For the one chunk the first click needs: `modulepreload`.

## The complete boundary

```tsx
const Editor = lazy(() => import('./Editor'));

<ChunkErrorBoundary onRetry={reloadChunk}>   {/* a new deploy or no network: the import rejects */}
  <Suspense fallback={<EditorSkeleton />}>   {/* same box as the editor: nothing moves */}
    <Editor />
  </Suspense>
</ChunkErrorBoundary>
```

## Grouping

Many tiny chunks make a request chain; group what is used together. One `vendor` chunk for everything is a trade: one update to one package makes every user download all of them again, and each page pays for every package. Use it only when packages change rarely and most pages use most of them. Show chunk sizes before and after.

## Adapt to the codebase

| Stack | Lazy call | Manual groups |
|---|---|---|
| React SPA | `lazy` + `Suspense` | bundler |
| Next | `next/dynamic`; `ssr: false` only in a Client Component | `optimizePackageImports` |
| Vue, Nuxt | `defineAsyncComponent`; Nuxt `Lazy` prefix | Vite `manualChunks` |
| SvelteKit | `import()` in the component | Vite `manualChunks` |
| Angular | `loadComponent`, `loadChildren`, `@defer` | builder budgets |
| webpack | `import(/* webpackChunkName */)` | `splitChunks` |

Name chunks with a content hash, so an unchanged chunk stays in the cache.

## Detectors (cite-or-halt)

1. **Heavy package imported at the top, used later:** `rg -n "^import .* from ['\"](chart\.js|echarts|monaco-editor|codemirror|quill|tinymce|mapbox-gl|leaflet|pdfjs-dist|three|moment)" src`, then see when it is used.
2. **Routes not cut:** static component imports in the router file, or one large entry in the analyzer.
3. **Lazy with no fallback:** `rg -n "lazy\(|defineAsyncComponent\(|next/dynamic" src`, then find the boundary.
4. **Lazy with no error boundary:** the same list; what shows when the chunk fails?
5. **Whole-library import:** `rg -n "from ['\"](lodash|@mui/material|@mui/icons-material|date-fns|rxjs)['\"]" src`. Refuted when the analyzer shows only the used part.
6. **Too many small chunks:** 40 or more under 5 KB gzipped on one page.
7. **First-screen component behind `lazy`:** hand to `lcp-audit`.

## Closure verbs

`split-route` · `defer-dep` · `merge-chunks` · `deep-import` · `guard-lazy` · `halt-handoff` (first screen: `lcp-audit`; images and third-party scripts: the performance pack's `lazy-loading`).
