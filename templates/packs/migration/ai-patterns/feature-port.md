---
name: feature-port
description: "Pattern: porting one feature from V1 to V2. What to read before writing, which side wins on each axis, the rules every fix follows, data that changes store, and the traffic steps with their way back."
kind: ai-pattern
pack: migration
---

# Pattern: Feature port

> **Hard rule.** V2 is written from what V1 does, in V2's own structure. V1 is not touched, its files are not copied, and no step forward is taken without a passing parity run at the pinned commit.

**Not** for a feature V1 never had. The commands hold the order of steps (`/find-and-fix`, `/port-feature`); this page holds what is true in all of them.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Migration`)
>
> - **V1 root, V2 root**: `<extracted>`
> - **Module shape in V2**: `<extracted>`
> - **Cutover mechanism, parity-test root**: `<extracted>`
> - **Pilot**: `<extracted>` (the lowest-risk feature)
> - **Ported examples to follow**: `<extracted>`

## Before writing

1. Read V2's best example of each file kind you will write, and one or two features already ported. List them.
2. Read `_extracted-idioms.md`, or `ai/declared-idioms.md` when V2 is new and has declared rather than grown its shape. Neither exists: halt, and ask for `/setup-project --refine`.
3. Read V1 whole for this feature: entry, every branch, error, guard, trait, observer, job, trigger, default. Read `git log` and the tests for cases V1 learned the hard way.
4. Write `ai/migration/mapping/<feature>.md`, `| V1 | V2 |`, one row per wrapper, helper, hook, type and pattern: what exists is reused, what nearly fits is extended, only the rest is new.
5. Touching the service layer: save one real answer per endpoint in `ai/migration/api-samples/<feature>/`, personal data removed. Types come from it, or from V1's serializer.
6. List the data guarantees V1 relies on (unique keys, foreign keys, NOT NULL, CHECK, checks in code) with V1's line and V2's line. An empty V2 cell is a P0.
7. Name the baseline rows the change fires (standards gate).

## Axis lookup

| V1 wins: someone would notice | V2 wins: only the code's shape |
|---|---|
| inputs: fields, params, headers, limits | folders, file and symbol names |
| outputs: shape, names, null or absent, order, status | layers: controller, service, repository |
| errors: which, when, code | shared components, helpers, hooks |
| effects: writes, queues, mail, webhooks, log fields others read | routing, state and DI tools |
| permission gates | where types live and how they are written |
| places a user can click to; buttons, columns, tabs | which mount hook fits |
| visible words and locale keys | which error handler is called |
| speed: p95 and error rate no worse | |

V1 returns `null` where V2 throws: V2 returns `null`. V1 has a fat controller: its logic goes into V2's service. V1's tab became a section inside another tab: give it its own place. "Cleaner" names or shapes are contract breaks: they need an ADR with the user's words.

## Fix rules

- Close every gap in the list, not the easy ones.
- Reuse before you create. New files follow V2's best example. Never copy or rename a V1 file into V2, use a V1 path, or import from V1.
- Removing a button means setting its wrapper's `show-*` or `can-*` to `false`; many default to true, and removing the handler leaves the button.
- Text goes through the project's locale files, in every locale, under a key that resolves.
- A child component loads on mount **and** on return, where the framework caches pages.
- No empty catch. No renaming or faking of fields in a consumer to cover an API gap: halt the row on the provider's fix.
- A speed change ships here only when it changes nothing seen, with before and after numbers. Otherwise it is its own PR.
- No clean-up, no feature, no V1 edit "while here".

## Rows that move stores

When V2 keeps the feature's data in another database, schema or service, the data is part of the port.

1. Run `data-cutover-orchestrate` for the feature. It only reads.
2. Copy its draft `cutover-<feature>.md` from the run folder to `ai/runbooks/cutover-<feature>.md`, also when it says BLOCK, and cite it in the row's `notes`. Never write the runbook from memory.
3. The read flip opens only when the backfill's checkpoint is complete **and** the comparison is green. "The backfill exited 0" is not enough.

One store that changes shape belongs to the database pack's `migration-safety`.

## Traffic

Feature by feature behind a router or flag, never all at once unless the user signs for it. Vertical slices: one feature through all its layers. A shared layer goes first only when nothing can be ported without it.

| Step | Traffic | Time | Go back when |
|---|---|---|---|
| Shadow | V1 answers, V2 gets a copy it cannot act on | 7 days | any unexplained difference |
| Canary 1, 10, 50% | V2 answers a share | 24 h each | V2's error rate or p95 over 1.5 times V1's; a business figure past the plan's limit; a parity test turns red; a customer issue from a gap |
| 100% | V2 answers, V1 idle but alive | the plan's watch | same |
| V1 deleted | | after 14 days without V1 traffic | cannot go back |

A direct switch is for trivial features only. For writes: both stores written during the change, V1's writers fenced at the flip, V2's writes replayed to V1 until the point of no return. Gates: `ai/patterns/migration-guardrails.md § Stage gates`.

**Way back:** a flag or route, not a deploy; in `ai/runbooks/migration-rollback-<feature>.md`; tried in staging within 7 days; the person on call can do it. After going back: status `halted`, with the cause in `ai/migration/halts/<feature>-<date>.md`.

A port ends when V1's code is gone, not at 100%.
