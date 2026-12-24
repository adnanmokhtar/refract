---
description: "Use when asked to write a postmortem or incident review: timeline, causes, and action items that each have an owner, a date and a check that is red today. Blameless."
kind: command
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /postmortem

Finished when the same failure cannot ship again unseen, not when the document exists. For a serious incident within 48 hours, a
release that aborted, a production rollback, or a revert of something that reached production (even with no page).

```
/postmortem --run=<run-id>                    # incident.md, reviews/hypotheses.json, release.md
/postmortem --revert=<sha>                    # the reverted change is the root cause
/postmortem --incident=<id> --notes=<path>    # no run: the notes the user gives
```

1. **Collect facts, each with its source:** `ai/runs/<run-id>/incident.md` and its `reviews/hypotheses.json`; `ai/runtime/deploys.md`,
   the rollback runbook, `release.md`; the SLO in `ai/runtime/slos.md`; for a revert, both commits. An investigation that ended
   `INCONCLUSIVE` gives a postmortem that says so, and its first action item is the missing probe.
2. **`@sre-engineer` writes** `ai/reliability/postmortems/<YYYY-MM-DD>-<slug>.md`:
   - **Summary:** what users saw, how long, the cause in a sentence.
   - **Impact:** who and how many; budget spent = bad events ÷ (`(1 − objective)` × all events of the period).
   - **Timeline** in UTC with sources: first bad event, alert, acknowledged, mitigated, recovered. Time to detect and time to
     mitigate come from these.
   - **Root cause** with its `file:line`. **Contributing factors:** what should have caught it earlier (a gate, a detector, an
     alert, a review, a release step). "Nobody noticed" is no factor; the missing check is.
   - **Decoy symptoms:** signals that pointed elsewhere. **What went well, what went wrong. Action items.**
3. **Each action item is red today.**

   ```
   | id | action | owner | due | kind | proof (red today) |
   | AI-1 | pool size has a floor of 10 | Dana Reyes | 2026-10-26 | prevent | tests/config/test_pool.py::test_floor, exit 1 |
   ```

   Owner: a person, not a team; where the project keeps names out of the repository, the role one person holds. Due: a date to come. Proof, run and failing on the incident's code: a regression test
   (`/fix-bug`), a promtool test fed the incident's series, a policy or pipeline test, or a seeded defect. Something no check
   can prove goes to Notes.
4. **At least one seeded defect**, so the next review or detector is measured on it:
   `ai/reliability/seeded-defects/<YYYY-MM-DD>-<slug>/` with `alert.md`, `logs/`, `metrics/`, `deploy/diff.patch`, the small piece
   of code with the cause, and a `DEFECTS.md` part: one `defect` block (`id`, `file`, `line`, `severity`,
   `command: /investigate-incident`, `class: incident/<category>`, `anchor` that occurs once in the file at that line, `match`)
   and a `decoy` block per false trail. With the learning pack, hand it to its confirm list.
5. **Redact** secrets, customer data and internal hostnames in everything written.

## Before it is done

- **Blameless:** `rg -n -i '\b(human error|should have|failed to|careless|forgot|negligen\w*|blame\w*|fault of)\b' <postmortem>`:
  rewrite each hit as what the system allowed. People appear as roles.
- Every action has its one owner (step 3), a future date, and a recorded failing run. A test that passes on the incident's code proves
  nothing.
- The seeded anchor is found once, at its line. Cause, impact and timeline each cite a source. A missing number is
  `NO-DATA (<what would answer it>)`.

Answer with the file, impact, both times, cause, factors, action items by kind, the seeded defect, and `Status: COMPLETE`, or
`INCOMPLETE: unmet <list>` with each item named. Also update the run's `run.json` (phase `P15`) and `ai/_history.md`.
