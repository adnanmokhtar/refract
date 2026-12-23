---
description: "Use when asked to audit, review or check an A/B test, an experiment or its result: do people keep one arm, is exposure counted right, can the winner be trusted. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-experiment [experiment id | path]

Can this experiment's result be believed? Read-only: never enrol a unit, send an event or change a flag. No argument: every experiment.

## How to run

1. **Find it all.** `rg -in 'experiment|variant|bucket|exposure|statsig|growthbook|optimizely|split\.io|posthog|abtest'`. List per experiment: its spec, the assign function, where the unit comes from, every place an arm is rendered, every exposure and metric event, the job or query that reads the result. No assign code found: say so and stop. "No experiments" is not "safe".
2. **Read those files whole, freely, first.** Note everything wrong, of any kind, with `path:line`.
3. **Then put every question of `.claude/lenses/ab-testing-review.md` to each experiment in turn.** One clean experiment clears no other.
4. **Trace what a file alone does not show:**
   - The unit, from the hash back to where it was born: session, signed cookie, or something the caller sent.
   - Exposure, from the render back: list the branches that show an arm and the branches that record one. They must be the same list.
   - Each cache in front of a varied page, and its key.
   - The result, from the number on the screen back to the rows: which unit, which dates, which tenant.
   - Two ids run through the project's own assign function twice in a scratch script prove a stable hash. Only if it needs no database and sends nothing.
   - Counts per arm, if you were given them: compare with the weights.
5. **Refute.** Drop a note only when you can quote what makes it right: the SDK assigns by hash and removes duplicates itself at this version, the exposure key is unique in the store, a comment or a decision record chose a sequential test. A rollout that nobody measures is a flag: these questions do not apply. In doubt it stays, as `Unconfirmed`.
6. **Print everything that stands**, then ask once more: what else is wrong that no question named?

## Report

```
## /audit-experiment: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <experiments> · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <experiment>  <what goes wrong, for whom, what it does to the result>. Fix: <in the project's own helper>. Verify: <test or query>
Unconfirmed: <path:line>  <open link> · <what settles it>
Per experiment: <id> assignment · unit · exposure · exclusion · plan and split · kill switch · consent and data: <ok path:line | finding | not found>
## What to do next
```

- Every confirmed finding has its own line, small ones too, worst first. A missing thing opens on the line that should hold it.
- Severity as in the lens. **NO-GO**: a BLOCKER or HIGH; say whether data already collected is lost (a broken assignment cannot be repaired by more traffic). **GO-UNVERIFIED (n)**: none, but n open items. **GO**: neither.
- Name what you did not read.
