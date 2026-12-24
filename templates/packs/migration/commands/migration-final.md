---
description: "Last check of the whole migration: every feature done or an accepted break, every phase passed, nothing waiting on another repo. COMPLETE writes the V1 retirement plan; INCOMPLETE lists the blockers."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /migration-final [--re-audit] [--no-retirement]

Run when every phase has passed `/migration-gate`. **COMPLETE** needs all of these; one missing makes it **INCOMPLETE**, no retirement plan is written, and there is no pass with remarks:

1. Every phase of `ai/migration/plan.md` has a `passed` line in `_history.md`.
2. Every ledger row is `done` (an `intentional_break:` on it names an ADR that exists and is Accepted), or `deprecated` with an Accepted ADR (or `dead-v1-no-callers` with its evidence). Parked rows are listed and block.
3. Every `done` row has its audit file.
4. No `open` or `in-flight` task in `ai/migration/cross-repo-tasks.md`.
5. With `--re-audit`: `~/.claude/scripts/validate-migration-artifacts.sh --all --strict` passes and every parity suite is green on today's code; a citation or tolerance that no longer resolves is a regression. Without it, re-run a sample. Use it when phases passed weeks ago, and before each retirement step.

## Writes

**`ai/migration/final-report.md`**: totals (features, done, intentional breaks, failed, open cross-repo tasks, phases), re-audit results, each break with its ADR, verdict, blockers per feature, and last `## Actionable next steps` with one ready command per open row ([`actionable-next-steps.md`](../../../snippets/actionable-next-steps.md)).

**`ai/migration/retirement-plan.md`** (COMPLETE, and not `--no-retirement`):

```markdown
# V1 retirement plan: <date>
## Cutover mechanism
<flag | proxy | DNS | blue-green>
## Sequence
1. Soak: V2 takes all traffic, V1 stays warm for <X> days
2. V1 read-only
3. V1 zero traffic: last route group flipped, watched for <Y> days
4. V1 archived. Its data objects are dropped no earlier than here, never in the release that flips writes
## Reverse data path
<reverse replication | reverse CDC | replay of the audit log | none>, and the step that switches it off. While it is on, V2 writes nothing V1 cannot read (a new enum value, a new required column)
## Point of no return
Step <N> · <date> · signed off by <name or ticket>. After it, recovery is a forward fix on V2
## Rollback per step
<action, time to recover, and what happens to the writes V2 took since step 1>
## Watch
Error rate, latency against `perf-decisions/`, no V1 reference left in V2 logs
## Checklist
- [ ] ledger confirmed · [ ] parity green · [ ] read-only window clean · [ ] sign-off linked · [ ] archive place named · [ ] reverse path named · [ ] point of no return dated
```

One line in `_history.md`: `<YYYY-MM-DD> | final | passed | total: <N>`. Past lines are never edited.

## Output

The verdict, the counts, both paths. INCOMPLETE: each blocker with its command, then `/migration-final` again.
