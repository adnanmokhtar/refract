---
name: ui-state-scan
description: "Use when asked to check, audit or test a screen, list, form or data view for missing states before release: loading, empty, error, partial, permission-denied, offline, stale, not-found. Also finds double submits, lost edits, deletes with no confirmation, endless spinners and errors shown as an empty list, each proved by a state-matrix test."
kind: skill
pack: ui-ux
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: ui-state-scan

The happy path draws one state of a screen. This skill finds the states it can be in and cannot draw. It backs gate G12.

## The rule

A missing state is a finding when all four hold:

1. **Reachable:** a route, a screen, or a dialog one of them opens.
2. **It can happen:** a list can be empty, a network read can fail, an authenticated call can refuse, a write can be sent twice. A static import cannot fail.
3. **Nothing above draws it:** the shared wrapper, a route or Suspense boundary with an error boundary, or a presenter that receives the whole result. A toast over an empty list does not count.
4. **The person gets a wrong outcome:** a blank where a failure happened, an endless wait, an action done twice, a loss with no way back.

## Run

`bash scripts/ui-state-scan.sh <root>` (in this skill's folder). One `== §N` group per class: an empty group was searched, `NOT-RUN` and `BLOCKED` were not. §16 is a table of every view that reads data with the states it never mentions: **answer each dash**. Then open [`references/lanes.md`](references/lanes.md) at your stack. Whole project: [`references/audit-questions.md`](references/audit-questions.md).

- **60 files or fewer: read every file whole first**, write down everything wrong, then use the table and the hits for what you missed.
- Most greps see one file. Follow a container into its view, and a view back to the hook or store that drops the error (§3d).
- Many hits: group by hook and wrapper. The rest is `Live, unreviewed (k groups / n hits)`, never `checked`.
- No Bash: search the last column's words.

## Classes

| § | Ask of each read, list, form and delete | Default | Search words |
|---|---|---|---|
| 1 | While waiting: a loader sized like the result, not the empty or zero view? | medium | `isPending`, `isLoading`, `Skeleton` absent |
| 2 | With no rows: copy and an action? "Nothing yet" told apart from "nothing matches"? | medium | `.map(`, `v-for` with no `.length` |
| 3 | On failure: told, or empty, zero, an endless loader? Does the hook return the error and the view read it? | high on a main list or detail | `.catch(() => set…([]))`, `data ?? []`, unread state fields |
| 4 | A retry (5xx, network) or a way back (403, 404, 422)? An error boundary per route? | high at the root | `errorElement`, `error.tsx`, `refetch` |
| 5 | Does one failing part blank independent parts? | medium | `Promise.all`, `useQueries` |
| 6 | 403: its own words, no retry? 401: sign-in with the return path? When one view behind a gate tells a 403 apart, its siblings that do not are candidates. | medium | `403`, `isError` with "Try again" |
| 7 | Offline said, a write refused or queued in plain sight, never lost? | low, high if promised (§17) | `onLine`, `isPaused`, `NetInfo` |
| 8 | In a form or a lone action button (8b): **disabled** for the whole chain, not only relabelled? Does Enter resubmit? On failure, are inputs kept and an optimistic change rolled back? | high on create, pay, irreversible | `onClick`, `mutate`, `onMutate` |
| 9 | Long names, emails, amounts at 320 px: wrap, or truncate with the full text reachable? | low | `whitespace-nowrap` |
| 10 | A long form: a leave guard, autosave or saved draft? | medium | `isDirty` with no guard |
| 11 | Waiting ends: a client timeout, a paused request not shown as loading? | medium | `axios.create`, `fetch(` with no `signal` |
| 12 | A refetch keeps the rows, and says so when it fails? | low to medium | `isFetching ?` |
| 13 | A delete asks first or offers undo? Follow the handler: many confirm inside it (§13f does one hop). | high for a server delete | `delete`, `remove`, `archive` |
| 14 | Validation waits for blur? Server field errors reach the field? | medium | `mode: 'onChange'`, `422`, `setError` |
| 15 | Is a missing record "not found", not a generic error? | medium, high on SSR with a wrong status | `useParams`, `404` |

One step up on money or irreversible flows; one down on an internal screen.

```
BAD:  const { data } = useQuery(q); return <Table rows={data ?? []} />   // waiting, failed and empty look the same
GOOD: if (isPending) return <TableSkeleton/>; if (isError) return <ErrorState onRetry={refetch}/>; if (!data.length) return <Empty/>
```

## Safe, drop it

- Suspense hooks with a fallback **and** an error boundary. A presenter whose container branches.
- A permission hook that defaults safely. `catch → null` with a branch that tells the user.
- An inline spinner beside data during a refetch. Router loaders.
- A system button whose `pending` prop disables it. An `empty…=` prop on a shared table.
- Removing an unsaved row. An undo toast instead of a confirmation.
- Live password strength and counters. A saved draft instead of a leave guard.

More: [`precedents/ui.md`](../../../../snippets/precedents/ui.md) § 35–41, 59–63, 104–105.

## Proof

Force the state, assert what the person sees: request held, `[]`, 500, network error, 403, 404, one part failing, offline, two clicks. Recipe: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Accessibility and UI states (V105). It must fail before the fix. At scale, run every route once per state.

## Owned elsewhere, when installed

Errors swallowed in services: `error-handling-scan`. Server-side double charge: `logic-race-scan` § 4. Optimistic rollback: `client-data-scan` §5. Offline queues: `offline-sync-scan`. Unknown URLs: `routing-scan` §4. How a state looks: `ui-design-sweep` verbs 9 to 11.

## Output

```
ui-state-scan · lanes: react 19 + tanstack-query 5 · wrappers: QueryBoundary · harness: Playwright, no MSW
1. src/orders/useOrders.ts:24  [report-with-fix]  high
   §3 error shown as empty: .catch(() => setData([])); a 500 reads "No orders yet". Source: GET /orders.
   Proof: OrdersPage.states.test.tsx error → empty copy visible (fails). Fix: keep the error, render ErrorState with a retry.
Verification: 14 candidates → 2 findings · 1 unconfirmed · 6 hardening · 0 pre-existing · 5 refuted
Class coverage: §1 checked (k hits → m findings) · … · §9 blocked (no harness)
```

- `[report-with-fix]`: the forced state failed a test. `[report-flagged]`: one link unproven; name the test that settles it.
- List **every** finding and all fifteen classes: `checked`, `N/A (<reason>)`, `blocked (<reason>)` or `Live, unreviewed`. Never print "all states handled".
- A render that lands on the login page is `RENDER BLOCKED`, not a result.
- Refute in a second pass ([`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 10); run alone, tag rows `self-verified`. An `n-a` row of the state matrix whose reason the code confirms is no finding.
- Never fix with a global toast, a wider `catch` or a longer retry.
