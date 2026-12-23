---
description: Build a feature or a fix test-first with the tdd-orchestrator agent. One behaviour per cycle, no production code before a test was seen failing. Not for tests on code that already exists (/add-test).
kind: command
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /tdd [feature]

> **Closes with the standards gate, at every tier** — [`standards-gate.md`](../../../snippets/standards-gate.md): the baseline rows this change fires, its Step 1b security and performance reviews, and, when the work serves a card or a spec, its requirement list (Step 2): every line `built` or a question said to the person, never a note in a PR body or a follow-up. The gate's output line goes in this command's output, before its status.

1. **Resolve** the feature and its acceptance criteria: one cycle each. No argument: ask for them. A throwaway script, or a spike whose
   design has not settled: no TDD.
2. **Dispatch `@tdd-orchestrator`** with the criteria. It owns the loop, its rules and its stops. Do not restate or soften them.
3. **Relay its report whole.** A fix it names is made in this run. A criterion it did not build goes to the person as a question.
4. **Say which criteria could not be seen failing.** "The card number never reaches the logs", "a double submit stores one card" and
   "a timeout leaves no charge" can pass on the first run. The agent marks them `RED-UNOBSERVABLE` with another proof, or
   `unproven`. Name each one: they are mostly the security and concurrency ones, and leaving one out makes the report read clean.

```
## /tdd: <feature>: <N> cycles, <verdict>
Cycle 1: <criterion>
  RED:      <test>:<line> failed: <the runner's own line>
            | RED-UNOBSERVABLE (<class>): <proof> went red, reverted | RED-UNOBSERVABLE, unproven: <what would prove it>
  GREEN:    <file>:<line>, smallest change, suite green
  REFACTOR: <one line>, suite green
Unproven criteria: none | <each, and what would prove it>
Questions for the person: none | <each line not built, and why>
Status: DISCIPLINE MAINTAINED | MINOR DEVIATIONS (<named>) | MAJOR VIOLATIONS (<named>)
```

A cycle with no failure seen and no other proof is a MAJOR VIOLATION. Never report a bare `COMPLETE`.
