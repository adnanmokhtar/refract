# Proof oracles: product, routes, links and dead controls

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Each class is a **join** of two lists (served routes and calls, plan and call sites, catalog and gates and pricing copy, criteria and tests). Family **S** is a static fact with both ends, **T** a tool exit, **U** a test that fails first, **L** a live probe.

- Run the project's own control first (a route-parity test, typed routes, a generated client, a typed event union). When it covers the class, print `controlled (<control>)` and extend it.
- A vendor CLI that needs a login is `NOT-RUN (auth)`; never `ampli status -u`.
- Parse a Gherkin dry run: `cucumber-js --dry-run` exits 0 with undefined steps.
- A name built at run time is `unresolved (k sites)`, never a mismatch. A load test, restore drill or on-call rule is `UNVERIFIED` from a file alone.

Settled questions: [`../precedents/product.md`](../precedents/product.md).

## Harnesses

- **Route and page joins** (V409, V410): when the project has a route-parity test, extend it; else
  generate one from `surface-map.py`'s two tables (served routes; references) under the project's
  test runner, asserting each reference resolves and each uncalled route is in a reasons file
  (`<method> <path> — <reason>`). The live tier sends each unserved call to a running non-production
  build and expects 404 or 405 before the fix. Page targets: a route-table test over the router
  config (React Router objects or JSX, file routes) or a Playwright visit that must not land on the
  not-found boundary.
- **Absence render and interaction** (V411, V412): a render test of the reachable route with the
  store or API stubbed at its client edge, asserting the fixture rows and the placeholder copy are
  absent and the data comes from the stub; a catalog value is checked in every shipped locale. An
  interaction test (Testing Library `user-event`, Playwright) clicks each control and asserts one
  observable effect.
- **Compile-time unions** (V417, and the T tier of V409/V410/V419): type the event name, the route
  and the gate key as the declared union; a scratch file with one wrong literal must fail `tsc
  --noEmit --incremental false`.

## Class variants

### V409. Unserved call / uncalled route: route-parity join (`feature-surface-scan` §1, §2)

- **Proof**: every client call (method, normalised path) has a served route after prefix resolution; every served route has a caller or a reasons-file line
- a literal path; a template path with params (`/orders/${id}`); a wrapper call without a leading slash (`http.get('stores')`); a method mismatch (served for GET, called with POST); a global prefix or version missing on one side; a trailing slash; a tRPC procedure renamed; the permissions or entitlement fetch whose failure path fails open; for the reverse half, a route under a controller prefix, a nested router mount, Rails `resources` expansion and a Django `include()` prefix
- pass: every call resolves and every uncalled route is called or listed with a reason (a webhook route and a documented public route are the control, `precedents/product.md` § 1)

### V410. Link to a missing page: page-route table (`feature-surface-scan` §3)

- `<Link to>`; `href`; `navigate()`; `router.push`; `redirect()`; `<form action>`; a route-constant map; a dynamic segment (`/orders/:id`)
- pass: every target resolves to a page route or a server-handled path (`/logout`, a download: `precedents/product.md` § 8)

### V411. Shipped placeholder: absence render (`feature-surface-scan` §4)

- **Placeholder absence**: the reachable route renders data from the store and no placeholder copy, 501 or fixture row
- a catalog value; inline JSX text; template text; 501 / NotImplemented on a mounted route; mock rows in a handler, a hook and a service; a mock module import (`@faker-js/faker`, an ungated `msw` `worker.start()`, `__mocks__/`); `USE_MOCKS=true`
- pass: none renders or returns on the reachable route in a production build (a demo build that the production bundle excludes is the control, `precedents/product.md` § 5)

### V412. Dead affordance: interaction effect (`feature-surface-scan` §5)

- **Proof**: each control's activation produces an observable effect (request, navigation, state change)
- `onClick={() => {}}`; `onSubmit={() => undefined}`; `href="#"` with no handler; a literal `disabled`; Flutter `onPressed: null` as a constant; Vue `@click=""`
- pass: each control produces one observable effect (a no-op submit beside a confirming footer button is the control, `precedents/product.md` § 3)
