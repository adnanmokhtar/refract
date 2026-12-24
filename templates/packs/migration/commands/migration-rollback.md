---
description: "Undo one migration phase in the repo: ledger rows, audits and ported code go back to the snapshot /migration-phase took. Refuses when traffic, moved data or another repo already depends on it. Not a production rollback."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
disable-model-invocation: true
---

# /migration-rollback <N> --reason="<text>" [--dry-run] [--snapshot=<dir>] [--keep-audits] [--cascade-ack=<ids>]

It puts files back. It cannot move traffic, reverse a backfill, flip a flag or warn another repo. **V2 failing in production: run `ai/runbooks/migration-rollback-<feature>.md` first**, and this command after it.

The whole phase goes back or nothing does. There is no undo for one feature: `/migration-phase <N> --feature=<id>` ports it again, which is a different thing; never call it undo.

## 1. May it be undone? Refuse, do not warn

For each row of phase N read the row and, for a heavy one, its runbook. One refusal stops the command; print the rows and their reason and write nothing (only `--dry-run` goes on).

| Seen | Verdict |
|---|---|
| `status` is `V2-canary`, `V2-only` or `V1-deleted` | **refuse**: customers are on V2; the runbook takes the row back to `V2-shadow` first |
| `V2-shadow` with a `shadow_mismatch_rate` | go on; copy the rate into the history line first |
| a backfill whose cursor has moved (`data-cutover-orchestrate` evidence, `ai/migration/mapping/<feature>.md`) | **refuse**: the code would go back and the data would not; reconcile and record it first |
| an `open` or `in-flight` task for the feature in `cross-repo-tasks.md` | **refuse**: the other repo is built on it; settle the task first |
| heavy, and the runbook is missing or the flag's present state cannot be read | **refuse**: unknown is not off |
| standard or trivial with none of `shadow_started`, `canary_stage` or a flag in `notes` | go on; with any of them, as a heavy row |
| a row of a later phase names it in `depends_on` or `notes` | **refuse** unless `--cascade-ack` names each such row |

All clear: print `IRREVERSIBILITY: CLEAR: <Y> rows, all pre-traffic`.

## 2. Halt unless

- the reason is given;
- the snapshot `.claude/backups/migration-phase-<N>-<ts>/` exists (the newest, or `--snapshot`). Missing: halt; never build one from git by guess;
- the V2 tree is clean (local changes would be lost);
- each ADR a row cites as `intentional-break` is read and its state named (Accepted, Superseded, Rejected);
- the user confirmed the list of features and files; show `--dry-run` first.

## 3. Per feature, all of it or none

`v2_head` is the content of `v2-head.txt` in the snapshot.

1. **Code:** `git diff --name-status <v2_head>..HEAD -- <v2_path>` lists what the phase changed. Changed and deleted files: `git restore --source=<v2_head> -- <files>`. Added files: `git rm -q -- <files>`. A file a later phase's row also lists is left and shown to the user. In a `.claude/` file with `setup-project:managed` markers only the text inside them goes back.
2. **Row:** `status`, `parity_test`, `phase_passed_at`, `ported_in_phase` as in the snapshot's `ledger.md`.
3. **Audit** file removed, unless `--keep-audits`. **Perf decisions** removed, unless an Accepted ADR cites them.

Then one line in `_history.md`: `<ts> | phase <N> | rolled-back | features: <Y> | reason: <text>`; the old PASS line stays. An entry in `ai/failures/_index.md` (`### <date>: phase-<N>-rollback`) with the reason and what was seen; `/migration-replan` reads it. The snapshot is never deleted. The cross-repo registry is not touched.

Check: rows equal the snapshot, files equal `v2_head`, text outside markers unchanged. ADRs that no longer hold are listed for the user.

## Output

Features, files restored, audits removed, perf decisions kept, the snapshot path. Next: `/migration-replan` when the approach was wrong, then `/migration-phase <N>`.
