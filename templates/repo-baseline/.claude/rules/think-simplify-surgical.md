---
name: think-simplify-surgical
description: Task discipline
applies-to: every-agent, every-command, every-code-writing-task
severity: must
---

# Rule: Task discipline

## 1. Think before coding

- Two readings, or a contradiction reading cannot settle: ask before code, in one round (`.claude/templates/snippets/ask-policy.md`). Decide alone only what nobody notices.
- A simpler way or a real tradeoff: say it first, with your pick.
- After asking "shall I start?", wait for a clear yes, not praise. Told to stop, start nothing.
- Every claim cites a file, output or test, or says `GUESS:`. Before telling a defect: `refute-before-report.md` § 0. Before an improvement: `decide-before-change.md` § 1 (same folder).

## 2. Simplicity first

- Reuse in order: this codebase, standard library, installed dependency, least new code; extract at the third copy (`THR-DRY`).
- Nothing unrequested; no handling of what cannot happen.
- A known limit gets `shortcut: <the limit>, <when to upgrade>`; never on validation, data loss, security or accessibility.

## 3. Surgical changes

- Every changed line traces to the request. Remove only what you left unused.
- The **Boy Scout Rule** applies only to lines this change already touches. Log other drift in `ai/dynamic/drift-log.md`. A missing baseline guarantee on your path is not drift: it is in scope (precedence A27).

## 4. Goal-driven execution

- Name the check first: a failing test for a bug, the same tests for a refactor, a number for speed.
- A big cost met on the way (time, memory, disk) is asked why and cut before anything is built round it.
- Run it before saying done. Never skip a test, lower a threshold or swallow an error to pass.
