# Proof oracles: UI states

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Prove it on a **production build** driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus the state that shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible": automation finds part of the problem. Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## State matrix

One handler set per endpoint, shared by the component test, Storybook and Playwright. MSW 3.0.2
(`http`, `HttpResponse`, `delay` from `'msw'`; `graphql` now from `'msw/graphql'`):

```ts
export const states = {
  loading:   http.get('/api/orders', async () => { await delay('infinite'); }),
  empty:     http.get('/api/orders', () => HttpResponse.json([])),
  error500:  http.get('/api/orders', () => HttpResponse.json({ message: 'boom' }, { status: 500 })),
  network:   http.get('/api/orders', () => HttpResponse.error()),
  forbidden: http.get('/api/orders', () => HttpResponse.json({}, { status: 403 })),
  notFound:  http.get('/api/orders/:id', () => new HttpResponse(null, { status: 404 })),
  partial:   http.get('/api/orders', () => HttpResponse.json({ items: [ok1], errors: [{ id: 2, code: 'TIMEOUT' }] })),
};
test.each(Object.keys(states))('orders list renders the %s state', async (s) => { server.use(states[s]); /* render, assert */ });
```

Assert the role and copy each state specifies: a `progressbar` or skeleton with `aria-busy` (loading),
the empty copy and its action (empty), an `alert` with a retry that recovers and **not** the empty copy
(error), distinct forbidden copy with no retry loop (403), a not-found state with a way back (404),
the other widgets still rendered (partial). Without MSW: `page.route(url, (r) => r.fulfill({ status: 500, json: {} }))`,
`r.abort('failed')`, a handler that never fulfils, and `context.setOffline(true)`. Stale: serve v1,
then fail the refetch; the old rows stay visible with a stale or updating indicator. Every state also
asserts `page.on('pageerror')` fired zero times.

MSW 3 keeps `setupServer` in `msw/node` and `setupWorker` in `msw/browser`, and needs Node ≥ 22.12: read
the engines before the first import. A Storybook story takes the same handler
(`parameters: { msw: { handlers: [states.empty] } }`, msw-storybook-addon 3.0.3, matched to the msw major).
With a service-worker MSW in the page, Playwright's `page.route` sees the requests only under
`serviceWorkers: 'block'`; assert with `getByRole('alert' | 'status')` and one `toHaveScreenshot()` per state.

- **The state sweep (the bulk oracle):** for each route in the route table × each state in {500, network
  error, 403, `[]`, held, offline}, route every API call to that state, open the route and assert three
  things: an error or status role is present, the empty copy is absent under an error, and no page error
  fired. One run per state confirms or refutes whole groups of `ui-state-scan` candidates.
- **Mobile:** RNTL with the API client mocked per state; a Flutter widget test whose fake repository returns
  `Future.error(…)`, an empty list, or a `Completer` that never completes; a Compose UI test fed a
  `MutableStateFlow` of each `UiState`; an XCTest per enum case of the view's state. The device-tier rules
  are in § Mobile.

## Request count

`let n = 0; await page.route('**/api/orders', (r) => { n++; return r.fulfill({ status: 201, json: {} }); });`
then `await Promise.all([btn.click(), btn.click()])` (and `dblclick()`, Enter twice in a field) under a
held response; `expect(n).toBe(1)`, and the inputs survive a 500. Money, stock and single-use actions
also need the server-side idempotency proof from the security pack, when it is installed.

## Mount/unmount balance, reorder identity, request order

- **Balance:** with fake timers, mount, exercise, unmount, then `expect(vi.getTimerCount()).toBe(0)`;
  spy `window.addEventListener` / `removeEventListener` (and `observe` / `disconnect`, `subscribe` /
  `unsubscribe`) and assert the counts match per event type. Under React StrictMode the double mount
  must not double-register. The browser-level form across navigations is memlab (§ Heap leak (memlab)).
- **Reorder identity:** type into row 2's input, then insert at the head, delete the middle, sort and
  filter; the typed value, focus and expansion stay with the same item id.
- **Request order:** two requests for one view, the first delayed past the second (per-request MSW
  `delay`, or `page.route` holding the first); the UI must show the second request's data and never
  flash the first's.

## Class variants

### V105. UI state coverage: state matrix

- **Proof**: The surface renders the specified state for each network answer (pending, `[]`, 500, network error, 403, 404, partial, offline, failed refetch)
- list, detail and infinite list (page 2 fails); a refetch error while data is present (stale, not blank); a dependent query idle ≠ loading; a client-only first paint; one of N widgets failing; 403 vs 404 vs 500; offline then online (a paused mutation resumes exactly once)
- the dialog and the drawer, not only the page; the second locale and RTL; dark theme; 320 px; both mobile platforms

### V106. Pending and double submit: request count

- **Proof**: One user intent sends exactly the specified number of requests
- click twice, `dblclick`, Enter twice in a field, Enter while the button is disabled, `requestSubmit()`, a mobile double tap; pending covers the whole await chain, including the navigation after save

### V109. Keys and identity: reorder identity

- **Proof**: Local state (typed text, focus, expansion) follows its item when the list reorders
- insert at head, delete middle, sort, filter, drag-reorder; rows with uncontrolled inputs, focus or animation; Angular `track $index` on a mutable list

### V110. Out-of-order responses: request order

- **Proof**: When responses arrive out of order, the UI shows the latest request's data
- typeahead, route-param change, tab switch, pagination, filter change
