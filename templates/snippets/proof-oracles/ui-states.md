# Proof oracles: UI states

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Production build driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus what shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible". Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## State matrix

One handler set per endpoint, shared by the component test, Storybook and Playwright: `loading` (never resolves), `empty`,
`error500`, `network` (`HttpResponse.error()`), `forbidden` 403, `notFound` 404, `partial` (some items plus an `errors` array); run
the surface once per state.

Assert the role and copy each state specifies: a `progressbar` or skeleton with `aria-busy` (loading), the empty copy and its action
(empty), an `alert` with a retry that recovers and **not** the empty copy (error), distinct forbidden copy with no retry loop (403), a
not-found state with a way back (404), the other widgets still rendered (partial). Stale: serve v1, then fail the refetch; the old
rows stay visible with a stale or updating indicator. Every state also asserts `page.on('pageerror')` fired zero times.

MSW 3.0.2: `http`, `HttpResponse`, `delay` from `'msw'`, `graphql` now from `'msw/graphql'`, `setupServer` in `msw/node`,
`setupWorker` in `msw/browser`; it needs Node ≥ 22.12: read the engines before the first import. Storybook takes the same handlers
(`parameters: { msw: { handlers: [states.empty] } }`, msw-storybook-addon 3.0.3, matched to the msw major). With a service-worker MSW
in the page, Playwright's `page.route` sees the requests only under `serviceWorkers: 'block'`.

- **The state sweep (the bulk oracle):** for each route in the route table × each state in {500, network error, 403, `[]`, held,
  offline}, route every API call to that state, open the route and assert three things: an error or status role is present, the empty
  copy is absent under an error, and no page error fired. One run per state confirms or refutes whole groups of `ui-state-scan`
  candidates.
- **Mobile:** the same states through a mocked client (RNTL), a fake repository returning `Future.error(…)`, an empty list or a
  `Completer` that never completes (Flutter), a `MutableStateFlow` of each `UiState` (Compose), an XCTest per enum case. The
  device-tier rules are in § Mobile.

## Request count

Count the requests in a `page.route` handler that **holds** the response, fire the action twice at once
(`Promise.all([btn.click(), btn.click()])`, `dblclick()`, Enter twice in a field), expect 1, and the inputs survive a 500. Money,
stock and single-use actions also need the server-side idempotency proof from the security pack, when it is installed.

## Mount/unmount balance, reorder identity, request order

- **Balance:** with fake timers, mount, exercise, unmount, then `expect(vi.getTimerCount()).toBe(0)`; spy the add and remove halves
  (`addEventListener`, `observe`, `subscribe`) and assert the counts match per event type. React StrictMode's double mount must not
  double-register. The browser-level form across navigations is memlab (§ Heap leak (memlab)).
- **Reorder identity:** type into row 2's input, then insert at the head, delete the middle, sort and filter; the typed value, focus
  and expansion stay with the same item id.
- **Request order:** two requests for one view, the first delayed past the second; the UI must show the second request's data and
  never flash the first's.

## Class variants

### V105. UI state coverage: state matrix

- **Proof**: the surface renders the specified state for each network answer (pending, `[]`, 500, network error, 403, 404, partial, offline, failed refetch)
- infinite list where page 2 fails; a refetch error while data is present (stale, not blank); a dependent query idle ≠ loading; a client-only first paint; one of N widgets failing; 403 vs 404 vs 500; offline then online (a paused mutation resumes exactly once)
- the dialog and the drawer, not only the page; the second locale and RTL; dark theme; 320 px; both mobile platforms

### V106. Pending and double submit: request count

- **Proof**: one user intent sends exactly the specified number of requests
- click twice, `dblclick`, Enter twice in a field, Enter while the button is disabled, `requestSubmit()`, a mobile double tap; pending covers the whole await chain, including the navigation after save

### V109. Keys and identity: reorder identity

- **Proof**: local state (typed text, focus, expansion) follows its item when the list reorders
- insert at head, delete middle, sort, filter, drag-reorder; rows with uncontrolled inputs, focus or animation; Angular `track $index` on a mutable list

### V110. Out-of-order responses: request order

- **Proof**: when responses arrive out of order, the UI shows the latest request's data
- typeahead, route-param change, tab switch, pagination, filter change
