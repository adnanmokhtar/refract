---
description: "Capture a finished task's decisions, patterns, corrections and failures into the sinks, with provenance."
kind: command
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /learn-from-task

Writes down what a finished task taught, so the next session does not pay for it again. The files, their states and limits are defined once in [`learning-sink.md`](../../../snippets/learning-sink.md).

No file touched, or a one-line fix: print `task too small to learn from; nothing to promote.` and stop. The unit of work is not finished: wait. Several finished tasks: ask which, or all.

## 1. Think back

The goal; what was done; what was decided and why; which patterns were followed; what new shape appeared; what the user corrected; what was tried and failed; what a word means here that a reader would get wrong; what the next session must know.

## 2. Read before writing

`ai/dynamic/{interaction-log,learnings,learned-patterns,feedback-learned,decisions-pending}.md`, `ai/failures/_index.md`, `ai/status.md`. Is it there already? Then raise its count (`Seen:`, `Repeated:`, the list of occurrences) and add your citation; do not add a second entry.

## 3. Write

Each entry follows the file's own `## Format per entry` and has: a dated heading `### <YYYY-MM-DD> — <label>`, `Source: <task, commit or run>`, and a citation, `path:line`. A preference with no code cites `user, <date>`.

| What | Where |
|---|---|
| the task itself, always | `ai/dynamic/interaction-log.md`: Type, Status, Files touched, What was done, Decisions made, Patterns followed, Patterns introduced, User corrections, Open follow-ups |
| a decision with no ADR | `decisions-pending.md`; it contradicts an ADR: say so |
| a new code shape | `learned-patterns.md`, `WATCHING`; not when `ai/patterns/` has it |
| a correction by the user | `feedback-learned.md`, `Repeated: 1` or one more |
| something noticed once | `learnings.md`, `RAW` |
| an approach that failed | `ai/failures/_index.md` § Catalog: what was tried, the cause, what works. Never a file per failure |
| code against a convention | `drift-log.md` |
| a word with a special meaning here | `vocabulary.md`: the meaning, what it is not, `file:line` |
| always | one line in `changelog.md` |

Edit only: add a block or raise a number. Never rewrite a whole file, never delete an entry.

**After each entry, check it against the rest:**

```bash
KS="${KS:-.claude/skills}"; [ -f "$KS/memory-hygiene-scan/scripts/sink-audit.py" ] || KS="$HOME/.claude/templates/packs/learning/skills"
python3 -I "$KS/memory-hygiene-scan/scripts/sink-audit.py" . --entry=<file>:<heading line> --classes=2,3,4; echo "exit $?"
```

Duplicate: remove your entry and raise the older one. Contradiction: keep yours, quote both, and mark the older `SUPERSEDED → <date>` only when the user's newest word settles it; else list it as "needs a decision". No date or source: add it. Exit 2: say the check did not run.

## 4. Offer to promote, once

One numbered list: entries now past their limit; the `ai/runs/<run>/ledger.md` § Diary of a delivery run; and, when `.claude/scripts/review-dismissals.py` is installed, what `python3 .claude/scripts/review-dismissals.py propose --write` leaves in `ai/dynamic/calibration-proposals.md`. Each: the candidate, its target, the evidence. A script can check it: the target is a hook, lint rule or test. Else a rule, a precedent, `/promote-pattern` or `/promote-decision`. Ask once. Write only what the person keeps, with one line each in `ai/dynamic/promotions.md`. Nothing kept: `confirm-list: <n> candidates, 0 kept`.

## 5. Check and report

Counts were raised, not reset or doubled; one changelog line; every entry has date, source and citation; every kept item has one `promotions.md` line.

```
## /learn-from-task: <task>
Written: <file (+n: label)> …      Checked: <n> clean, <n> merged into <path:line>
Needs a decision: <…>              Follow-ups: <…>
Confirm-list: <n> candidates, <n> kept
Status: COMPLETE
```

Nothing runs by itself afterwards: hooks only print the queue. `/audit-knowledge` shows what is ready, `/promote-pattern` and `/promote-decision` promote it.
