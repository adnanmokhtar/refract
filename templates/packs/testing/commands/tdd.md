---
description: "Builds a feature or a fix test-first with the tdd-orchestrator agent: one behaviour per cycle, no production code before a test was seen failing. Not for tests on code that already exists (/add-test)."
kind: command
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /tdd [feature]

> Closes with the standards gate ([`standards-gate.md`](../../../snippets/standards-gate.md)): its rows checked, one review (Step 1b), every requirement line `built` or a question to the person. Print its line before this command's status.

1. **Resolve** the feature and its acceptance criteria: one cycle each. No argument: ask for them. A throwaway script, or a spike whose design has not settled: no TDD.
2. **Dispatch `@tdd-orchestrator`** with the criteria. It owns the loop, its rules and its stops. Do not restate or soften them.
3. **Relay its report whole,** cycle by cycle, under the lines below. A fix it names is made in this run. A criterion it did not build goes to the person as a question.
4. **Name each criterion that could not be seen failing** (`RED-UNOBSERVABLE`, with its other proof, or `unproven`): they are mostly the security and concurrency ones, and leaving one out makes the report read clean.

```
## /tdd: <feature>: <N> cycles, <verdict>
<the agent's cycles: RED · GREEN · REFACTOR, each with its evidence>
Unproven criteria: none | <each, and what would prove it>
Questions for the person: none | <each line not built, and why>
Status: DISCIPLINE MAINTAINED | MINOR DEVIATIONS (<named>) | MAJOR VIOLATIONS (<named>)
```

A cycle with no failure seen and no other proof is a MAJOR VIOLATION. Never report a bare `COMPLETE`.
