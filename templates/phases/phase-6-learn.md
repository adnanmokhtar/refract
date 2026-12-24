---
phase: 6
name: learn
applies-to-modes: [all — runs continuously after setup]
inputs: [in-flight session events, ai/dynamic/, audits, corrections]
outputs: [updated _session-digest.md, _convention-cheatsheet.md, _decision-index.md, ADRs, learnings]
exit-criteria: never — Phase 6 is the continuous loop. Runs forever after setup completes.
triggers:
  - post-task hook
  - weekly cron via /schedule
  - manual /learn-from-task
budget: ai/ ≤ 50 files besides what setup brings; each ≤ 300 lines (M3 ceiling enforced by knowledge-curator agent)
---

# Phase 6: keep learning

At setup there is one thing to do: check that the pieces below are installed, and tell the person which are off. The rest runs later, in daily work.

A raw note goes into `ai/dynamic/` at once. It becomes a rule, a pattern or a decision only when it has been seen often enough **and a person says yes**.

## What is seen, where it goes, when it moves up

`templates/snippets/learning-sink.md` is the full list of the note files. In short:

| Seen | Becomes | When |
|---|---|---|
| The same code shape | `ai/patterns/<name>.md` | 3 files or more, over 2 weeks |
| A decision made in passing | A decision record | 2 weeks old, and the code really uses it |
| The same correction from a person | `.claude/rules/<rule>.md` | The second time |
| Code that breaks a written convention | The code is fixed, or the convention is changed | A person chooses |
| A word with a special meaning here | `ai/core/glossary.md` | The second time |
| An approach that failed | It stays in `ai/failures/_index.md` | Never removed |
| Something important shipped | A line in `ai/status.md` | At once |

## What starts it

| Trigger | Does | On by default |
|---|---|---|
| `/learn-from-task`, after a task | Writes the notes | You type it, or a command ends with it |
| `session-start.sh` | Shows the digest, high drift, what is ready to move up, the queue | Yes |
| `update-session-log.sh`, at the end | One line in the session log | Yes |
| `post-commit-learn.sh`, `post-merge-learn.sh` | Put work in `ai/dynamic/.review-queue` | Yes: Phase 4.1 wires them. No where the project's own hooks folder was left alone |
| `recall-inject.sh` | Finds notes that match the prompt | No: `touch .claude/.recall` |
| A weekly schedule | `/detect-drift`, then `/audit-knowledge` | No: a person sets it |

## Commands

`/learn-from-task` · `/detect-drift` · `/audit-knowledge` (reads only) · `/refresh-knowledge` (`--from-audit` applies its findings) · `/promote-pattern` · `/promote-decision` · `/recall`

Agents: `@pattern-emergence-watcher` finds shapes, `@convention-drift-detector` finds drift, `@knowledge-curator` moves notes up and keeps the sizes.

## Limits

- Nothing becomes a rule, a pattern or a decision by itself.
- Fewer than 3 sightings of a shape is not a pattern. A shape seen once is a note.
- Decision records and failures are only added to. A changed decision is a new record that names the old one.
- There is one store: the files in `ai/`. Add no second one.
- A note holds no secret, no personal data and no customer name.

| File | Limit |
|---|---|
| `CLAUDE.md` | 200 lines |
| `ai/_session-digest.md` | 300 lines |
| Any other `ai/` file, decision records excepted | 300 lines: split it or archive the old part |
| `ai/` files the setup did not bring | 50 |
