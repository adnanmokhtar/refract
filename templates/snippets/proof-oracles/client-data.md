# Proof oracles: client data

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Production build driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus what shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible". Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Client data and navigation oracles

A production build, or a component test with MSW 3. **Request count** (V106), **Request order** (V110) and **State matrix** (V105) are
in [`ui-states.md`](ui-states.md).

## Request timeline

Log url, start and end of every request for one load, with **N = 2** and again with **N = 20** parents. Fails first when the count
grows with N (the browser twin of § Query-count scaling), or when request B starts at or after A's end although B does not use A's
response (a waterfall). Read the dependency before asserting overlap: a second read that needs the first one's id is not a waterfall.

## Write-then-read

A stateful handler (POST pushes to the array GET returns) or a real backend. Create, update, then delete through the UI on the list's
own route; assert the change **without** `page.reload()`, on the list **and** on the detail view, and again after `page.goBack()` /
`page.goForward()` (router cache, bfcache).

## Failed optimistic write

Answer the write with a 500 after a delay. The optimistic value shows within the delay, then the previous value is back and an error is
announced. With two writes in flight and the first failing, the second's value must survive (snapshot per mutation, `cancelQueries`
before the write, invalidate on settle).

## Identity switch

Render entity A; switch to B with B's response held; sample the visible heading or rows (`expect.poll` or a `MutationObserver` log) and
fail if any sample shows A's data under B's route. For users: sign in as U1, load a list, sign out, sign in as U2 on the same page: no
U1 row ever paints; after sign-out `queryClient.getQueryCache().getAll()` (or the app's own cache) is empty and any persisted cache is
gone. The device-side twin is in § Mobile (V173).

## Idle request rate

Component test with fake timers and an MSW request counter. Hide the tab (TanStack: `focusManager.setFocused(false)`; otherwise stub
`document.visibilityState` and dispatch `visibilitychange`), advance 60 s: the count did not grow, or equals the declared background
rate. Loop variant: visible, no input, 5 s → fewer than 2 after the initial load.

## Class variants

### V120. Request waterfall; N requests where one would do: request timeline

- **Proof**: for one navigation, the request log (url, start, end) shows the independent reads overlapping, and the request count does not grow with N
- independent reads awaited in sequence in a loader, an effect or a hook; one request per row, selected item or parent, `Promise.all(ids.map(get))` included
- pass: the request count is constant in N and independent requests overlap

### V121. Write with no invalidation: write-then-read

- create, update and delete; the list **and** the detail view; a paginated or infinite list (prefix invalidation); a second list under another filter
- a Next Server Action (needs `revalidatePath` / `revalidateTag` / `updateTag` / `refresh()`); server state copied into a global store
- pass: the change shows on every view with no reload, and still after back/forward

### V122. Optimistic update with no rollback: failed optimistic write

- **Proof**: a write that fails after a delay first shows the optimistic value, then restores the previous value and shows an error; a concurrent second write survives the rollback
- a 409 or 422; two writes in flight, the first failing; an infinite-query cache (`pages[]`); a refetch in flight during the mutation
- pass: the previous value returns, an error is announced, and the surviving write's value is kept

### V123. Key missing an input; cache kept across identities: identity switch

- **Proof**: switching the entity, the tenant or the signed-in user never paints the previous identity's data, and sign-out leaves no cached rows
- a tenant switch; an expired session; a key that omits an input the fetch reads; a persisted cache (a storage or IndexedDB persister)
- pass: no sample shows the previous identity's data; after sign-out the query cache and every persisted cache are empty

### V124. Polling and refetch loops: idle request rate

- an interval refetch with the tab hidden; a refetch on every render (an unstable key or dependency); a failing poll with no backoff; a poll that keeps running after the job completes
- pass: hidden → no polling request (or the declared background rate); visible with no input for 5 s → fewer than 2 requests after the initial load
