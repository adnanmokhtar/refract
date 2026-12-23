---
description: "Use when asked why production broke, once it is stable: tests at least three competing causes against the evidence and names one. Read-only."
kind: command
pack: observability
allowed-tools: [Read, Grep, Glob, Bash, Task, Write]
---

# /investigate-incident

The first plausible story is the most expensive one: the loudest error is usually a symptom and the newest deploy is often
innocent. So at least **three competing causes**, each tested by someone trying to prove it false.

**Read-only, never production.** It reads the repository, git, the deploy ledger, an exported bundle and, only at an address the
user names, telemetry queries over HTTP GET. No `kubectl`, `helm`, cloud or database client, even to read. Mitigation is a plan
for the human. Service still down: the runbook first (`@incident-responder`).

```
/investigate-incident "<alert or symptom>" [--since=<ISO> --until=<ISO>]
/investigate-incident --bundle=<dir> | --run=<run-id> | --telemetry=<url> | --hypotheses=N   (3 by default, at most 5)
```

1. **Fix the symptom and the window.** Which number moved, from what to what, when, for whom, with its source. No time window: ask
   for the alert and its start. List what changed: `ai/runtime/deploys.md`, git log, flags, config, migrations. A change after
   the symptom began is evidence against itself. Open `ai/runs/<YYYYMMDD>-incident-<slug>-<4hex>/` with `run.json`
   (`.claude/templates/snippets/run-ledger.md § 3`, phase `P14`), checked by
   `python3 .claude/scripts/risk-tier.py --run=<id> --request="<alert text>" --write`.
2. **Write three or more causes from at least two categories** (`deploy`, `config`, `dependency`, `capacity`, `data`, `code`,
   `infrastructure`, `external`), never one cause in three wordings. Each is a mechanism that predicts something to look for, and
   says what you would see if it were false. The loudest error is one of them.
3. **One read-only investigator per cause, all in one message:** `@incident-responder`, else a `Task`. The brief is paths, the
   window and that one cause, not the others:

   ```
   run_id: <run-id> · incident: <alert + start> · hypothesis: H-2 (<category>) <mechanism and prediction> · read: <paths>
   mode: refute. Look first for evidence that it is FALSE. Read-only; no cluster, cloud or database client.
   End with one refract/hypotheses/v1 JSON object holding exactly this hypothesis.
   ```

   It returns `{id, hypothesis, category, root_cause?, supporting[], contradicting[], verdict, next_probe?}`. Each piece of
   evidence has a source someone can open and what is seen there. `supported` needs evidence for it and a
   `root_cause {file, line, claim}`; `refuted` needs evidence against; `inconclusive` names the probe that would decide. The hook
   `persist-review.sh` checks each record and writes `ai/runs/<run-id>/reviews/hypotheses.json`; nothing else may. No hook: print
   the records and say so. Afterwards `git status --porcelain` is unchanged; a record from an instance that edited a file is dropped.
4. **Decide.** One supported and the rest refuted: that is the cause, if it explains when it began, who was hit and why it
   recovered. Two supported: one causes the other (the first is the root), or run the probe that separates them. None: one more
   round from other categories, then `INCONCLUSIVE` with the probes. A guess never closes the run.

## Answer

```
Symptom: checkout success 99.95% → 91.2% at 09:12 UTC, all tenants (alert.md:3)
H-1 config SUPPORTED: pool cut 20 → 5 (config/db.yml:8) + acquire timeouts start 70 s after the rollout (logs/app.log:41)
H-2 dependency REFUTED: provider p99 flat at 180 ms (metrics/snapshot.txt:31)
ROOT CAUSE: config/db.yml:8, … explains onset, scope, recovery · Decoy symptoms: "slow query" lines, same rate for 3 hours before
Mitigation (human): /rollback-deploy … · Next: /fix-bug "…" (red test first), /postmortem --run=<id>
Status: COMPLETE
```

`COMPLETE` needs three hypotheses, two categories, one root cause whose line says what the claim says, and an unchanged tree;
else `INCONCLUSIVE: <what is missing>`. Write `ai/runs/<run-id>/incident.md` (timeline in UTC with sources, the decision, the
mitigation plan, at most 120 lines) and one line to `ai/_history.md`.
