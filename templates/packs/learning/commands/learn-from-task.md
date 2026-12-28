---
description: "Writes down what a finished task taught (decisions, patterns, corrections, failed approaches, facts of this project) in its one right place, with source and citation, then offers what is ready to promote. For the end of a task or session."
kind: command
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /learn-from-task

The next session must not pay again for what this task learned. States and limits of each file: [`learning-sink.md`](../../../snippets/learning-sink.md).

No file touched, or a one-line fix: print `task too small to learn from; nothing to promote.` and stop. The unit of work is not finished: wait. Several finished tasks: ask which, or all.

## 1. One place for each lesson

Take what was decided and why, what the user corrected, what was tried and failed, what new shape appeared, what the code did not say. The **first** row that fits takes it; no lesson is written in two places.

| What | Where |
|---|---|
| **a fault or correction whose cause was a fact the code does not show where one looks**: what a column really holds, a second place with the same list, a rule only the business knows | the field's `.claude/skills/<field>-facts/SKILL.md`, by the rules of `extract-field-facts`: true today, checked in the code, said as a fact with no date, commit or name. No page for that field: the nearest one; no page at all: start it |
| an approach that was tried and failed | `ai/failures/_index.md` § Catalog: what was tried, the cause, what works. Never a file per failure |
| a word with a special meaning here | `vocabulary.md`: the meaning, what it is not, `file:line` |
| a decision with no ADR | `decisions-pending.md`; it contradicts an ADR: say so |
| a new code shape | `learned-patterns.md`, `WATCHING`; not when `ai/patterns/` has it |
| any other correction by the user | `feedback-learned.md`, `Repeated: 1` or one more |
| code against a convention | `drift-log.md` |
| something else noticed once | `learnings.md`, `RAW` |

And always the task itself in `ai/dynamic/interaction-log.md` (Type, Status, Files touched, What was done, Decisions made, Patterns followed, Patterns introduced, User corrections, Open follow-ups), which names a lesson and points to it, and one line in `changelog.md`. Files with no folder are in `ai/dynamic/`.

Read the target first: the lesson is there already → raise its count (`Seen:`, `Repeated:`, the occurrences) and add your citation, no second entry. Else an entry in the file's own `## Format per entry`: dated heading `### <YYYY-MM-DD> — <label>`, `Source: <task, commit or run>`, a `path:line`. A preference with no code cites `user, <date>`. Edit only: never rewrite a whole file, never delete an entry.

## 2. Check each new entry against the rest

```bash
KS="${KS:-.claude/skills}"; [ -f "$KS/memory-hygiene-scan/scripts/sink-audit.py" ] || KS="$HOME/.claude/templates/packs/learning/skills"
python3 -I "$KS/memory-hygiene-scan/scripts/sink-audit.py" . --entry=<file>:<heading line> --classes=2,3,4; echo "exit $?"
```

Duplicate: remove your entry and raise the older one. Contradiction: keep yours, quote both, and mark the older `SUPERSEDED → <date>` only when the user's newest word settles it; else list it as "needs a decision". No date or source: add it. Exit 2: say the check did not run. A facts page is outside this check: read it for the same fact.

## 3. Offer to promote, once

One numbered list: entries now past their limit; the `ai/runs/<run>/ledger.md` § Diary of a delivery run; and, when `.claude/scripts/review-dismissals.py` is installed, what `python3 .claude/scripts/review-dismissals.py propose --write` leaves in `ai/dynamic/calibration-proposals.md`. Each: the candidate, its target, the evidence. A script can check it: the target is a hook, lint rule or test. Else a rule, a precedent, `/promote-pattern` or `/promote-decision`. Ask once. Write only what the person keeps, with one line each in `ai/dynamic/promotions.md`. Nothing kept: `confirm-list: <n> candidates, 0 kept`.

## Report

```
## /learn-from-task: <task>
Written: <file (+n: label)> …      Checked: <n> clean, <n> merged into <path:line>
Needs a decision: <…>              Follow-ups: <…>
Confirm-list: <n> candidates, <n> kept
Status: COMPLETE
```
