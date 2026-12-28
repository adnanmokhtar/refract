---
name: client-data-scan
description: "Checks how a web front end loads and saves data, or why a screen shows old or wrong data: a list not refreshed after a save, too many requests, an older answer painted last, one user's data shown to the next, polling, retries."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: client-data-scan

Requests that are too many, out of order, not refreshed, or kept for the wrong person.

**About 40 files or fewer:** read every file that sends a request, and every screen that shows the answer, whole. **More:** `bash scripts/client-data-scan.sh <repo-root>` from this skill's folder; if the project's API client has its own name (not `api`, `http`, `client`, `request`, `fetch`, `axios`, `ky`), search for that too. No shell: search by hand and mark the class `checked (manual)`.

First the query client's defaults, the key factory and the project's own request and mutation hooks: they decide many hits, and a fault there is one finding with its call sites. Then two lists: for every **write**, the keys and views that show what it changed (§4); for every **key**, what the request depends on (§6).

## Classes (the number is the §)

1. **More requests than needed.** One per row, also in a child component rendered inside a list; independent reads that wait for each other. Safe: ids sent in pages of the API's maximum, a fixed short list, the same key asked twice at once (the library joins them). Medium; high when the list has no limit or the page is a landing or list. Proof: request count at 2 and at 20 rows (V120).
2. **A request that goes around the project's client.** What does it lose: sign-in header, base address, error handling, timeout, cache? Source alone proves it: cite the call and the client it skips. Medium; low when nothing is lost.
3. **An older answer painted over a newer one.** The input can change while the answer is on its way and nothing drops the old one. **A debounce lowers the odds and does not stop it;** `mergeMap` and `concatMap` neither. Safe: a query keyed by the input, a router loader, `switchMap`, an abort or an ignore flag set in the cleanup. Medium; high on money or permission lookups. Proof: hold the first answer past the second (V110).
4. **A write, and a screen that still shows the old value.** Compare both keys word by word, and look at the call site: `mutate(x, { onSuccess })` may refresh there. Medium; high when the old value feeds the next write. V121. Also:
   - several requests in one mutation, refreshed only on full success: when the second fails, the first is hidden, and a resend writes it twice. One batch call, or refresh in `onSettled` and keep one idempotency key per item;
   - RTK: each `invalidatesTags` type exists in a `providesTags`. Server Action: `revalidatePath`, `updateTag` or a redirect;
   - Back and forward show the old list.
5. **An optimistic change that stays after a failure,** also a ref or state set before the `await`; `onMutate` that does not cancel the running refetch; a snapshot returned and never used. Safe: `useOptimistic`, a value drawn from `variables`, Apollo `optimisticResponse`, SWR's default rollback. Medium; high on money or permissions. Proof: the write answers 500 (V122).
6. **A key that misses an input; data kept after sign-out.** Tenant, user, locale, filter, id. Open the key factory first: one that takes the whole filter object is complete. Sign-out: follow **every** way out (the button, an expired session, a 401 handler) to the query cache, the stores and browser storage. Critical when the missing input is the tenant or the user; else medium. V123.
7. **Requests that never stop:** polling after the job has ended, a request started on every render (an object made anew in the dependencies, a query client made inside a component). TanStack stops in a hidden tab by default. Medium; high when it loops. V124.
8. **A retry that harms.** A write sent again with no idempotency key; a 403 or 404 tried three times behind a spinner (TanStack queries retry 3 times on any error unless told otherwise; mutations 0). High on money, stock or a one-time write; low for a retried 4xx. V106.
9. **Server data copied into a store** beside a query cache. A note, unless it causes a §4 or §6 fault.

## Report

One line per site, opening with its own `path:line`: the § and class, the action that shows it, what the user gets, the proof, the fix with the project's own data layer. Proof not run: still printed, as `Unconfirmed`, with that test. Proofs: `proof-oracles.md`; what looks wrong and is not: `precedents/ui.md` § 35-41, § 63-69.

Close with all nine classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)` or `Live, unreviewed (n hits)`.

Never fix by hiding: a changed `staleTime`, `retry: false` with no error shown, clearing the cache for a key that misses the tenant.

Neighbours: `routing-scan` §8 (a race on a route param), `render-correctness-scan` (loops, leaks), `ui-state-scan` (ui-ux: loading and error states), `ssr-audit` §4.
