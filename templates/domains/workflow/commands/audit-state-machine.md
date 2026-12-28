---
description: "Audits statuses, a workflow, approval or order lifecycle, or why something is stuck, moved twice or skipped a step. Draws the real states and moves from code, then finds unguarded moves, races, lost messages and dead ends. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-state-machine [<entity | path>]

Draws the lifecycle the code really has, compares it with the one it says it has, and finds where a record goes wrong, twice, or nowhere. Read-only: makes no move and runs no migration.

For each entity with a status (or yes/no columns that act like one), list its values from type, database and screens, and **every writer**: services, controllers, jobs, webhooks, imports, bulk updates, admin tools, scripts, migrations, raw SQL. Draw the table, state × event → state, from code, and compare it with the declared one. Walk the bad days: twice, two people at once, the outside answer that never comes, the one that comes late, the crash between two lines, the cancel in the middle.

Then put each question to every move, not to the module. When the business pack's `lifecycle-scan` has rows, confirm or refute those rows; do not list the class twice. A finding falls only to the quote that clears it; in doubt it stays, as `Unconfirmed`.

**!** is a blocker.

**Moves**
- M1 ! Which writers go round the one function, or is there none?
- M2 ! Can a move start from a state it should not? Safe: the current state is checked in the same statement or under a lock.
- M3 ! Can two at once both succeed? Is the number of changed rows looked at?
- M4 ! Does a repeat (double click, webhook, job retry) move or pay twice? Does it fail once the record has moved on?
- M5 ! May this person make this move, on this tenant's record?
- M6 Money, stock and approval conditions checked on fresh data?

**Around the move**
- A1 ! Is something sent, charged or shipped before the commit, or after it with nothing to try again?
- A2 Does the state claim what has not happened yet, such as paid before the money?
- A3 A history row with from, to, who and why, in the same transaction?

**Shape**
- S1 A state never entered, never left, or left by no one in practice?
- S2 Which waiting states have no time limit, or one that any edit resets?
- S3 Does an end state still move? Does a late payment, reply or delivery after it have an answer?
- S4 Can two status fields, or parent and child, contradict each other?
- S5 Do code, database, screens, filters and reports know the same values and spelling?
- S6 Steps across services: saved as they go? An undo for each? What if the undo fails?

## Report

```
## State machine audit: <NO-GO | GO-UNVERIFIED (n) | GO>   entities=<n>   writers read=<n>/<n>
<entity>: declared at <path:line | nowhere>
<from>  --event-->  <to>   <path:line>  who=<…>  checked=<y/n>  two at once=<y/n>  history=<y/n>  messages=<outbox | before | after | none>
Never entered: <…>   No way out: <…>   No time limit: <…>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <class | other>  <what happens to which record, on which bad day>. Fix: <…>
Unconfirmed: <path:line> · <what would settle it>
Looked, nothing found: <classes>   Not checked: <class> · <why>
## What to do next
```

NO-GO with any blocker. A line per finding, low ones too, worst first: three writers that go round the function are three lines.
