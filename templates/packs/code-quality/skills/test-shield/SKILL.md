---
name: test-shield
description: "Pins today's behaviour with a test before a refactor, a clean-up or a speed change (\"is this safe to refactor\", \"pin this before we change it\"): finds the branches the change will touch that no test covers, and blocks the change when one cannot be pinned."
kind: skill
pack: code-quality
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: test-shield

"Behaviour kept, tests green" proves nothing about a branch no test runs. Before a change that must keep behaviour, every branch it will touch has a test that turns red on any difference.

**Never for a change that corrects behaviour.** A pin records today's behaviour, faults included, so it would lock the fault in. Skip these with `shield: skipped (behaviour-changing: <class>)` and prove them with a test that fails first (`/quality-fix`, or the fix command that owns them): everything in `error-handling-scan` and `correctness-smell-scan`, an unchecked boundary value (`type-safety-scan` §1), a dead check meant to refuse something (`dead-code-scan` §3), copies that disagree (`duplication-scan` §1, §2), any security fix. New code has nothing to pin.

1. **List the branches** the change will touch.
2. **Measure coverage** of those files, through `coverage-gap` when the testing pack is installed, else the project's own command. That number is the floor the change may not drop below.
3. **Pin each uncovered one** with `/add-test`, else in the project's test style: real input in, today's output and side effects asserted, faults included. A fault you see is reported, not corrected here.
4. **Prove the pin holds:** green now, red when you break that branch by one line. Undo the break.
5. **Cannot be pinned:** try a fake for the outside part or a fixed clock. Still no: `status: blocked` with the reason, and the change to that branch does not happen.

**No coverage tool:** search the tests for each touched name. No mention means not covered; a mention is only a hint, `shielded [grep-only]`, and step 4 settles it. **No test runner:** `blocked [unshieldable]`, never `applied`. Never skip in silence: a skipped shield reads as "covered". Name the replacement (`inline:coverage-gap`, `manual-characterization`).

```
| Branch | Covered before | Pin | Broken by one line | State |
| <path:line> | no | <test file::name> | red | shielded |
| <path:line> | no | | | blocked: <reason> |
```

After the change: the same pins, unedited, green, coverage not lower, then [`smoke-verify`](../smoke-verify/SKILL.md).
