---
artifact: postcondition-check
purpose: A skill that WRITES must check that the write achieved what it claimed — preconditions are not verification.
imported-by: writing skills whose procedure ends at the write (dlq-replay, schema-consistency-audit, architectural-diagnosis, debt-ledger, assumption-ledger, changelog-generate, extract-* and any skill that produces an artifact or mutates state).
---

# Postcondition check — did the write do what it said?

A halt condition is checked before the write, and a failure-modes list is a warning: neither verifies. Every skill that writes ends with a check that is:

1. **Observed.** Re-read the file, re-query the queue depth, re-run the detector that produced the finding. "Exited 0" is not an observation of the outcome.
2. **The inverse of a named failure mode.** Each failure mode the write could cause has its check; one without is a risk accepted in silence.
3. **Reported when it passes too,** or it looks the same as one that never ran.
4. **Honest when it cannot run:** `NOT RUN` with the reason, never an assumed pass.

```
## Verify (postconditions)

- <observation> → <expected>, measured by <how>        ← the inverse of failure mode 1
- NOT RUN: <check> — <why it could not be observed here>
```

For an **artifact** (a ledger, a report, an extraction): the file exists at the declared path, is not empty, every row has the fields the output contract names, and its counts agree with the population
resolved. One that claims twelve rows and holds nine partly failed.
