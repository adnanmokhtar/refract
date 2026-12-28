---
name: rendering-strategy
description: "Pattern: rendering strategy per route. Use when a page is added or is slow to first byte: static, server, browser or streamed, where the per-request part starts, how old data may be, and what moves the first byte."
kind: ai-pattern
pack: frontend
---

# Pattern: Rendering Strategy

> **Hard rule:** each route says how it is drawn: which parts are fixed, which are made per request, what each such part reads, and how old the fixed part may get. An undeclared mix is forbidden. A change of strategy shows first-byte and largest-paint numbers before and after.

One label per route is no longer the choice: one page can be a cached shell with parts made per request. Choose per route, never per app. Placing the boundary is `streaming-ssr`; matching drawings is `ssr-safety.md`; page to page is `routing-scan` N1 to N8. A tool behind a login with no speed target: browser drawing is fine; write it down.

## Where the per-request part starts

1. **By what a part reads.** Session, cookies, headers, query string, place, the clock: per request, and so is everything above it. A fixed header that shows a cart count becomes per request. Make the count the hole, not the header.
2. **Draw the hole small.** Too large: nothing is cached, the page is right, and no one notices. Too small: it flickers, and review sees it.
3. **Per request is not per user.** A stock count is the same for everyone: give the shell a shorter lifetime instead of a hole.
4. **Each hole has a fallback of the same size.** Otherwise a faster first byte is paid for with a moving page.
5. **Write it in the route.** The next person adds a personal widget below the line, not above it.

```tsx
// Shell: cached, tag 'catalog', up to 10 minutes old (product's word). Hole: CartCount reads the session.
export default function ProductPage({ params }: Props) {
  return (
    <>
      <Header cart={<Suspense fallback={<CartCountSkeleton />}><CartCount /></Suspense>} />
      <Product params={params} />
    </>
  );
}
```

All fixed, or all personal: say so, and make no hole.

## Must not

- Browser-only drawing for a page that must be found by search.
- Server drawing on each request for a page that is the same for everyone.
- A cached page with no way to clear it after a write.
- Fetching again on mount what the server already sent. Refetch later (focus, time, write) is right.
- A date or random value in server output: `ssr-safety.md`.
- One user's data in a cache others read.

## A slow first byte, in this order

1. Start independent reads together.
2. Serve a cached page and refresh behind it (`stale-while-revalidate`).
3. Stream: the shell first, slow parts after.
4. Draw nearer the user. First check the route needs no Node API and no far database: near the user but far from the data is slower.
5. 103 Early Hints at the host: starts key files sooner; helps the largest paint, not the first byte.

## Detectors (cite-or-halt)

1. **Not declared:** route files with none of the framework's settings (`dynamic`, `revalidate`, `'use cache'`, `prerender`, `routeRules`, `server:defer`).
2. **Whole route per request for one small read:** `rg -n "force-dynamic" src app`, then count the parts that read per-request values.
3. **Hole for data that is the same for everyone.**
4. **Fallback with no size.**
5. **Page for search with an empty server body:** `seo-audit` § 8 finds it; fix the drawing, not the tags.
6. **Fetched twice:** an effect that asks for what the server sent.
7. **A change with no numbers.**

## Closure verbs

`report-with-fix` · `report-flagged` (only the owner can say how old is fine) · `dismiss` · `halt-handoff` · `halt-missing-cite`.
