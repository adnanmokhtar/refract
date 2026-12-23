---
name: state-matrix
description: "Use when asked to write, check or lint the list of UI states a feature must handle: per screen, what loading, empty, error, partial, no-permission, offline and stale show, and which test proves each. The design-time contract behind gate G12."
kind: skill
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: state-matrix

One row per surface and state: what the person sees, what they can do, where focus goes, and the test that proves it. Acceptance tests come from its rows; `@ux-reviewer` signs gate G12 with it; `ui-state-scan` looks later for the rows nobody wrote.

## Where it lives

| Context | File | Writer |
|---|---|---|
| Delivery run | `ai/runs/<run-id>/ux.md` § `## State matrix` | `@ux-designer` |
| Run without that agent | `ai/runs/<run-id>/design.md`, UI slice | `@architect` |
| No run | `ai/design/state-matrix/<feature>.md` | this session |

Write only into the file your caller owns ([`run-ledger.md`](../../../../snippets/run-ledger.md) § 2). The lint reads `ux.md` first, then `design.md`.

## The states

| State | Needed | The row says |
|---|---|---|
| `loading` | always | what holds the space, `aria-busy`, when a timeout turns it into `error` |
| `empty` | always | words for "nothing yet" and for "nothing matches", and the action |
| `error` | always | the message per kind of failure, the retry, the way out |
| `partial` | always | which part fails alone and what stays |
| `permission` | always | 403: words and a way to ask, no retry. 401: where it goes and comes back |
| `offline` | always | the sign, and whether a write is refused or queued |
| `stale` | always | what stays during a refetch, what says it may be old |
| `pending-submit` | each write | the disabled control, the progress words, the inputs after a failure |
| `destructive-confirm` | each delete or irreversible act | the dialog, or the undo and its window |
| `not-found` | each detail route | the heading, the way back, the HTTP status on SSR |
| `unsaved-changes` | each form worth losing | the leave guard or the saved draft |
| `long-content` | where user data shows | the longest value, how it is cut, the 320 px layout |
| `validation` | each form | when an error first shows, where server errors land |
| `timeout` | a request with a stated limit | the limit and what replaces the loader |

Seven are required (`THR-UI-STATES` in `templates/governance/thresholds.json`). A project may add states in `.claude/thresholds.local.json`, never drop one.

## The format

```markdown
## State matrix

Surfaces:
- `orders-list` — src/features/orders/OrdersPage.tsx, src/features/orders/OrderGrid.tsx

| Surface | State | Source | Expected (message · action · focus) | Proof |
|---|---|---|---|---|
| orders-list | error | AC-004 | "Couldn't load orders" · Retry · focus stays on the table | e2e/orders/states.spec.ts::error shows retry |
| orders-list | offline | n-a | n-a — back-office surface on the office network; the client has no offline mode | — |
```

- **Surface:** an id and its paths (a folder is fine). Every touched page, dialog, sheet, drawer or panel falls under one.
- **Source:** the requirement or criterion id; one row per `IF … THEN` clause.
- **Expected:** real words in the product's language, the action, the focus. Never "handle error".
- **`n-a`** means it **cannot** happen, with the reason in three words or more. Unlikely is not a reason: a network read can always fail.
- **Proof:** `path#Export`, `path::<test title>` or `path:<line>`, split by `;`. A test or story file, never the component.

## Design (before code)

1. Read the criteria, the surfaces touched, and the state components already in the project (`ui-state-scan` §0d). Reuse their words.
2. List the surfaces, then the seven required rows for each, then the rows its writes, deletes, forms and detail routes need.
3. Name the test each row will have ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) V105).
4. Lint and fix every finding:

   ```bash
   python3 .claude/skills/state-matrix/scripts/state-matrix-lint.py --run=ai/runs/<run-id> --phase=design
   ```
5. Return `DONE <path>`, or `NEEDS_INPUT` with the question and options when an answer changes a row. Never edit `requirements.md` to make an id resolve.

## Lint (gate G12)

```bash
python3 .claude/skills/state-matrix/scripts/state-matrix-lint.py --run=ai/runs/<run-id> --base=<merge-base> --json
python3 .claude/skills/state-matrix/scripts/state-matrix-lint.py ai/design/state-matrix/<feature>.md --touched=<paths>
python3 .claude/skills/state-matrix/scripts/state-matrix-lint.py --repo=. --json      # whole repo
```

**Exit codes:** 0 no finding, or N-A with its reason · 1 a finding · 2 usage or read error. The exit code is the result, never a reading. With no Bash, answer the table by hand and say the lint did not run.

**`--json`:** `{verdict, reason, matrix, surfaces_checked, findings[{file, line, kind, message}], advisories[]}`.

| Kind | Meaning |
|---|---|
| `no-matrix` | a T2 or T3 UI run, or a touched surface, with no matrix |
| `surface-unlisted` | a touched surface file no listed path covers |
| `state-missing` | a surface with no row for a required state |
| `na-without-reason` | an `n-a` with no reason, or a filler |
| `no-proof` · `proof-missing` · `proof-not-a-test` | no proof · the file, title or line does not exist (skipped at design) · it cites the component |
| `unknown-state` · `unknown-surface` · `duplicate-row` | outside the list · not declared · twice |
| `source-unknown` | an id `requirements.md` does not define |

Printed, never failing: `clause-unmapped`, `proof-unanchored`, `surfaces-uncovered`. N-A: no UI lane, a T1 run with no matrix, copy-only changes.

**What it cannot see:** whether the cited test forces the state. `@ux-reviewer` opens each one. G12 is wired in `.claude/gates.json` (shadow mode); `gate-check.py` runs it, and a missing lint on a UI run is UNVERIFIED.

## Output

```
state-matrix · design · ai/runs/<run-id>/ux.md
Surfaces: 2 · rows 17 (12 proved · 5 n-a with a reason)
Lint (--phase=design): PASS · Advisories: 1 (AC-007 is cited by no row)
Open: can a support agent get a 403 on /orders? (A) no · (B) yes, a permission row
```
