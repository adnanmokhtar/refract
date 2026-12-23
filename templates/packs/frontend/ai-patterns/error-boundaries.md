---
name: error-boundaries
description: "Pattern: error boundaries. Use when a new route, widget, lazy part or third-party embed is added, or a throw leaves a blank page: where the boundary goes, what it cannot catch, recover, report."
kind: ai-pattern
pack: frontend
---

# Pattern: Error Boundaries

> **Hard rule:** every route root, and every part that can fail alone (widget, lazy part, third-party embed), has a boundary that shows a real fallback, offers a way forward and reports the error. A throw that blanks the whole app is forbidden.

A claim that a part is covered cites the boundary, its fallback, its reset and its report call. Use the project's boundary and its one error tracker; add no second.

## What a boundary does not catch

It catches throws while drawing. It does not catch a rejected promise, an event handler, a timer, or a throw in its own fallback. Handle those where they happen, or put the error in state so the next draw throws. The global `error` and `unhandledrejection` listeners are the net under everything.

## Where it goes

Around the smallest part that can fail while the rest stays useful: the page inside the shell, a widget inside the page, a lazy part, an embed. The app root is the last one, and users should almost never see it. A leaf with no data and no outside code needs none.

```tsx
<ErrorBoundary
  resetKeys={[orderId]}                                   // a new order clears the old error
  onReset={() => queryClient.invalidateQueries({ queryKey: ['order', orderId] })}
  onError={(error, info) => report(error, { widget: 'timeline', stack: info.componentStack })}
  fallbackRender={({ resetErrorBoundary }) => <WidgetError onRetry={resetErrorBoundary} />}
>
  <OrderTimeline id={orderId} />
</ErrorBoundary>
```

- **Fallback:** retry, or a way back; nothing beside it disappears; it is simple, since it draws when things are broken.
- **Reset** draws the part again. It fetches again only if you make it.
- **Report** says which part, which route, which stack. Catching without reporting hides the fault.
- **Expected failure** (a search answered with an error) is drawn in place. **Unexpected** goes to the boundary. One owner per part, or it is reported twice.
- **Lazy part:** a fallback for waiting and a boundary for a chunk that does not load.
- **Different server and browser drawing** is fixed at its cause: `ssr-safety.md`.

## Adapt to the codebase

| Stack | Boundary | Reset |
|---|---|---|
| React | class, or `react-error-boundary` | `resetErrorBoundary`, `resetKeys` |
| Next | `error.tsx`; the root layout needs `global-error.tsx`; a layout's own throw goes to the parent's | `reset()` |
| Vue, Nuxt | `onErrorCaptured`, `app.config.errorHandler`; Nuxt `<NuxtErrorBoundary>`, `error.vue` | a key, `clearError` |
| SvelteKit | `+error.svelte`, `<svelte:boundary>` | `reset`, navigation |
| Angular | `ErrorHandler`, and handling per part | draw the part again |
| Solid | `<ErrorBoundary>` | `reset()` |

## Detectors (cite-or-halt)

1. **Root with no boundary:** `rg -n "createRoot|<RouterProvider|app\.mount" src` and the layout files, then look above each.
2. **Lazy part or embed with none:** `rg -n "lazy\(|defineAsyncComponent|<iframe" src`
3. **Fallback with no way forward:** `rg -n "fallback=|Something went wrong" src` and `+error.svelte` files, then look for a retry.
4. **Caught and not reported:** `rg -n "componentDidCatch|onErrorCaptured|onError=|errorHandler" src`, then follow to the tracker.
5. **Boundary trusted with an async error:** a handler or promise with no catch, in a file whose only cover is a boundary.
6. **No global net:** `rg -n "unhandledrejection|window\.onerror|addEventListener\(['\"]error" src` finds nothing. Refuted when the tracker's SDK installs it.
7. **Boundary too high:** one boundary for a page of independent widgets. List the parts that can fail alone first; a page with one view and one request is right as it is.

## Closure verbs

`report-with-fix` · `halt-handoff` (async or hydration cause, unknown tracker) · `dismiss` (leaf, or one-part app; say why).
