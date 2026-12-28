---
name: ui-state-scan
description: "Finds the states a screen can be in and cannot draw: loading, empty, error, partial, no permission, offline, not found; also double submits, lost edits, endless spinners and errors shown as an empty list. The list to design against: state-matrix."
kind: skill
pack: ui-ux
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: ui-state-scan

The happy path draws one state of a screen. This finds the states it can be in and cannot draw. It backs gate G12.

A missing state is a finding when all four hold:

1. **Reachable:** a route, a screen, or a dialog one of them opens.
2. **It can happen:** a list can be empty, a network read can fail, an authenticated call can refuse, a write can be sent twice. A static import cannot fail.
3. **Nothing above draws it:** the shared wrapper, a route or Suspense boundary with an error boundary, or a presenter that receives the whole result. A toast over an empty list does not count.
4. **The person gets a wrong outcome:** a blank where a failure happened, an endless wait, an action done twice, a loss with no way back.

## Run

`bash scripts/ui-state-scan.sh <root>` (in this skill's folder). One `== §N` group per class: an empty group was searched, `NOT-RUN` and `BLOCKED` were not. §16 is a table of every view that reads data with the states it never mentions: **answer each dash**. Then open [`references/lanes.md`](references/lanes.md) at your stack. Whole project: [`references/audit-questions.md`](references/audit-questions.md).

- **60 files or fewer: read every file whole first**, then use the table and the hits for what you missed.
- Most greps see one file. Follow a container into its view, and a view back to the hook or store that drops the error (§3d).
- Many hits: group by hook and wrapper. The rest is `Live, unreviewed (k groups / n hits)`, never `checked`.

## Classes

Ask of each read, list, form and delete:

| § | What gets missed | Default |
|---|---|---|
| 1 | While waiting it shows the empty or zero view, or a loader of another size | medium |
| 2 | With no rows: no words or action; "nothing yet" and "nothing matches" said alike | medium |
| 3 | A failure drawn as empty, zero or an endless loader (`.catch(() => set…([]))`, `data ?? []`, state fields never read). Does the hook return the error **and** the view read it? | high on a main list or detail |
| 4 | No retry (5xx, network) or way back (403, 404, 422); no error boundary per route | high at the root |
| 5 | One failing part blanks independent parts (`Promise.all`, `useQueries`) | medium |
| 6 | 403: its own words, no retry. 401: sign-in with the return path. When one view behind a gate tells a 403 apart, its siblings that do not are candidates | medium |
| 7 | Offline unsaid; a write lost instead of refused or queued in plain sight | low, high if promised (§17) |
| 8 | A submit not **disabled** for the whole chain, only relabelled, in a form or a lone action button (8b); Enter resubmits; on failure inputs lost or an optimistic change kept | high on create, pay, irreversible |
| 9 | Long names, emails, amounts at 320 px cut with no way to read them | low |
| 10 | A long form with no leave guard, autosave or saved draft | medium |
| 11 | Waiting that never ends: no client timeout, a paused request shown as loading | medium |
| 12 | A refetch that wipes the rows (`isFetching ?`), or fails in silence | low to medium |
| 13 | A delete with no confirmation or undo. Follow the handler: many confirm inside it (§13f does one hop) | high for a server delete |
| 14 | Validation on the first keystroke; server field errors that never reach the field | medium |
| 15 | A missing record shown as a generic error | medium, high on SSR with a wrong status |

One step up on money or irreversible flows; one down on an internal screen.

## Safe, drop it

- Suspense hooks with a fallback **and** an error boundary. A presenter whose container branches.
- A permission hook that defaults safely. `catch → null` with a branch that tells the user.
- An inline spinner beside data during a refetch. Router loaders.
- A system button whose `pending` prop disables it. An `empty…=` prop on a shared table.
- Removing an unsaved row. An undo toast instead of a confirmation. A saved draft instead of a leave guard. Live password strength.

More: [`precedents/ui.md`](../../../../snippets/precedents/ui.md) § 35–41, 59–63, 104–105.

## Proof

Force the state, assert what the person sees: request held, `[]`, 500, network error, 403, 404, one part failing, offline, two clicks. Recipe: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Accessibility and UI states (V105). It must fail before the fix. At scale, run every route once per state.

Elsewhere, when installed: errors swallowed in services, `error-handling-scan`; server-side double charge, `logic-race-scan` § 4; optimistic rollback, `client-data-scan` §5; offline queues, `offline-sync-scan`; unknown URLs, `routing-scan` §4. How a state looks: `ui-design-sweep` verbs 9 to 11.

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
