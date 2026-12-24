---
description: "Use when asked to audit, review or check statuses, a workflow, approval or order lifecycle, or why something is stuck, moved twice or skipped a step. Draws the real states and moves from code, then finds unguarded moves, races, lost messages and dead ends. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-state-machine [<entity | path>]

Draw the lifecycle the code really has, compare it with the one it says it has, and find where a record goes wrong, twice, or nowhere. Read-only: it makes no move and runs no migration.

## How to run

1. **Scope.** For each entity with a status (or yes/no columns that act like one), list its values from type, database and screens, and **every writer**: services, controllers, jobs, webhooks, imports, bulk updates, admin tools, scripts, migrations, raw SQL. Print the count.
2. **Read every writer whole**, and the main readers: lists, reports, screens, other services. Read freely first: write down everything wrong, in your own words, before the questions.
3. **Draw the table**: state × event → state, from code. Mark each move: checked, by whom, guarded against two at once, history, messages. Compare with the declared table or documents.
4. **Put each question to every move**, not to the module.
5. **Walk the bad days**: twice, two people at once, the outside answer that never comes, the one that comes late, the crash between two lines, the cancel in the middle.
6. **Refute.** Reopen the lines. Drop only with the quote that clears it.
7. **Print everything**, then ask once more: what would leave a customer waiting and fits no question?

When the business pack's `lifecycle-scan` has rows, confirm or refute those rows; do not list the class twice.

## The questions

**!** blocker. *Safe* is what clears it.

**Moves**
- **!** M1 Which writers go round the one function, or is there none?
- **!** M2 Can a move start from a state it should not? *Safe:* the current state is checked in the same statement or under a lock.
- **!** M3 Can two at once both succeed? Is the number of changed rows looked at?
- **!** M4 Does a repeat (double click, webhook, job retry) move or pay twice? Does it fail once the record has moved on?
- **!** M5 May this person make this move, on this tenant's record?
- M6 Are money, stock and approval conditions checked on fresh data?

**Around the move**
- **!** A1 Is something sent, charged or shipped before the commit, or after it with nothing to try again?
- A2 Does the state claim what has not happened yet, such as paid before the money?
- A3 Is there a history row with from, to, who and why, in the same transaction?

**Shape**
- S1 Is a state never entered, never left, or left by no one in practice?
- S2 Which waiting states have no time limit, or one that any edit resets?
- S3 Does an end state still move? Does a late payment, reply or delivery after it have an answer?
- S4 Can two status fields, or parent and child, contradict each other?
- S5 Do code, database, screens, filters and reports know the same values and spelling?
- S6 Steps across services: saved as they go? Does each have an undo? What if the undo fails?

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

NO-GO with any blocker. Every confirmed finding has its own line, low ones too, worst first, each complete by itself: three writers that go round the function are three lines.
