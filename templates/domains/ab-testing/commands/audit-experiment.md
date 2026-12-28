---
description: "Audits an A/B test or its result: do people keep one arm, is exposure counted right, can the winner be trusted. Read-only; ends with a verdict. Not for a rollout nobody measures (/flag-audit)."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-experiment [experiment id | path]

Can this experiment's result be believed? Read-only: never enrol a unit, send an event or change a flag. No argument: every experiment. No assign code found: say that and stop; "no experiments" is not "safe".

Put every question of `.claude/lenses/ab-testing-review.md` to each experiment; one clean experiment clears no other. Then trace what no single file shows:

- The unit, back to where it was born: session, signed cookie, or something the caller sent.
- The branches that **show** an arm and the branches that **record** one: they must be the same list.
- Each cache in front of a varied page, and its key.
- The result, back to the rows: which unit, dates, tenant. Counts per arm, if you have them, against the weights.
- Two ids put twice through the project's own assign function, only if that needs no database and sends nothing.

What refutes: an SDK that assigns by hash and removes duplicates at this version, a unique exposure key in the store, a recorded choice of a sequential test. In doubt it stays, as `Unconfirmed`.

## Report

```
## /audit-experiment: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <experiments> · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <experiment>  <what goes wrong, for whom, what it does to the result>. Fix: <in the project's own helper>. Verify: <test or query>
Unconfirmed: <path:line>  <open link> · <what settles it>
Per experiment: <id> assignment · unit · exposure · exclusion · plan and split · kill switch · consent and data: <ok path:line | finding | not found>
## What to do next
```

A line per finding, small ones too, worst first; **!** in the lens is a BLOCKER. **NO-GO**: a BLOCKER or HIGH; say whether data already collected is lost, since more traffic does not repair a broken assignment. **GO-UNVERIFIED (n)**: only open items. **GO**: neither. Name what you did not read.
