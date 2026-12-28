---
name: error-boundaries
description: "Pattern: error boundaries. Use when a new route, widget, lazy part or third-party embed is added, or a throw leaves a blank page: where the boundary goes, what it cannot catch, recover, report."
kind: ai-pattern
pack: frontend
---

# Pattern: Error Boundaries

> **Hard rule:** every route root, and every part that can fail alone (widget, lazy part, third-party embed), has a boundary that shows a real fallback, offers a way forward and reports the error. A throw that blanks the whole app is forbidden.

Use the project's boundary and its one error tracker; add no second.

It does not catch a rejected promise, an event handler, a timer, or a throw in its own fallback. Handle those where they happen, or put the error in state so the next draw throws. The global `error` and `unhandledrejection` listeners are the net under everything; the tracker's SDK may install them.

## Where it goes

Around the smallest part that can fail while the rest stays useful: the page inside the shell, a widget inside the page. The app root is the last one, and users should almost never see it. A leaf with no data and no outside code needs none.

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

- **Fallback** is simple, since it draws when things are broken.
- **Reset** draws the part again. It fetches again only if you make it.
- **Report** says which part and which route. Catching without reporting hides the fault.
- **Expected failure** (a search answered with an error) is drawn in place. **Unexpected** goes to the boundary. One owner per part, or it is reported twice.
- **Different server and browser drawing** is fixed at its cause: `ssr-safety.md`.

Next: `error.tsx` does not catch its own layout's throw (the parent's does), and the root layout needs `global-error.tsx`. Nuxt: `<NuxtErrorBoundary>`, `error.vue`, `clearError`. Svelte: `+error.svelte`, `<svelte:boundary>`. Angular has only the global `ErrorHandler`: handle each part by hand.

## Detectors (cite-or-halt)

1. Root with no boundary. 2. Lazy part or embed with none. 3. Fallback with no way forward. 4. Caught and not reported. 5. Boundary trusted with an async error. 6. No global net. 7. Boundary too high: one for a page of independent widgets; a page with one view and one request is right as it is.

## Closure verbs

`report-with-fix` · `halt-handoff` (async or hydration cause, unknown tracker) · `dismiss` (leaf, or one-part app; say why).
