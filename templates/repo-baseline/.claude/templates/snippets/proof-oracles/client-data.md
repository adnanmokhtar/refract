# Proof oracles: client data

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Prove it on a **production build** driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus the state that shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible": automation finds part of the problem. Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Client data and navigation oracles

Every oracle below runs on a production build (or a component test with MSW 3), fails on the unfixed
code first, and is re-run for each class variant. **Request count** (V106), **Request order** (V110)
and **State matrix** (V105) are reused as they stand for the client-data classes that need them.

## Request timeline

`const log = []; page.on('request', (r) => log.push({ url: r.url(), t: Date.now() })); page.on('requestfinished', (r) => { const e = log.find((x) => x.url === r.url() && !x.end); if (e) e.end = Date.now(); });`
Load the route once with MSW or a real backend seeded with **N = 2** and once with **N = 20**
parents. Fails first when the request count for the route grows with N (an N-requests defect, the
browser twin of § Query-count scaling), or when request B's start is at or after request A's end
although B does not use A's response (a waterfall). Passes when the count is constant in N and
independent requests overlap. Read the dependency before asserting overlap: a second read that needs
the first one's id is not a waterfall.

## Write-then-read

A stateful handler: `const db = [...seed]; http.post('/api/orders', async ({ request }) => { db.push(await request.json()); return HttpResponse.json({}, { status: 201 }); }), http.get('/api/orders', () => HttpResponse.json(db))`:
or a real backend. Create (then update, then delete) through the UI on the list's own route; assert the
row appears (changes, disappears) **without** `page.reload()`, on the list **and** on the detail view, and
again after `page.goBack()` / `page.goForward()` (router cache, bfcache).

## Failed optimistic write

`http.patch('/api/todos/:id', async () => { await delay(300); return HttpResponse.json({}, { status: 500 }); })`.
Trigger the write; assert the optimistic value is visible within the delay, then that the previous value
is back and an error is announced after it. With two writes in flight and the first failing, the second's
value must survive (snapshot per mutation, `cancelQueries` before the write, invalidate on settle).

## Identity switch

Render entity A; switch to B with B's response held (`delay(800)`); sample the visible heading or rows
with `expect.poll` (or a `MutationObserver` log) and fail if any sample shows A's data under B's route.
For users: sign in as U1, load a list, sign out, sign in as U2 on the same page: no U1 row ever paints;
after sign-out, the query cache holds no entries (`queryClient.getQueryCache().getAll().length === 0`, or
the app's own cache API) and any persisted cache is gone. The device-side twin is in § Mobile (V173).

## Idle request rate

Component test with fake timers and an MSW request counter (`server.events.on('request:start', () => n++)`):
hide the tab (TanStack: `focusManager.setFocused(false)`; otherwise stub `document.visibilityState` to
`'hidden'` and dispatch `visibilitychange`), advance 60 s, assert `n` did not grow (or equals the declared
background rate). Loop variant: visible, no input, 5 s → `n < 2` after the initial load.

## Class variants

### V120. Request waterfall; N requests where one would do: request timeline

- **Proof**: For one navigation, the request log (url, start, end) shows the independent reads overlapping, and the request count does not grow with N
- independent reads awaited in sequence in a loader, an effect or a hook; one request per row, per selected item or per parent (`Promise.all(ids.map(get))`, a `for … of` with `await`)
- N = 2 and N = 20 parents; a dependent read whose second request does not use the first's response
- pass: the request count is constant in N and independent requests overlap; a read that needs the first one's id is not a waterfall

### V121. Write with no invalidation: write-then-read

- create, update and delete; the list **and** the detail view; a paginated or infinite list (prefix invalidation); a second list under another filter
- a Next Server Action (needs `revalidatePath` / `revalidateTag` / `updateTag` / `refresh()`); back and forward after the write (router cache, bfcache); server state copied into a global store
- pass: the change shows on every view with no reload, and still after back/forward

### V122. Optimistic update with no rollback: failed optimistic write

- **Proof**: A write that fails after a delay first shows the optimistic value, then restores the previous value and shows an error; a concurrent second write survives the rollback
- a 500 after a delay; a 409 or 422; two writes in flight, the first failing; an infinite-query cache (`pages[]`); a refetch in flight during the mutation
- pass: the previous value returns, an error is announced, and the surviving write's value is kept

### V123. Key missing an input; cache kept across identities: identity switch

- **Proof**: Switching the entity, the tenant or the signed-in user never paints the previous identity's data, and sign-out leaves no cached rows
- entity A → B with B's response held; a tenant switch; sign-out and sign-in as another user on the same page; an expired session
- a key that omits an input the fetch reads; a persisted cache (a storage or IndexedDB persister)
- pass: no sample shows the previous identity's data; after sign-out the query cache and every persisted cache are empty

### V124. Polling and refetch loops: idle request rate

- an interval refetch with the tab hidden; a `setInterval` fetch with no visibility check; a refetch on every render (an unstable key or dependency); a failing poll with no backoff; a poll that keeps running after the job completes
- pass: hidden → no polling request (or the declared background rate); visible with no input for 5 s → fewer than 2 requests after the initial load
