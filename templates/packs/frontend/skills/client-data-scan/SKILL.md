---
name: client-data-scan
description: "Use when asked to audit, review or check how a web front end loads and saves data, or why a screen shows old or wrong data: a list not refreshed after a save, too many requests, an older answer painted last, one user's data shown to the next, polling, retries."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: client-data-scan

Requests that are too many, out of order, not refreshed, or kept for the wrong person.

## Run

1. **About 40 files or fewer:** read every file that sends a request, and every screen that shows the answer, whole. Put each § question to
   it.
2. **More, with a shell:** `bash scripts/client-data-scan.sh <repo-root>` from this skill's folder. If the project's API client
   has its own name (not `api`, `http`, `client`, `request`, `fetch`, `axios`, `ky`), search for that too. **No shell:** search each § for its words; the
   row reads `checked (manual)`.
3. Read these first, because they decide many hits: the query client's defaults, the key factory, the project's own request and mutation hooks. A fault in
   a shared hook is one finding with its call sites; a correct one clears them all.
4. For every **write**, write down the keys and views that show what it changed. For every **key**, write down what the request depends on. Compare
   these lists for §4 and §6.

A hit is a fault when a real action reaches it, the bad order or count can happen, and no key, loader, global callback or helper already handles it.

## Classes

### 1. More requests than needed
Words: `Promise.all(`, `for (`, `useQueries`, `v-for`, `await` on two lines in a row.
- One request per row, card or id: in a loop, in a mapped `Promise.all`, or in a child component rendered inside a list.
- Independent reads that wait for each other.

Safe: the second read uses the first; ids sent in pages of the API's maximum; a fixed short list; the same key asked twice at once (the query library
joins them). Fix: a batch read, the value inside the parent's answer, or fetch when shown.
Medium; high when the list has no limit or the page is a landing or list. Proof: request count at 2 and at 20 rows (V120).

### 2. A request that goes around the project's client
Words: `fetch(`, `axios.` in a component, view or store. What does it lose: sign-in header, base address, error handling, timeout, cache? Losing one is the
fault, and source alone proves it: cite the call and the client it skips. Medium; low when nothing is lost.

### 3. An older answer painted over a newer one
Words: a request inside `useEffect`, `watch`, `$effect`, an input handler, `valueChanges`; `mergeMap`, `concatMap`.
The input can change while the answer is on its way (typing, a filter, a tab, a page) and nothing drops the old answer. A debounce lowers the odds and does
not stop it. Safe: a query keyed by the input, a router loader, `switchMap`, an abort or an ignore flag set in the cleanup.
Medium; high on money or permission lookups. Proof: hold the first answer past the second; the second stays (V110).

### 4. A write, and a screen that still shows the old value
Words: `useMutation`, `api.post|put|patch|delete`, `'use server'`, `builder.mutation`.
- Nothing is refreshed, or the refreshed key is not the one the list or the detail reads (compare both keys word by word). Look at the call site too:
  `mutate(x, { onSuccess })` may refresh there.
- A write sent with plain `api.*`, outside any mutation, is the same question.
- Several requests in one mutation, refreshed only on full success: when the second fails, the first is hidden, and a resend writes it twice. Fix: one
  batch call, or refresh in `onSettled` and keep one idempotency key per item.
- RTK: each `invalidatesTags` type exists in a `providesTags`. Server Action: `revalidatePath`, `updateTag` or a redirect.
- Back and forward show the old list.

Safe: a write no screen shows (sign-in, an export). Medium; high when the old value feeds the next write.
Proof: create, edit, delete on screen; list and detail change with no reload (V121).

### 5. An optimistic change that stays after a failure
Words: `onMutate`, `setQueryData`, `updateQueryData`, `optimistic`, a ref or state set before the `await`.
The screen changes first and no error path puts the old value back. Also: `onMutate` does not cancel the running refetch, or the returned snapshot is never
used. Safe: `useOptimistic`, a value drawn from `variables`, Apollo `optimisticResponse`, SWR's default rollback.
Medium; high on money or permissions. Proof: the write answers 500; the old value returns and the user is told (V122).

### 6. A key that misses an input; data kept after sign-out
Words: `queryKey`, `useSWR('`, `useAsyncData('`, `signOut`, `logout`, `persist`.
- The request depends on a tenant, a user, a locale, a filter or an id that the key does not hold. Open the key factory first; one that takes the whole
  filter object is complete.
- Sign-out that clears the token and leaves the query cache, a store, or a cache in browser storage. Follow **every** way out: the button, an expired
  session, a 401 handler.

Critical when the missing input is the tenant or the user; else medium.
Proof: switch identity with the answer held back; nothing of the first is shown (V123).

### 7. Requests that never stop
Words: `refetchInterval`, `pollInterval`, `setInterval`, `refetchIntervalInBackground`.
Polling in a hidden tab, polling after the job has ended, a request started on every render (an object made anew in the dependencies, a query client made
inside a component). TanStack stops in a hidden tab by default. Medium; high when it loops. Proof: 60 s hidden, no request; 5 s idle, fewer than 2 (V124).

### 8. A retry that harms
Words: `retry`, `axiosRetry`, `withRetry`, `backoff`.
A write sent again with no idempotency key; a 403 or 404 tried three times behind a spinner (TanStack queries retry 3 times on any error unless told
otherwise; mutations 0). High on money, stock or a one-time write; low for a retried 4xx. Proof: answer 500, count one request (V106).

### 9. Server data copied into a store
Words: `defineStore`, `createSlice`, `create((set`. A store that fetches and keeps its own loading flag beside a query cache. A note, unless it
causes a §4 or §6 fault.

## Report

One line per site, opening with its own `path:line`: the § and class, the action that shows it, what the user gets, the proof, the fix with the project's own data
layer. A site whose test did not run is still printed, as `Unconfirmed`, with that test. Proof variants are in `proof-oracles.md`; what looks wrong and is not, in
`precedents/ui.md` § 35-41 and § 63-69.

Close with all nine classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)` or `Live, unreviewed (n hits)`.

Never fix by hiding: a changed `staleTime`, `retry: false` with no error shown, clearing the cache for a key that misses the tenant.

Neighbours: `routing-scan` §8 (a race on a route param), `render-correctness-scan` (loops, leaks), `ui-state-scan` (ui-ux: loading and error states), `ssr-audit` §4.
