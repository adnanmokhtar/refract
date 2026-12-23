---
phase: 5
name: verify
applies-to-modes: [all]
inputs: [phase-4-outputs, hard-rules, schemas]
outputs: [verification-report, halt-or-pass, retry-loop-state]
exit-criteria: the last audit exits 0, every check below passes after at most the retries it allows, and the report is written; REFINE also has a verdict
checklist: templates/phases/phase-5-checklist.md
hard-rule: HALT + RETRY, not "report and continue"
---

# Phase 5: verify

A failed check is fixed and run again. After its last retry it is a **HALT** that names the files. It is never a line in a report that says "done".

Order: 5.0, 5.1, audit, 5.2, 5.3, 5.3.5, 5.3.6, adapters, audit again, checklist, 5.5 (REFINE), 5.6, 5.7 (REFRESH), report.

## 5.0 and 5.1

`phase-5.0-retry.md`, then `phase-5.1-baseline.md`.

## The audit

```bash
~/.claude/scripts/audit-setup.sh "$TARGET_REPO" --mode=$MODE
```

- 0: passed. Read the warnings.
- 1: refused. Fix every `ERR` line, each at its cause, and run it again.
- 2: wrong arguments.

Add `--lightweight` when the run was, and `--no-adapters` when the adapters are off. `--read-only` writes nothing in the repo.

In this first audit a C2m or C2h failure only means that the adapters have not run.

## 5.2 The files agree with each other

- Every file, command, agent and skill a generated file names exists. `check-installed-refs.py` lists the ones that do not.
- One thing has one name in every file.
- No rule says the opposite of a pattern or of `ai/conventions.md`. Fix the one the code disproves.
- `members` has 2 or more entries: `_extracted-codebase.md` has one entry and one census bucket for each. One bucket for all is an error: go back to Phase 2.
- More than 5 agents on the costliest model: warn about the price.
- Every file this run wrote is in the report.

**REFRESH also proves that nothing known was lost.** Take `.claude/_refresh-extract.md` section by section:

| Extract § | Where it must be now |
|---|---|
| 2 decisions, audits, failures | Each file is there, word for word |
| 3 corrections | `ai/dynamic/corrections.md` |
| 4 intent, people, terms | `ai/project-goals.md`, `ai/users-and-personas.md`, `ai/core/glossary.md` |
| 5 rules, conventions | A rule file or `ai/conventions.md` |
| 6, 7 custom files | By name and by path |
| 10 hook edits | The hook or `settings.json` |
| 11 lost items | Put back, or listed in § 12 with a reason |

Then each line of the profile's `## Stale extract items` was dropped or confirmed on purpose, and the backup is still there with the file count it had.

Something is missing: write it back and check again. Still missing: **HALT**, name it, and print the backup path with its `restore.sh` line.

## 5.3 The project blocks are real

Read `.claude/_phase-4-6-decisions.md`. No such file: **HALT** with `MISSING_PHASE_4_6_DECISIONS_FILE`, because Phase 4.6 did not run.

The audit's C2d counted the files with no block and wrote them to `.claude/_anchoring-audit.md`. Each of those has a `LEAVE` row in the log. One without a row was forgotten.

C2d cannot judge what a block says. Check each file by its action in the log:

| Action | Check |
|---|---|
| `CHANGE-anchor` | The block has 3 lines or more. At least one name or path in it is in `_extracted-codebase.md`, `_extracted-idioms.md` or `_refine-extract.md`. No `<TBD`, no `<name>` left over, and it is not only `**Project facts**: <none` |
| `CHANGE-anchor-with-warn` | The same, and "Conflicts with generic body" says what differs |
| `LEAVE-with-redirect` | The redirect names a file that exists |
| `LEAVE-delete` | The file is gone |
| `EXTRACTION-WEAK` | Allowed only when the log says what was searched |

`sampled <seen>/<present> <unit>` in a log row means that the block rests on part of the code. List those files in the report. Never call them fully anchored.

A file fails: run Phase 4.6 again on that file only. After two tries: **HALT**, list the files.

## 5.3.5 Nothing from another project

In every file this run wrote:

- each class, path and product name is in this repo or in its extraction;
- each framework it speaks of as ours is in the detected stack;
- no line matches a pattern in `~/.claude/templates/leak-markers.txt` (one regex per line, `grep -E`).

A hit: write that file again from this repo's extraction. A second hit: **HALT**, name the file and the word. Another client's name in this repo is a leak of data, not a style fault.

## 5.3.6 The core `ai/` files are filled, in every mode

`architecture`, `stack`, `modules`, `status`, `conventions`, `business-domain`, `_convention-cheatsheet`. The audit's C2i fails one that is missing, equal to the shipped template, or still holds template tokens. Write it from the code (`phase-4-templates.md` § 4.7). After two tries: **HALT**.

`project-goals`, `users-and-personas`, `roadmap`, `business-model` and `competitive-context` may hold `_UNKNOWN_`: only a person knows those. Never invent them.

## Adapters, then the audit again

`commands/setup-project.md` step 7 has the commands. `MISSING-AUTHOR` rows: `~/.claude/commands/setup-project-adapters.md`.

**The exit code of this last audit is the verdict.**

## 5.4 JSON files

Every JSON file this run wrote parses: `python3 -m json.tool <file>`. No script checks them against a schema yet. The report says "Schema validation: skipped (not implemented)", never "passed".

## Checklist

`phase-5-checklist.md`: what no script checks.

## 5.4b Score and telemetry

- Put the score in `ai/_session-digest.md` under `## Setup health`, with the date. Formula: `templates/capabilities/2-health-telemetry.md` § 2.1.
- Add the run's lines to `ai/_setup-history.md` and `.claude/_telemetry.jsonl` (`templates/observability.md`).

## 5.5 REFINE

`phase-5.5-quality.md`.

## 5.6 Versions

Compare the profile's stamps with each pack's `_version.json`. List what is behind and what the next `--refresh` would bring. Nothing halts here.

## 5.7 REFRESH: close the run

- Keep `.claude/_refresh-extract.md`. The next run and the audit read it.
- Add `### Setup refresh` to `ai/status.md`: the date, what changed, the backup path.
- Print the line that restores the backup.

## Report

Short. Leave a line out when it has nothing to say.

```
Setup: <CREATE | ENHANCE | REFRESH | REFINE | UPGRADE>, <single | workspace of N>, audit exit <n>
Stack: <…>   Signals: <…>   Business: <…>
Tracks: <track: files added / merged / kept / deferred>
Other tools: <name: files, or what is missing>
Left out, and why: <…>
Partly read: <seen/present unit, which files rest on it>
Schema validation: skipped (not implemented)
Needs you: <deferred files, edited files that were replaced and their backup, askPolicy line, CI and branch settings>
Open questions: <each [INFERRED], [UNKNOWN], [CONFLICT], [unconfirmed], _UNKNOWN_>
Backup: <path>, restore: <command>
Next: <one or two commands>
```
